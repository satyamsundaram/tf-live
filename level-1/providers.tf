# ============================================================================
# PROVIDERS.TF — Configures which cloud providers Terraform will talk to
# ============================================================================
#
# KEY CONCEPT: Providers
# A "provider" is a plugin that Terraform uses to interact with a cloud API.
# You MUST declare at least one provider. Terraform downloads the provider
# binary during `terraform init`.
#
# The `required_providers` block pins the provider VERSION so that everyone
# on the team (and CI) uses the same version. Without this, `terraform init`
# grabs the latest, which can introduce breaking changes.
#
# The `required_version` pins Terraform itself for the same reason.
# ============================================================================

terraform {
  # Pin Terraform CLI version — prevents running with an incompatible version
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws" # Where to download from (Terraform Registry)
      version = "~> 5.0"        # Allows 5.x but not 6.x (pessimistic constraint)
    }
  }
}

# Configure the AWS provider
# Terraform reads credentials from the AWS CLI profile / environment variables.
# Since you set AWS_PROFILE=terraform-admin (SSO), Terraform picks it up automatically.
provider "aws" {
  region = var.aws_region

  # default_tags applies these tags to EVERY resource created by this provider.
  # This is a best practice — ensures consistent tagging without repeating in every resource.
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "learning"
      ManagedBy   = "terraform"
    }
  }
}
