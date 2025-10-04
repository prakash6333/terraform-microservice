output "load_balancer_url" {
  description = "Load Balancer URL"
  value       = module.load_balancer.lb_dns_name
}

output "instance_private_ip" {
  description = "Private IP of the EC2 instance"
  value       = module.compute.instance_private_ip
}

output "ssh_private_key_path" {
  description = "Path to the generated SSH private key"
  value       = local_file.private_key.filename
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = aws_ecr_repository.microservice.repository_url
}

output "ssh_command" {
  description = "SSH command to connect to the instance"
  value       = "ssh -i ${local_file.private_key.filename} ec2-user@${module.compute.instance_private_ip}"
}
