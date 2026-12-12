# ---------------------------------------------------------------------------
# Project 1 - main infrastructure (VPC, subnets, security groups, 3 EC2s)
# The provider, versions and remote backend live in provider.tf / tfstate.
# ---------------------------------------------------------------------------


# --- Networking: VPC, subnets, gateways, routes ----------------------------

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true # lets instances resolve DNS names
  enable_dns_hostnames = true

  tags = merge(var.common_tags, { Name = "${var.project_name}-vpc" })
}

# Public subnet: reachable from the internet (frontend + NAT gateway)
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true # instances here get a public IP automatically

  tags = merge(var.common_tags, { Name = "${var.project_name}-public" })
}

# Private subnet: no public IPs, not reachable from the internet (backend + db)
resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = merge(var.common_tags, { Name = "${var.project_name}-private" })
}

# Internet gateway: the VPC's door to the internet
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.common_tags, { Name = "${var.project_name}-igw" })
}

# Elastic IP for the NAT gateway (a fixed public address)
resource "aws_eip" "nat" {
  domain     = "vpc"

  tags = merge(var.common_tags, { Name = "${var.project_name}-nat-eip" })
}

# NAT gateway: lets private instances reach the internet (e.g. pull Docker
# images) without being reachable from it. It sits in the PUBLIC subnet.
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id
  depends_on    = [aws_internet_gateway.igw]

  tags = merge(var.common_tags, { Name = "${var.project_name}-nat" })
}

# Public route table: internet traffic goes through the internet gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = merge(var.common_tags, { Name = "${var.project_name}-public-rt" })
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Private route table: outbound traffic goes through the NAT gateway
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = merge(var.common_tags, { Name = "${var.project_name}-private-rt" })
}

resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

# --- Security groups (one per tier) ----------------------------------------

# Frontend (Vote + Result + bastion): open to the internet on the app ports
resource "aws_security_group" "frontend" {
  name        = "${var.project_name}-frontend-sg"
  description = "Vote and Result from the internet, SSH from my IP"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Vote app"
    from_port   = var.vote_port
    to_port     = var.vote_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Result app"
    from_port   = var.result_port
    to_port     = var.result_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH only from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.project_name}-frontend-sg" })
}

# Backend (Redis + Worker): only the frontend can talk to it
resource "aws_security_group" "backend" {
  name        = "${var.project_name}-backend-sg"
  description = "Redis and SSH from the frontend only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Redis from frontend (Vote)"
    from_port       = var.redis_port
    to_port         = var.redis_port
    protocol        = "tcp"
    security_groups = [aws_security_group.frontend.id]
  }

  ingress {
    description     = "SSH from the bastion (frontend)"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.frontend.id]
  }

  egress {
    description = "Allow all outbound (Postgres, NAT for Docker pulls)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.project_name}-backend-sg" })
}

# Database (PostgreSQL): only the Worker (backend) and Result (frontend)
resource "aws_security_group" "db" {
  name        = "${var.project_name}-db-sg"
  description = "Postgres from backend and frontend, SSH from the frontend"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Postgres from Worker (backend) and Result (frontend)"
    from_port       = var.postgres_port
    to_port         = var.postgres_port
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id, aws_security_group.frontend.id]
  }

  ingress {
    description     = "SSH from the bastion (frontend)"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.frontend.id]
  }

  egress {
    description = "Allow all outbound (NAT for Docker pulls)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.project_name}-db-sg" })
}

# --- EC2 instances ---------------------------------------------------------

# A: frontend + bastion host (public subnet, public IP)
resource "aws_instance" "frontend" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.frontend.id]

  tags = merge(var.common_tags, { Name = "${var.project_name}-frontend", Tier = "frontend" })
}

# B: Redis + Worker (private subnet, no public IP)
resource "aws_instance" "backend" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.private.id
  vpc_security_group_ids = [aws_security_group.backend.id]

  # Private instances need the NAT gateway working before they boot,
  # otherwise Ansible cannot install Docker or pull images.
  depends_on = [aws_nat_gateway.nat]

  tags = merge(var.common_tags, { Name = "${var.project_name}-backend", Tier = "backend" })
}

# C: PostgreSQL (private subnet, no public IP)
resource "aws_instance" "db" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = aws_subnet.private.id
  vpc_security_group_ids = [aws_security_group.db.id]

  depends_on = [aws_nat_gateway.nat]

  tags = merge(var.common_tags, { Name = "${var.project_name}-db", Tier = "database" })
}