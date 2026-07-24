# CarbonForge - minimal GPU VM on AWS (client sample)
#
# Creates: 1x p5.4xlarge (NVIDIA H100), security group (22 + 8000), public IP.
# Optional: first-boot script pulls cf-bundle from GCP Artifact Registry and runs it.
#
#   cp terraform.tfvars.example terraform.tfvars   # set key, license, token, image tag
#   terraform init && terraform apply
#   terraform destroy

terraform {
  required_version = ">= 1.5.0"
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

# ---------------------------------------------------------------------------
# Variables (override in terraform.tfvars)
# ---------------------------------------------------------------------------
variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "instance_name" {
  type    = string
  default = "cf-demo"
}

variable "instance_type" {
  description = "p5.4xlarge = 1x NVIDIA H100 80GB"
  type        = string
  default     = "p5.4xlarge"
}

variable "availability_zone" {
  description = "AZ for the instance (P5 capacity varies by AZ). Empty = first default subnet."
  type        = string
  default     = ""
}

variable "root_volume_size_gb" {
  type    = number
  default = 150
}

variable "allowed_cidr" {
  description = "Who can SSH and reach :8000 (prefer your IP/32)."
  type        = string
  default     = "0.0.0.0/0"
}

variable "key_name" {
  description = "Existing EC2 key pair name (recommended)."
  type        = string
  default     = ""
}

variable "ssh_user" {
  type    = string
  default = "ubuntu"
}

variable "install_docker" {
  description = "Install Docker + NVIDIA Container Toolkit on first boot if missing."
  type        = bool
  default     = true
}

variable "deploy_container_on_startup" {
  description = "Pull the image from GCP Artifact Registry and start it on first boot."
  type        = bool
  default     = false
}

variable "container_image" {
  description = "Full container image URI from CarbonForge (registry/repo/image:tag)."
  type        = string
  default     = ""
}

variable "license_file" {
  description = "Path (on the machine running Terraform) to the CarbonForge license file."
  type        = string
  default     = ""
}

variable "gcp_access_token" {
  description = "Registry pull token from the CarbonForge website (used as docker login password)."
  type        = string
  sensitive   = true
  default     = ""
}

variable "license_file_path_on_vm" {
  description = "Host path to the license file bind-mounted into the container."
  type        = string
  default     = "/opt/carbonforge/license.key"
}

variable "cf_scheduler" {
  description = "CF_SCHEDULER env for the container."
  type        = string
  default     = "ltr-promptlen"
}

variable "cf_vllm_model" {
  description = "CF_VLLM_MODEL env for the container."
  type        = string
  default     = "TinyLlama/TinyLlama-1.1B-Chat-v1.0"
}

# ---------------------------------------------------------------------------
# Locals
# ---------------------------------------------------------------------------
locals {
  deploy_container = (
    var.deploy_container_on_startup &&
    var.container_image != "" &&
    var.license_file != "" &&
    var.gcp_access_token != ""
  )

  # e.g. us-central1-docker.pkg.dev from the full image URI
  registry_host = var.container_image != "" ? split("/", var.container_image)[0] : ""

  user_data = templatefile("${path.module}/startup.sh", {
    install_docker   = var.install_docker
    ssh_user         = var.ssh_user
    deploy_container = local.deploy_container
    container_image  = var.container_image
    registry_host    = local.registry_host
    license_path     = var.license_file_path_on_vm
    license_b64      = local.deploy_container ? base64encode(file(var.license_file)) : ""
    gcp_token_b64    = local.deploy_container ? base64encode(var.gcp_access_token) : ""
    cf_scheduler     = var.cf_scheduler
    cf_vllm_model    = var.cf_vllm_model
  })
}

# ---------------------------------------------------------------------------
# Data: default VPC + Deep Learning AMI (NVIDIA drivers included)
# ---------------------------------------------------------------------------
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  dynamic "filter" {
    for_each = var.availability_zone != "" ? [var.availability_zone] : []
    content {
      name   = "availability-zone"
      values = [filter.value]
    }
  }
}

data "aws_ami" "dlami" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Deep Learning Base OSS Nvidia Driver GPU AMI (Ubuntu 22.04)*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# ---------------------------------------------------------------------------
# Security group: SSH + inference
# ---------------------------------------------------------------------------
resource "aws_security_group" "cf" {
  name        = "${var.instance_name}-sg"
  description = "CarbonForge demo: SSH and :8000"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  ingress {
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.instance_name}-sg" }
}

# ---------------------------------------------------------------------------
# GPU instance
# ---------------------------------------------------------------------------
resource "aws_instance" "cf" {
  ami                         = data.aws_ami.dlami.id
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.default.ids[0]
  vpc_security_group_ids      = [aws_security_group.cf.id]
  key_name                    = var.key_name != "" ? var.key_name : null
  associate_public_ip_address = true
  user_data                   = local.user_data
  user_data_replace_on_change = true

  root_block_device {
    volume_size = var.root_volume_size_gb
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = var.instance_name }
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------
output "public_ip" {
  value = aws_instance.cf.public_ip
}

output "ssh_command" {
  value = "ssh -i YOUR_KEY ${var.ssh_user}@${aws_instance.cf.public_ip}"
}

output "endpoint" {
  value = "http://${aws_instance.cf.public_ip}:8000"
}

output "container_image" {
  description = "Container image URI used for deploy (empty if unset)."
  value       = var.container_image
}

output "startup_log_hint" {
  description = "On the VM, inspect first-boot deploy logs."
  value       = "ssh -i YOUR_KEY ${var.ssh_user}@${aws_instance.cf.public_ip} 'sudo tail -f /var/log/carbonforge-startup.log'"
}

output "deploy_container" {
  description = "Whether first-boot will pull and start the container."
  # The boolean derives from gcp_access_token (sensitive) but is not itself a
  # secret; nonsensitive() lets Terraform export it so the client can confirm
  # whether the container deploy was configured.
  value       = nonsensitive(local.deploy_container)
}
