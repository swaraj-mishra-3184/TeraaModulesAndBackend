output "instance_id" {
value = aws_instance.web.id
}

output "public_ip" {
value = aws_instance.web.public_ip
}

output "ssh_command" {
value = "ssh -i student-key.pem ec2-user@${aws_instance.web.public_ip}"
}
