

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

resource "null_resource" "run_frontend_script" {
  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/ubuntu/frontend.sh",
      "sudo /home/ubuntu/frontend.sh ${data.aws_instance.backend.private_ip}",
      "echo 'Checking Docker installation on FRONTEND instance...'",
      "docker --version || echo 'Docker not installed'",
      "echo 'Checking running Docker containers...'",
      "docker ps || echo 'No containers running'"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./project-key.pem")
      host        = data.aws_instance.frontend.public_ip
    }
  }
}

resource "null_resource" "run_backend_script" {
  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/ubuntu/backend.sh",
      "sudo /home/ubuntu/backend.sh",
      "echo 'Checking Docker installation on BACKEND instance...'",
      "docker --version || echo 'Docker not installed'",
      "echo 'Checking running Docker containers...'",
      "docker ps || echo 'No containers running'"
    ]

    connection {
      type                = "ssh"
      user                = "ubuntu"
      private_key         = file("./project-key.pem")
      host                = data.aws_instance.backend.private_ip
      bastion_host        = data.aws_instance.frontend.public_ip
      bastion_user        = "ubuntu"
      bastion_private_key = file("./project-key.pem")
    }
  }
}
