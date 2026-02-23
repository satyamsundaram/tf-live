# ============================================================================
# LEVEL 3 — Consuming a Module from a Git Source
# ============================================================================
#
# KEY CONCEPT: Module Sources
# Terraform modules can be sourced from:
#   1. Local path:     source = "../modules/vpc"        (dev only)
#   2. Git URL:        source = "git::https://...?ref=" (production)
#   3. Terraform Registry: source = "hashicorp/vpc/aws" (public modules)
#   4. S3/GCS:         source = "s3::https://..."       (private)
#
# We use Git URL with a TAG REF — this is the production pattern:
#   source = "git::https://github.com/ORG/tf-modules.git//modules/vpc?ref=v0.1.0"
#
# The double-slash // separates the REPO from the MODULE PATH within the repo.
# The ?ref=v0.1.0 pins to a specific git tag — CRITICAL for stability.
# Without ?ref, Terraform uses the default branch (HEAD), which can change
# under your feet. Pinning versions is a best practice.
#
# KEY CONCEPT: Module Versioning Strategy
#   v0.1.0 → initial module
#   v0.2.0 → new features (backwards compatible)
#   v1.0.0 → stable, production-ready interface
#   v2.0.0 → breaking changes to inputs/outputs
# ============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "learn-tf-state-127408798739"
    key            = "level-3/us-east-1/vpc/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = "learn-tf"
      Environment = "learning"
      ManagedBy   = "terraform"
    }
  }
}

# ============================================================================
# Call the VPC module
# ============================================================================
# Notice how CLEAN this is compared to Level 1's 200-line main.tf.
# The module encapsulates all the complexity. This consumer just
# declares WHAT it wants, not HOW to build it.
#
# This is the power of modules:
#   Level 1: ~200 lines of VPC code
#   Level 3: ~20 lines calling a module
# ============================================================================

module "vpc" {
  source = "git::https://github.com/satyamsundaram/tf-modules.git//modules/vpc?ref=v0.1.0"

  vpc_name = "learn-tf"
  vpc_cidr = "10.0.0.0/16"

  subnets = {
    "public-1a" = {
      cidr_block        = "10.0.1.0/24"
      availability_zone = "us-east-1a"
      public            = true
    }
    "public-1b" = {
      cidr_block        = "10.0.2.0/24"
      availability_zone = "us-east-1b"
      public            = true
    }
    "private-1a" = {
      cidr_block        = "10.0.101.0/24"
      availability_zone = "us-east-1a"
      public            = false
    }
    "private-1b" = {
      cidr_block        = "10.0.102.0/24"
      availability_zone = "us-east-1b"
      public            = false
    }
  }

  enable_nat_gateway = false

  tags = {
    Level = "3"
  }
}

# ============================================================================
# OUTPUTS — Pass through module outputs
# ============================================================================
# When consuming a module, you access its outputs as:
#   module.<MODULE_NAME>.<OUTPUT_NAME>

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "subnet_details" {
  value = module.vpc.subnet_details
}
