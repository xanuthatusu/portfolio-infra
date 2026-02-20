terraform {
  required_version = ">= 1.5"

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

module "ec2" {
  source = "../../modules/ec2-service"

  name           = "portfolio"
  instance_type  = var.instance_type
  key_name       = var.key_name
  subnet_id      = var.subnet_id
  vpc_id         = var.vpc_id
  domain         = var.domain
  certbot_email  = var.certbot_email
  app_port       = 3000
  nginx_conf     = file("${path.module}/nginx.conf")
  setup_script   = file("${path.root}/../../scripts/base-setup.sh")

  allowed_ssh_cidrs = var.allowed_ssh_cidrs
}

output "instance_id" {
  value = module.ec2.instance_id
}

output "public_ip" {
  value = module.ec2.public_ip
}

output "public_dns" {
  value = module.ec2.public_dns
}
