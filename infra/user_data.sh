#!/bin/bash
set -euo pipefail

# Log bootstrap activity
exec > >(tee -a /var/log/finpulze-bootstrap.log) 2>&1

echo "Starting FinPluze EC2 bootstrap..."

# Update system packages
dnf update -y

# Install Docker
dnf install -y docker cronie

# Enable and start Docker
systemctl enable docker
systemctl start docker

# Enable and start the cron service
systemctl enable crond
systemctl start crond

# Allow ec2-user to use Docker
usermod -aG docker ec2-user

# Create application deployment directory
mkdir -p /home/ec2-user/finpulze-deploy
chown ec2-user:ec2-user /home/ec2-user/finpulze-deploy

echo "FinPluze EC2 bootstrap completed."