variable "name" {
  description = "Name tag for the EC2 instance and related resources"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ami" {
  description = "AMI ID for the instance. Defaults to latest Ubuntu 22.04 via data source if not set."
  type        = string
  default     = ""
}

variable "key_name" {
  description = "Name of the EC2 key pair for SSH access"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID to launch the instance in"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for the security group"
  type        = string
}

variable "domain" {
  description = "Domain name for the service (used in nginx and Certbot)"
  type        = string
}

variable "certbot_email" {
  description = "Email address for Let's Encrypt certificate registration"
  type        = string
}

variable "app_port" {
  description = "Port the application container listens on"
  type        = number
  default     = 3000
}

variable "nginx_conf" {
  description = "Contents of the nginx site config file"
  type        = string
}

variable "setup_script" {
  description = "Contents of the base provisioning script"
  type        = string
}

variable "associate_public_ip" {
  description = "Whether to associate a public IP address"
  type        = bool
  default     = true
}

variable "root_volume_size" {
  description = "Size of the root EBS volume in GB"
  type        = number
  default     = 20
}

variable "allowed_ssh_cidrs" {
  description = "CIDR blocks allowed to SSH into the instance"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
