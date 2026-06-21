#!/bin/bash

mkdir -p terraform-ec2-ip-project

cd terraform-ec2-ip-project || exit

####################################

# provider.tf

####################################
cat > provider.tf <<'EOF'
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
cat > variables.tf <<'EOF'
variable "aws_region" {
default = "us-east-2"
}

variable "ami_id" {
default = "ami-0741dc526e1106ae5"
}

variable "instance_type" {
default = "t2.micro"
}

variable "key_name" {
description = "AWS Key Pair Name"
}

variable "vpc_cidr" {
default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
default = "10.0.1.0/24"
}
EOF

####################################

# terraform.tfvars

####################################
cat > terraform.tfvars <<'EOF'
key_name = "student-key"
EOF

####################################

# main.tf

####################################
cat > main.tf <<'EOF'
resource "aws_vpc" "main" {
cidr_block           = var.vpc_cidr
enable_dns_hostnames = true

tags = {
Name = "student-vpc"
}
}

resource "aws_subnet" "public" {
vpc_id                  = aws_vpc.main.id
cidr_block              = var.public_subnet_cidr
availability_zone       = "us-east-2a"
map_public_ip_on_launch = true

tags = {
Name = "public-subnet"
}
}

resource "aws_internet_gateway" "igw" {
vpc_id = aws_vpc.main.id
}

resource "aws_route_table" "public_rt" {
vpc_id = aws_vpc.main.id

route {
cidr_block = "0.0.0.0/0"
gateway_id = aws_internet_gateway.igw.id
}
}

resource "aws_route_table_association" "public_assoc" {
subnet_id      = aws_subnet.public.id
route_table_id = aws_route_table.public_rt.id
}

resource "aws_security_group" "allow_ssh" {
name   = "allow-ssh"
vpc_id = aws_vpc.main.id

ingress {
description = "All Traffic"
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
}

resource "aws_instance" "web" {
ami                         = var.ami_id
instance_type               = var.instance_type
subnet_id                   = aws_subnet.public.id
key_name                    = var.key_name
associate_public_ip_address = true

vpc_security_group_ids = [
aws_security_group.allow_ssh.id
]

user_data = <<-EOF2
#!/bin/bash

TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" 
-H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

PUBLIC_IP=$(curl -s 
-H "X-aws-ec2-metadata-token: $TOKEN" 
http://169.254.169.254/latest/meta-data/public-ipv4)

echo "$PUBLIC_IP" > /home/ec2-user/ip.txt

chown ec2-user:ec2-user /home/ec2-user/ip.txt
chmod 644 /home/ec2-user/ip.txt
EOF2

tags = {
Name = "student-ec2"
}
}
EOF

####################################

# outputs.tf

####################################
cat > outputs.tf <<'EOF'
output "instance_id" {
value = aws_instance.web.id
}

output "public_ip" {
value = aws_instance.web.public_ip
}

output "ssh_command" {
value = "ssh -i student-key.pem ec2-user@${aws_instance.web.public_ip}"
}
EOF

echo ""
echo "Project Created Successfully"
echo ""
echo "Commands:"
echo "terraform init"
echo "terraform plan"
echo "terraform apply -auto-approve"
echo ""
echo "Verify:"
echo "terraform output public_ip"
echo "ssh -i student-key.pem ec2-user@<PUBLIC_IP>"
echo "cat /home/ec2-user/ip.txt"
