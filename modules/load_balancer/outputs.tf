output "lb_dns_name" {
  description = "Load Balancer DNS name"
  value       = aws_lb.microservice.dns_name
}

output "lb_arn" {
  description = "Load Balancer ARN"
  value       = aws_lb.microservice.arn
}

output "target_group_arn" {
  description = "Target Group ARN"
  value       = aws_lb_target_group.microservice.arn
}
