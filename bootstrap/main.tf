# ============================================================================
# BOOTSTRAP — One-time setup for Terraform remote state infrastructure
# ============================================================================
#
# THE CHICKEN-AND-EGG PROBLEM:
# Terraform needs a backend to store state. But the backend (S3 + DynamoDB)
# is itself infrastructure that needs to be created. So who manages it?
#
# Solution: This bootstrap config uses LOCAL state to create the remote
# state infrastructure. It's the ONE exception to "always use remote state."
# You run this once, then never touch it again.
#
# IMPORTANT: This bootstrap's own state stays local (committed to git or
# stored securely). It's a tiny, rarely-changed config — the risk is low.
# ============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # LOCAL state — intentional! This is the bootstrap.
  # Do NOT add a remote backend here.
}

provider "aws" {
  region = "us-east-1" # State infra lives in one region

  default_tags {
    tags = {
      Project   = "terraform-bootstrap"
      ManagedBy = "terraform"
    }
  }
}

# ============================================================================
# S3 BUCKET — Stores .tfstate files
# ============================================================================
# KEY CONCEPT: Why S3?
#   - Durable (99.999999999% — 11 nines)
#   - Supports versioning (rollback corrupt state)
#   - Supports encryption (state contains secrets!)
#   - Supports access control via IAM
# ============================================================================

resource "aws_s3_bucket" "terraform_state" {
  bucket = "learn-tf-state-${data.aws_caller_identity.current.account_id}"

  # Prevent accidental deletion — Terraform will refuse to destroy this bucket
  # Remove this only if you're intentionally tearing everything down
  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name = "Terraform State"
  }
}

# KEY CONCEPT: lifecycle { prevent_destroy = true }
# This is a SAFETY NET. If someone runs `terraform destroy` or removes this
# resource from config, Terraform will ERROR instead of deleting the bucket.
# Your state files are precious — losing them means Terraform "forgets"
# about all your infrastructure.

# Enable versioning — every state update creates a new version
# If state gets corrupted, you can roll back to a previous version
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt state at rest — state files contain sensitive data
# (resource IDs, outputs, sometimes passwords)
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms" # AES-256 also works, KMS gives you audit trail
    }
  }
}

# Block ALL public access — state files should never be public
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


# ============================================================================
# DYNAMODB TABLE — State locking
# ============================================================================
# KEY CONCEPT: Why locking?
# Without locking, two people running `terraform apply` at the same time
# can write to the same state file simultaneously → STATE CORRUPTION.
#
# DynamoDB provides a distributed lock:
#   1. Before plan/apply, Terraform writes a lock entry (your identity + timestamp)
#   2. If another process tries, it sees the lock → ERROR "state is locked"
#   3. After plan/apply, Terraform releases the lock
#
# The table is tiny — just one row per active lock. On-Demand billing = ~$0/mo.
# ============================================================================

resource "aws_dynamodb_table" "terraform_locks" {
  name         = "terraform-locks"
  billing_mode = "PAY_PER_REQUEST" # On-demand — no capacity planning needed

  # Terraform requires exactly this partition key name
  hash_key = "LockID"

  attribute {
    name = "LockID"
    type = "S" # String
  }

  tags = {
    Name = "Terraform State Locks"
  }
}


# ============================================================================
# DATA SOURCE — Get current AWS account ID dynamically
# ============================================================================
# KEY CONCEPT: Data Sources
# A data source READS existing information (doesn't create anything).
# Here we read the account ID so the S3 bucket name is globally unique.
# Format: data "<PROVIDER>_<TYPE>" "<LOCAL_NAME>" { ... }
# Reference: data.<PROVIDER>_<TYPE>.<LOCAL_NAME>.<attribute>
# ============================================================================

data "aws_caller_identity" "current" {}


# ============================================================================
# OUTPUTS
# ============================================================================

output "state_bucket_name" {
  description = "S3 bucket name for Terraform state"
  value       = aws_s3_bucket.terraform_state.id
}

output "state_bucket_arn" {
  description = "S3 bucket ARN for Terraform state"
  value       = aws_s3_bucket.terraform_state.arn
}

output "dynamodb_table_name" {
  description = "DynamoDB table name for state locking"
  value       = aws_dynamodb_table.terraform_locks.id
}

output "account_id" {
  description = "AWS Account ID"
  value       = data.aws_caller_identity.current.account_id
}
