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
