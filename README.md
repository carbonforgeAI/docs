<div align="center">
<img src="assets/logo.jpeg" alt="CarbonForge" width="35%"/>
<h1>CarbonForge Docs &amp; Deployment</h1>

[![Website](https://img.shields.io/badge/website-carbonforge.ai-23d175.svg)](https://carbonforge.ai/en/)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-carbon--forge-0077B5.svg?logo=linkedin&logoColor=white)](https://www.linkedin.com/company/carbon-forge/)
![Slack - coming soon](https://img.shields.io/badge/Slack-coming%20soon-lightgrey.svg)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-844FBA.svg?logo=terraform&logoColor=white)](deploy/terraform/)
[![License: Proprietary](https://img.shields.io/badge/license-Proprietary-lightgrey.svg)](LICENSE)

</div>

---

Documentation and deployment assets for the CarbonForge GPU energy-optimization stack: customer and
operator guides alongside the infrastructure recipes that stand up a host to run the product.

CarbonForge ships as a single licensed binary (`carbonforge-runtime`) that supervises a live
vLLM/SGLang server and drives a closed control loop to optimize the GPU operating point against the
customer's SLO. This repo holds the material around that product: how to provision a host for it and
how to operate it.

## Contents

| Area | What is here |
|------|--------------|
| [deploy/terraform/aws/](deploy/terraform/aws/) | AWS GPU VM provisioning (Terraform): a p5.4xlarge (H100 80GB) EC2 host on the Deep Learning AMI, a security group for SSH and TCP 8000, and an optional first-boot pull of the CarbonForge container. See [CLIENT-QUICKSTART.md](deploy/terraform/aws/CLIENT-QUICKSTART.md). |

More providers and guides land here over time; each carries its own README with the specifics.

## Quick start (provision a GPU host)

```bash
cd deploy/terraform/aws
cp terraform.tfvars.example terraform.tfvars   # set key_name; image / license / pull token from CarbonForge
terraform init
terraform apply
```

See [deploy/terraform/aws/CLIENT-QUICKSTART.md](deploy/terraform/aws/CLIENT-QUICKSTART.md) for the
full client walkthrough, testing, and teardown.

## License

CarbonForge is proprietary software. See [LICENSE](LICENSE).
