# ---------------------------------------------------------------------------
# Data sources: look things up instead of hardcoding them
# ---------------------------------------------------------------------------


# --- Data sources: look things up instead of hardcoding them ---------------

# First availability zone available in the region (both subnets go in the same AZ)
data "aws_availability_zones" "available" {
  state = "available"
}

# Latest Ubuntu 24.04 AMI published by Canonical (user "ubuntu", as in the brief)
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
