terraform {
backend "s3" {
bucket = "devops-masters-terraform-silicon"
key    = "student-lab/terraform.tfstate"
region = "us-east-2"
}
}
