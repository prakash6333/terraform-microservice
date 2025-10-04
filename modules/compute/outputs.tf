output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.microservice.id
}

output "instance_private_ip" {
  description = "Private IP of the EC2 instance"
  value       = aws_instance.microservice.private_ip
}

output "security_group_id" {
  description = "Security group ID for the instance"
  value       = aws_security_group.instance.id
}

output "lb_security_group_id" {
  description = "Security group ID for the load balancer"
  value       = aws_security_group.lb.id
}
