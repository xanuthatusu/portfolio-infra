terraform {
  backend "s3" {
    bucket = "CHANGEME-terraform-state"
    key    = "services/portfolio/terraform.tfstate"
    region = "us-east-1"
  }
}
