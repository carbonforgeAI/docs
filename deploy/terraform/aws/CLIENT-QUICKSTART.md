# CarbonForge on AWS - client sample (minimal)

Terraform creates a **GPU VM** and optionally deploys the CarbonForge container on first boot (pull from GCP Artifact Registry).

## What you get

- 1× **p5.4xlarge** (NVIDIA H100 80GB)
- **150 GB** disk
- Deep Learning AMI (NVIDIA drivers)
- Security group: **SSH :22** + **API :8000**
- Public IP
- Optional first-boot: Docker login → pull `cf-bundle` → `docker compose up`

## 1. Configure

```bash
cd deploy/terraform/aws
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with values from CarbonForge:

| Variable | Purpose |
|----------|---------|
| `key_name` | Existing EC2 key pair in the region |
| `container_image` | Full image URI from CarbonForge |
| `license_file` | Local path to the license file from CarbonForge |
| `gcp_access_token` | Pull token from the CarbonForge website |

Paste the token into `gcp_access_token` and set `license_file` / `container_image`, then apply soon (the token expires).

## 2. Provision + deploy

```bash
terraform init
terraform apply
terraform output
```

First boot runs `startup.sh` (log: `/var/log/carbonforge-startup.log`). Image pull can take several minutes.

```bash
# watch deploy on the VM
terraform output -raw startup_log_hint
```

`user_data_replace_on_change = true`: changing license/token/image recreates the instance so first-boot runs again.

## 3. Test / destroy

```bash
curl http://PUBLIC_IP:8000/v1/models
terraform destroy
```

Restrict `allowed_cidr` to your IP when possible.

## Notes

- Token + license are passed into EC2 user data and Terraform state. Do not commit `terraform.tfvars` with real secrets.
- If deploy vars are empty, the VM is still created; container deploy is skipped (`deploy_container` output = `false`).
