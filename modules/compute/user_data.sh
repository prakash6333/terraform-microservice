#!/bin/bash
yum update -y
amazon-linux-extras install docker -y
service docker start
usermod -a -G docker ec2-user

# Login to ECR
aws ecr get-login-password --region ${region} | docker login --username AWS --password-stdin ${ecr_repository_url}

# Pull and run the container
docker pull ${ecr_repository_url}:latest
docker run -d -p 80:80 --name microservice ${ecr_repository_url}:latest
