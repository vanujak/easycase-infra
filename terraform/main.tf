terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.16"
    }
  }
  required_version = ">= 1.2.0"
}

provider "aws" {
  region = "us-east-1"
}

# --- SECURITY GROUPS ---

# 1. Allow Traffic for Jenkins (8080) and SSH (22)
resource "aws_security_group" "jenkins_sg" {
  name = "jenkins-sg"
  
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 2. Allow Traffic for App (80, 4000) and SSH (22)
resource "aws_security_group" "app_sg" {
  name = "app-sg"
  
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
    from_port   = 4000
    to_port     = 4000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- SERVERS ---

# AWS Key Pair mapping
resource "aws_key_pair" "deployer" {
  key_name   = "easycase-key"
  # NOTE: In production you would generate this or use variable. 
  # For now, assumes you have easycase-key.pem locally to upload or you created it in AWS Console manually.
  # So we will reference an EXISTING key name created in Console.
  # If creating via TF, we need the public key string.
  # Ideally: Create key in AWS Console named 'easycase-key' first.
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# Server 1: Jenkins Master
resource "aws_instance" "jenkins_server" {
  ami             = data.aws_ami.ubuntu.id
  instance_type   = "t2.medium"  # Jenkins needs RAM (Micro might crash)
  key_name        = "easycase-key"
  security_groups = [aws_security_group.jenkins_sg.name]

  tags = {
    Name = "EasyCase-Jenkins-Server"
    Role = "jenkins"
  }
}

# Server 2: Production App Server
resource "aws_instance" "app_server" {
  ami             = data.aws_ami.ubuntu.id
  instance_type   = "t2.micro"   # App is lightweight
  key_name        = "easycase-key"
  security_groups = [aws_security_group.app_sg.name]

  tags = {
    Name = "EasyCase-Production-Server"
    Role = "production"
  }
}

# --- OUTPUTS ---

output "jenkins_ip" {
  value = aws_instance.jenkins_server.public_ip
}

output "app_ip" {
  value = aws_instance.app_server.public_ip
}
