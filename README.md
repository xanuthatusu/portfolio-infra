# Infrastructure

Terraform configs and provisioning scripts for managing EC2 instances across multiple services.

## Structure

```
modules/ec2-service/   Reusable Terraform module (EC2 + security group + user_data)
scripts/base-setup.sh  Shared provisioning script (Docker, nginx, Certbot, AWS CLI)
services/<name>/       Per-service Terraform root with nginx config and variables
```

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.5
- AWS credentials configured (`aws configure` or environment variables)
- An S3 bucket for Terraform remote state (update `backend.tf` in each service)
- An EC2 key pair created in your target region

## Deploying a service

```bash
cd services/portfolio

# Copy the example and fill in your values
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars

terraform init
terraform plan     # review what will be created
terraform apply    # create the instance
```

Terraform outputs the instance's public IP. Point your domain's DNS to that IP, then SSH in to verify Certbot obtained the certificate:

```bash
ssh -i ~/.ssh/your-key.pem ubuntu@<public-ip>
sudo certbot certificates
```

If Certbot failed during provisioning (DNS wasn't ready), re-run it manually:

```bash
sudo certbot --nginx -d yourdomain.com --non-interactive --agree-tos -m you@example.com
```

## Recreating a lost instance

```bash
cd services/portfolio
terraform apply
```

Terraform detects the instance is gone and creates a new one. Update DNS if the IP changed (or attach an Elastic IP to avoid this).

Then re-deploy the application from the service's own repo (e.g. re-run the GitHub Actions workflow).

## Adding a new service

1. Create `services/<name>/`
2. Copy `main.tf`, `variables.tf`, `backend.tf`, and `terraform.tfvars.example` from an existing service
3. Write a new `nginx.conf` with the appropriate domain and port
4. Update `backend.tf` with a unique state key (`services/<name>/terraform.tfstate`)
5. Update `main.tf` to set `name`, `app_port`, and any other service-specific values
6. `terraform init && terraform apply`

## Running base-setup.sh standalone

The setup script can also be run directly on a fresh Ubuntu instance without Terraform:

```bash
scp scripts/base-setup.sh services/portfolio/nginx.conf ubuntu@<ip>:/tmp/
ssh ubuntu@<ip>
sudo /tmp/base-setup.sh \
  --domain yourdomain.com \
  --email you@example.com \
  --app-port 3000 \
  --nginx-conf /tmp/nginx.conf
```
