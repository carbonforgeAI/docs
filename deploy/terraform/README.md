# Terraform samples

Infrastructure samples to stand up a GPU host that runs the CarbonForge container, organized by
cloud provider.

| Provider | Sample | What it provisions |
|----------|--------|--------------------|
| [aws/](aws/) | GPU VM (EC2) | A p5.4xlarge (H100 80GB) with the Deep Learning AMI, a security group for SSH and inference, and an optional first-boot pull of the CarbonForge container. Start with [aws/CLIENT-QUICKSTART.md](aws/CLIENT-QUICKSTART.md). |

GCP variants (GPU VM and GKE) will follow under their own provider folders.
