
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# 1. Create the VPC
resource "aws_vpc" "main_network" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name      = "finpulze-vpc"
    ManagedBy = "Terraform"
  }
}

# 3. Create a public subnet
resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.main_network.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "eu-north-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "finpulze-public-subnet"
  }
}

# 4. Create an Internet Gateway
resource "aws_internet_gateway" "gateway" {
  vpc_id = aws_vpc.main_network.id

  tags = {
    Name = "finpulze-internet-gateway"
  }
}

# 5. Create a route table
resource "aws_route_table" "public_route" {
  vpc_id = aws_vpc.main_network.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gateway.id
  }

  tags = {
    Name = "finpulze-public-route"
  }
}

# 6. Associate the route table with the subnet
resource "aws_route_table_association" "public_association" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_route.id
}

# S3 Gateway VPC Endpoint for private S3 access
resource "aws_vpc_endpoint" "s3_gateway" {
  vpc_id            = aws_vpc.main_network.id
  service_name      = "com.amazonaws.eu-north-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.public_route.id]

  tags = {
    Name      = "finpulze-s3-gateway-endpoint"
    ManagedBy = "Terraform"
  }
}
data "aws_prefix_list" "s3" {
  name = "com.amazonaws.eu-north-1.s3"
}

# 7. Create Security Group
resource "aws_security_group" "finpulze_sg" {
  name        = "finpulze-security-group"
  description = "Allow HTTP, HTTPS and restricted SSH access"
  vpc_id      = aws_vpc.main_network.id

  # HTTP
  ingress {
    description = "HTTP traffic"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS
  ingress {
    description = "HTTPS traffic"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH - restricted to administrator's IP
  ingress {
    description = "SSH administration"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  # Outbound traffic
  # Allow HTTPS access to Amazon S3 only
  egress {
    description     = "HTTPS access to Amazon S3"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    prefix_list_ids = [data.aws_prefix_list.s3.id]
  }

  tags = {
    Name = "finpulze-security-group"
  }
}

# 8. Find the latest Amazon Linux 2023 image
data "aws_ami" "amazon_linux" {
  most_recent = false
  owners      = ["amazon"]

  filter {
    name   = "image-id"
    values = ["ami-02cb733bc28dbabb2"]
  }
}


# 9. Provision EC2 instance
resource "aws_instance" "finpulze_server" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.finpulze_sg.id]
  key_name               = var.key_name
  iam_instance_profile   = aws_iam_instance_profile.finpulze_profile.name
  user_data              = file("${path.module}/user_data.sh")

  root_block_device {
    encrypted = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name      = "finpulze-ec2-server"
    ManagedBy = "Terraform"
  }
}

#10 CloudWatch alarm for high EC2 CPU utilization
resource "aws_cloudwatch_metric_alarm" "ec2_cpu_high" {
  alarm_name          = "finpulze-ec2-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Triggers when EC2 average CPU utilization exceeds 80% for two consecutive evaluation periods."

  dimensions = {
    InstanceId = aws_instance.finpulze_server.id
  }

  treat_missing_data = "notBreaching"
}

# 11. S3 bucket for PostgreSQL backups
resource "aws_s3_bucket" "finpulze_backups" {
  bucket_prefix = "finpulze-postgres-backups-"

  tags = {
    Name      = "finpulze-postgres-backups"
    ManagedBy = "Terraform"
    Purpose   = "PostgreSQL backups"
  }
}

# Enable bucket versioning
resource "aws_s3_bucket_versioning" "backup_versioning" {
  bucket = aws_s3_bucket.finpulze_backups.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Enable server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "backup_encryption" {
  bucket = aws_s3_bucket.finpulze_backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Block all public access
resource "aws_s3_bucket_public_access_block" "backup_public_access" {
  bucket = aws_s3_bucket.finpulze_backups.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 12. IAM role for EC2 to upload PostgreSQL backups to S3
resource "aws_iam_role" "finpulze_ec2_role" {
  name = "finpulze-ec2-s3-backup-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

# Allow EC2 to upload backup files to the FinPluze S3 bucket
resource "aws_iam_role_policy" "finpulze_s3_backup_policy" {
  name = "finpulze-s3-backup-policy"
  role = aws_iam_role.finpulze_ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:PutObject",
        "s3:AbortMultipartUpload",
        "s3:ListMultipartUploadParts"
      ]
      Resource = "${aws_s3_bucket.finpulze_backups.arn}/*"
    }]
  })
}

# EC2 instance profile
resource "aws_iam_instance_profile" "finpulze_profile" {
  name = "finpulze-ec2-instance-profile"
  role = aws_iam_role.finpulze_ec2_role.name
}
output "backup_bucket_name" {
  description = "Name of the FinPluze PostgreSQL backup bucket"
  value       = aws_s3_bucket.finpulze_backups.bucket
}
