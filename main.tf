terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Generate SSH key pair for instance access
resource "tls_private_key" "ssh_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Save private key locally
resource "local_file" "private_key" {
  content  = tls_private_key.ssh_key.private_key_pem
  filename = "${path.module}/ssh_key.pem"
  file_permission = "0400"
}

# Upload public key to AWS
resource "aws_key_pair" "deployer" {
  key_name   = "microservice-key-${var.environment}"
  public_key = tls_private_key.ssh_key.public_key_openssh
}

# Build Docker image locally
resource "docker_image" "microservice" {
  name = "microservice:${var.environment}"
  build {
    context = "${path.module}/docker"
  }
  
  triggers = {
    dir_sha1 = sha1(join("", [for f in fileset(path.module, "docker/*") : filesha1(f)]))
  }
}

# Create ECR repository
resource "aws_ecr_repository" "microservice" {
  name                 = "microservice-${var.environment}"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
}

# Get ECR authorization token
data "aws_ecr_authorization_token" "token" {}

# Configure Docker to authenticate with ECR
resource "null_resource" "docker_login" {
  triggers = {
    ecr_url = aws_ecr_repository.microservice.repository_url
  }

  provisioner "local-exec" {
    command = "aws ecr get-login-password --region ${var.aws_region} | docker login --username AWS --password-stdin ${aws_ecr_repository.microservice.repository_url}"
  }

  depends_on = [aws_ecr_repository.microservice]
}

# Tag and push Docker image to ECR
resource "null_resource" "docker_push" {
  triggers = {
    image_id = docker_image.microservice.image_id
  }

  provisioner "local-exec" {
    command = <<EOF
      docker tag ${docker_image.microservice.name} ${aws_ecr_repository.microservice.repository_url}:latest
      docker push ${aws_ecr_repository.microservice.repository_url}:latest
    EOF
  }

  depends_on = [null_resource.docker_login, docker_image.microservice]
}

# Get the latest ECR image
data "aws_ecr_image" "microservice" {
  repository_name = aws_ecr_repository.microservice.name
  image_tag       = "latest"

  depends_on = [null_resource.docker_push]
}

# Call network module
module "network" {
  source = "./modules/network"
  
  environment    = var.environment
  vpc_cidr       = var.vpc_cidr
  allowed_ssh_ips = var.allowed_ssh_ips
}

# Call compute module
module "compute" {
  source = "./modules/compute"
  
  environment          = var.environment
  vpc_id               = module.network.vpc_id
  private_subnet_id    = module.network.private_subnet_id
  public_subnet_id     = module.network.public_subnet_id
  key_name             = aws_key_pair.deployer.key_name
  ecr_repository_url   = aws_ecr_repository.microservice.repository_url
  instance_type        = var.instance_type
  allowed_ssh_ips      = var.allowed_ssh_ips
}

# Call load_balancer module
module "load_balancer" {
  source = "./modules/load_balancer"
  
  environment       = var.environment
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  instance_id       = module.compute.instance_id
  security_group_id = module.compute.security_group_id
}
