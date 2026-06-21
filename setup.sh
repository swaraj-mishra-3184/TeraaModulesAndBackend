#!/bin/bash

PROJECT="terraform-project"

mkdir -p ${PROJECT}/modules/{vpc,security-group,ec2}

####################################

# backend.tf

####################################
cat > ${PROJECT}/backend.tf <<'EOF'
terraform {
backend "s3" {
bucket = "devops-masters-terraform-silicon"
key    = "student-lab/terraform.tfstate"
region = "us-east-2"
}
}
EOF

####################################

# provider.tf

####################################
cat > ${PROJECT}/provider.tf <<'EOF'
terraform {
required_version = ">= 1.5.0"

required_providers {
aws = {
source  = "hashicorp/aws"
version = "~> 5.0"
}
}
}

provider "aws" {
region = var.aws_region
}
EOF

####################################

# variables.tf

####################################
cat > ${PROJECT}/variables.tf <<'EOF'
variable "aws_region" {
default = "us-east-2"
}

variable "availability_zone" {
default = "us-east-2a"
}

variable "vpc_cidr" {
default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
default = "10.0.1.0/24"
}

variable "instance_type" {
default = "t2.micro"
}

variable "ami_id" {
default = "ami-0741dc526e1106ae5"
}

variable "key_name" {
description = "AWS Key Pair Name"
}
EOF

####################################

# terraform.tfvars

####################################
cat > ${PROJECT}/terraform.tfvars <<'EOF'
key_name = "student-key"
EOF

####################################

# root main.tf

####################################
cat > ${PROJECT}/main.tf <<'EOF'
module "vpc" {
source = "./modules/vpc"

vpc_cidr           = var.vpc_cidr
public_subnet_cidr = var.public_subnet_cidr
availability_zone  = var.availability_zone
}

module "security_group" {
source = "./modules/security-group"

vpc_id = module.vpc.vpc_id
}

module "ec2" {
source = "./modules/ec2"

ami_id         = var.ami_id
subnet_id      = module.vpc.public_subnet_id
security_group = module.security_group.sg_id
instance_type  = var.instance_type
key_name       = var.key_name
}
EOF

####################################

# outputs.tf

####################################
cat > ${PROJECT}/outputs.tf <<'EOF'
output "ec2_public_ip" {
value = module.ec2.public_ip
}

output "instance_id" {
value = module.ec2.instance_id
}
EOF

####################################

# VPC MODULE

####################################
cat > ${PROJECT}/modules/vpc/variables.tf <<'EOF'
variable "vpc_cidr" {}
variable "public_subnet_cidr" {}
variable "availability_zone" {}
EOF

cat > ${PROJECT}/modules/vpc/main.tf <<'EOF'
resource "aws_vpc" "main" {
cidr_block           = var.vpc_cidr
enable_dns_hostnames = true
enable_dns_support   = true

tags = {
Name = "student-vpc"
}
}

resource "aws_subnet" "public" {
vpc_id                  = aws_vpc.main.id
cidr_block              = var.public_subnet_cidr
availability_zone       = var.availability_zone
map_public_ip_on_launch = true

tags = {
Name = "public-subnet"
}
}

resource "aws_internet_gateway" "igw" {
vpc_id = aws_vpc.main.id

tags = {
Name = "student-igw"
}
}

resource "aws_route_table" "public_rt" {
vpc_id = aws_vpc.main.id

route {
cidr_block = "0.0.0.0/0"
gateway_id = aws_internet_gateway.igw.id
}

tags = {
Name = "public-route-table"
}
}

resource "aws_route_table_association" "public" {
subnet_id      = aws_subnet.public.id
route_table_id = aws_route_table.public_rt.id
}
EOF

cat > ${PROJECT}/modules/vpc/outputs.tf <<'EOF'
output "vpc_id" {
value = aws_vpc.main.id
}

output "public_subnet_id" {
value = aws_subnet.public.id
}
EOF

####################################

# SECURITY GROUP MODULE

####################################
cat > ${PROJECT}/modules/security-group/variables.tf <<'EOF'
variable "vpc_id" {}
EOF

cat > ${PROJECT}/modules/security-group/main.tf <<'EOF'
resource "aws_security_group" "allow_all" {
name        = "allow-all-sg"
description = "Allow all traffic"
vpc_id      = var.vpc_id

ingress {
from_port   = 0
to_port     = 0
protocol    = "-1"
cidr_blocks = ["0.0.0.0/0"]
}

egress {
from_port   = 0
to_port     = 0
protocol    = "-1"
cidr_blocks = ["0.0.0.0/0"]
}

tags = {
Name = "allow-all-sg"
}
}
EOF

cat > ${PROJECT}/modules/security-group/outputs.tf <<'EOF'
output "sg_id" {
value = aws_security_group.allow_all.id
}
EOF

####################################

# EC2 MODULE

####################################
cat > ${PROJECT}/modules/ec2/variables.tf <<'EOF'
variable "ami_id" {}
variable "subnet_id" {}
variable "security_group" {}
variable "instance_type" {}
variable "key_name" {}
EOF

cat > ${PROJECT}/modules/ec2/main.tf <<'EOF'
resource "aws_instance" "web" {
ami                         = var.ami_id
instance_type               = var.instance_type
subnet_id                   = var.subnet_id
vpc_security_group_ids      = [var.security_group]
associate_public_ip_address = true
key_name                    = var.key_name

user_data = <<-EOF2
#!/bin/bash
yum update -y
yum install -y nginx

systemctl enable nginx
systemctl start nginx
EOF2

tags = {
Name = "student-ec2"
}
}
EOF

cat > ${PROJECT}/modules/ec2/outputs.tf <<'EOF'
output "instance_id" {
value = aws_instance.web.id
}

output "public_ip" {
value = aws_instance.web.public_ip
}
EOF

echo ""
echo "Project created successfully."
echo ""
echo "cd terraform-project"
echo "terraform init"
echo "terraform validate"
echo "terraform plan"
echo "terraform apply -auto-approve"
echo ""
echo "SSH:"
echo "ssh -i student-key.pem ec2-user@<PUBLIC_IP>"

