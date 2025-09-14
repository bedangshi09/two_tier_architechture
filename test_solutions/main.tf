provider "aws" {
  region = "eu-north-1"
}

data "aws_instance" "frontend" {
  filter {
    name   = "tag:Name"
    values = ["FrontEnd"]
  }
}

data "aws_instance" "backend" {
  filter {
    name   = "tag:Name"
    values = ["BackEnd"]
  }
}

# Variable for frontend application port
variable "frontend_port" {
  description = "Port number the frontend application listens to"
  default     = 80
}

# Outputs
output "frontend_public_ip" {
  value       = data.aws_instance.frontend.public_ip
  description = "Public IP of the FRONTEND instance"
}

output "frontend_public_dns" {
  value       = data.aws_instance.frontend.public_dns
  description = "Public DNS of the FRONTEND instance"
}

output "frontend_app_url" {
  value       = "http://${data.aws_instance.frontend.public_dns}:${var.frontend_port}"
  description = "URL to access the frontend app"
}

