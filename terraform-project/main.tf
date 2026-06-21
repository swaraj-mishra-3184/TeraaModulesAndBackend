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
