# AWS GPU VM - client sample

Minimal Terraform for a CarbonForge demo host on AWS.

- **Single file:** [`main.tf`](./main.tf)
- **First-boot deploy:** [`startup.sh`](./startup.sh)
- **Client guide:** [`CLIENT-QUICKSTART.md`](./CLIENT-QUICKSTART.md)

```bash
cp terraform.tfvars.example terraform.tfvars
# set key_name, container_image, license_file, gcp_access_token
# (image URI + license + pull token come from the CarbonForge website)
terraform init && terraform apply
```
