variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "allowed_ssh_ips" {
  description = "List of IP addresses allowed to SSH into the instance"
  type        = list(string)
}
