# ---------------------------------------------------------------------------
# Outputs for the main project: values you need after "terraform apply"
# (SSH config, Ansible inventory, demo URLs).
# ---------------------------------------------------------------------------

output "frontend_public_ip" {
  description = "Public IP of the frontend / bastion (SSH and the Vote/Result URLs)"
  value       = aws_instance.frontend.public_ip
}

output "backend_private_ip" {
  description = "Private IP of the backend (Redis + Worker)"
  value       = aws_instance.backend.private_ip
}

output "db_private_ip" {
  description = "Private IP of the database (PostgreSQL)"
  value       = aws_instance.db.private_ip
}

output "vote_url" {
  description = "Open this in a browser to cast votes"
  value       = "http://${aws_instance.frontend.public_ip}:${var.vote_port}"
}

output "result_url" {
  description = "Open this in a browser to see results"
  value       = "http://${aws_instance.frontend.public_ip}:${var.result_port}"
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}