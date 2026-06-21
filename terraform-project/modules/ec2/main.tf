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
