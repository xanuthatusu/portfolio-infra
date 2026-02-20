#!/bin/bash
set -euo pipefail

# ------------------------------------------------------------------
# Base provisioning script for Ubuntu EC2 instances.
# Installs Docker, nginx, Certbot, and AWS CLI, then configures
# nginx with the provided site config and obtains an SSL certificate.
#
# Usage:
#   ./base-setup.sh \
#     --domain example.com \
#     --email admin@example.com \
#     --app-port 3000 \
#     --nginx-conf /path/to/nginx.conf
#
# Can be run standalone on a fresh instance or injected via
# Terraform user_data in the ec2-service module.
# ------------------------------------------------------------------

DOMAIN=""
EMAIL=""
APP_PORT=""
NGINX_CONF=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --domain)     DOMAIN="$2";     shift 2 ;;
    --email)      EMAIL="$2";      shift 2 ;;
    --app-port)   APP_PORT="$2";   shift 2 ;;
    --nginx-conf) NGINX_CONF="$2"; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

if [[ -z "$DOMAIN" || -z "$EMAIL" || -z "$APP_PORT" || -z "$NGINX_CONF" ]]; then
  echo "All flags are required: --domain, --email, --app-port, --nginx-conf" >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "==> Updating system packages"
apt-get update -y
apt-get upgrade -y

# ------------------------------------------------------------------
# Docker (official repo)
# ------------------------------------------------------------------
echo "==> Installing Docker"
apt-get install -y ca-certificates curl gnupg

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  > /etc/apt/sources.list.d/docker.list

apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin

systemctl enable docker
systemctl start docker

# Let the default ubuntu user run docker without sudo
usermod -aG docker ubuntu || true

# ------------------------------------------------------------------
# nginx
# ------------------------------------------------------------------
echo "==> Installing nginx"
apt-get install -y nginx

rm -f /etc/nginx/sites-enabled/default

cp "$NGINX_CONF" /etc/nginx/sites-available/"$DOMAIN"
ln -sf /etc/nginx/sites-available/"$DOMAIN" /etc/nginx/sites-enabled/"$DOMAIN"

SITE_CONF=/etc/nginx/sites-available/"$DOMAIN"
content=$(< "$SITE_CONF")
content=${content//\{\{DOMAIN\}\}/$DOMAIN}
content=${content//\{\{APP_PORT\}\}/$APP_PORT}
printf '%s\n' "$content" > "$SITE_CONF"

nginx -t
systemctl enable nginx
systemctl restart nginx

# ------------------------------------------------------------------
# Certbot (via snap)
# ------------------------------------------------------------------
echo "==> Installing Certbot"
snap install --classic certbot 2>/dev/null || true
ln -sf /snap/bin/certbot /usr/bin/certbot

# Obtain certificate — will fail if DNS doesn't point here yet.
# In that case, SSH in and re-run:
#   sudo certbot --nginx -d <domain> --non-interactive --agree-tos -m <email>
certbot --nginx \
  -d "$DOMAIN" \
  --non-interactive \
  --agree-tos \
  -m "$EMAIL" || echo "WARNING: Certbot failed — DNS may not point to this instance yet. Run certbot manually after DNS propagates."

# ------------------------------------------------------------------
# AWS CLI v2
# ------------------------------------------------------------------
echo "==> Installing AWS CLI"
if ! command -v aws &>/dev/null; then
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
  apt-get install -y unzip
  unzip -qo /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install
  rm -rf /tmp/awscliv2.zip /tmp/aws
fi

echo "==> Provisioning complete for $DOMAIN"
