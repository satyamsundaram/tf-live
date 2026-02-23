# ============================================================================
# BACKEND.TF — Remote state configuration (Level 2)
# ============================================================================
#
# KEY CONCEPT: Remote Backends
# A "backend" tells Terraform WHERE to store state. By default, it's local
# (a file on disk). Remote backends store state in a shared location so:
#   1. Multiple people can access the same state
#   2. State is backed up and versioned automatically
#   3. Locking prevents concurrent modifications
#
# THE S3 BACKEND is the most common for AWS:
#   - S3 bucket → stores the .tfstate file
#   - DynamoDB table → provides distributed locking
#   - KMS → encrypts state at rest
#
# KEY CONCEPT: State File Path (the "key")
#   The `key` determines WHERE in the bucket the state file lives.
#   Convention: <environment>/<region>/<component>/terraform.tfstate
#   This gives you STATE ISOLATION — each component has its own state file.
#
#   Why isolation matters (blast radius):
#   If ALL infra is in ONE state file and it corrupts → everything is broken.
#   If VPC state corrupts → only VPC is affected, databases are fine.
#
# IMPORTANT: After adding this file, you must run:
#   terraform init -migrate-state
# to move existing local state → S3. Terraform will ask for confirmation.
# ============================================================================

terraform {
  backend "s3" {
    bucket         = "learn-tf-state-127408798739"
    key            = "level-1/us-east-1/vpc/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true

    # NOTE: Backend config does NOT support variables or expressions.
    # These values must be hardcoded (or passed via -backend-config flags).
    # This is a Terraform limitation — the backend initializes BEFORE
    # variables are loaded.
    #
    # In Level 4, Terragrunt solves this with its `generate` block —
    # it dynamically generates this file per environment/region.
  }
}
