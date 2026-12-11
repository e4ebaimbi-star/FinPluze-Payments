variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-north-1"
}

variable "admin_cidr" {
  description = "Your public IP address in CIDR notation, ending in /32"
  type        = string
}

variable "key_name" {
  description = "Name of an existing AWS EC2 key pair"
  type        = string
}
