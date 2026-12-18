variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-north-1"
}

variable "admin_cidr" {
  description = "Public IPv4 address authorised for SSH access, specified as a /32 CIDR"
  type        = string
}

variable "key_name" {
  description = "Name of an existing AWS EC2 key pair"
  type        = string
}
