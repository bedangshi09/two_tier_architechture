# Define provider
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.54.1"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
}

# Create a key
resource "aws_key_pair" "my_key_pair" {
  key_name   = "project"
  public_key = file("./project.pub") 
}

# Create VPC
resource "aws_vpc" "my_vpc" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name = "my_vpc"
  }
}

# Create public subnet
resource "aws_subnet" "public_subnet" {
  vpc_id     = aws_vpc.my_vpc.id
  cidr_block = "10.0.2.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet"
  }
}

# Create private subnet
resource "aws_subnet" "private_subnet" {
  vpc_id     = aws_vpc.my_vpc.id
  cidr_block = "10.0.1.0/24"

  tags = {
    Name = "private-subnet"
  }
}

# Create Internet Gateway
resource "aws_internet_gateway" "my_igw" {
  vpc_id = aws_vpc.my_vpc.id

  tags = {
    Name = "my-igw"
  }
}

# Create Route Table for public subnet
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.my_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.my_igw.id
  }

  tags = {
    Name = "public-rt"
  }
}

# Associate Route Table with public subnet
resource "aws_route_table_association" "public_rta" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

# Security Group for FRONTEND (Public)
resource "aws_security_group" "frontend_sg" {
  name        = "frontend-sg"
  description = "Allow SSH and ICMP"
  vpc_id      = aws_vpc.my_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  ingress {
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "frontend-sg"
  }
}

# Security Group for BACKEND (Private)
resource "aws_security_group" "backend_sg" {
  name        = "backend-sg"
  description = "Allow all traffic from within VPC"
  vpc_id      = aws_vpc.my_vpc.id

  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "backend-sg"
  }
}

# EC2 BACKEND instance in PRIVATE subnet
resource "aws_instance" "backend" {
  ami                    = "ami-09278528675a8d54e"
  instance_type          = "t3.nano"
  subnet_id              = aws_subnet.private_subnet.id
  key_name               = aws_key_pair.my_key_pair.key_name
  security_groups        = [aws_security_group.backend_sg.id]

  tags = {
    Name = "BackEnd"
  }
}

# EC2 FRONTEND instance in PUBLIC subnet
resource "aws_instance" "frontend" {
  ami                         = "ami-09278528675a8d54e"
  instance_type               = "t3.nano"
  subnet_id                   = aws_subnet.public_subnet.id
  key_name                    = aws_key_pair.my_key_pair.key_name
  associate_public_ip_address = true
  security_groups             = [aws_security_group.frontend_sg.id]

  tags = {
    Name = "FrontEnd"
  }

  provisioner "remote-exec" {
    inline = [
      "ping -c 3 ${aws_instance.backend.private_ip}",
      "echo 'Ping to backend completed'"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./project")
      host        = self.public_ip
    }
  }
}

resource "null_resource" "send_to_servers" {
  provisioner "file" {
    source      = "frontend.sh"
    destination = "/home/ubuntu/frontend.sh"

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("./project")
      host        = aws_instance.frontend.public_ip
    }
  }
  
  provisioner "file" {
    source      = "backend.sh"
    destination = "/home/ubuntu/backend.sh"

    connection {
      type                = "ssh"
      user                = "ubuntu"
      private_key         = file("./project")
      host                = aws_instance.backend.private_ip
      bastion_host        = aws_instance.frontend.public_ip
      bastion_user        = "ubuntu"
      bastion_private_key = file("./project")
    }
  }
}