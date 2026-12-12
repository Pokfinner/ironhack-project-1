# ---------------------------------------------------------------------------
# Input variables for the main project.
# Values without a default must be set in terraform.tfvars (or with -var).
# ---------------------------------------------------------------------------

# --- General -----------------------------------------------------------------

variable "aws_region" {
  description = "AWS region (also set in provider.tf; the backend block can't use variables)"
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Prefix used in the Name tag of every resource, e.g. project1-vpc"
  type        = string
  default     = "aitor-project1"
}

variable "common_tags" {
  description = "Tags added to every resource"
  type        = map(string)
  default = {
    Project = "ironhack-project-1"
    Managed = "terraform"
    Owner = "Aitor"
  }
}

# --- Network -----------------------------------------------------------------

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block of the public subnet (frontend + NAT gateway)"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR block of the private subnet (backend + database)"
  type        = string
  default     = "10.0.2.0/24"
}

# --- Access ------------------------------------------------------------------

variable "my_ip_cidr" {
  description = "Your public IP for SSH, e.g. 203.0.113.5/32 (no default on purpose)"
  type        = string
}

variable "key_name" {
  description = "Name of the AWS key pair (not the .pem file name)"
  type        = string
  default     = "AITOR-KEY-PAIR-FRANKFURT"
}

# --- Ports -------------------------------------------------------------------

variable "vote_port" {
  description = "Public port of the Vote app"
  type        = number
  default     = 80
}

variable "result_port" {
  description = "Public port of the Result app"
  type        = number
  default     = 8081
}

variable "redis_port" {
  description = "Redis port (backend instance)"
  type        = number
  default     = 6379
}

variable "postgres_port" {
  description = "PostgreSQL port (database instance)"
  type        = number
  default     = 5432
}

# --- EC2 ---------------------------------------------------------------------

variable "instance_type" {
  description = "EC2 instance type for all three instances"
  type        = string
  default     = "t3.micro"
}
