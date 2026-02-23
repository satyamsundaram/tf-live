# ============================================================================
# TERRAFORM.TFVARS — Actual values for this deployment
# ============================================================================
#
# KEY CONCEPT: Variable Precedence (highest to lowest)
#   1. -var flag on CLI         → terraform apply -var="aws_region=eu-west-1"
#   2. *.auto.tfvars files      → auto-loaded alphabetically
#   3. terraform.tfvars         → auto-loaded by convention (this file)
#   4. Environment variables    → TF_VAR_aws_region=eu-west-1
#   5. Default in variables.tf  → fallback if nothing else is set
#
# BEST PRACTICE: Never commit secrets to .tfvars. Use environment variables
# or a secrets manager for sensitive values.
#
# NOTE: In Level 4 (Terragrunt), we won't need this file anymore —
# Terragrunt's `inputs {}` block replaces it, keeping things DRY.
# ============================================================================

aws_region   = "us-east-1"
project_name = "learn-tf"

# VPC CIDR: 10.0.0.0/16 → 65,536 IPs
vpc_cidr = "10.0.0.0/16"

# Two AZs for high availability
availability_zones = ["us-east-1a", "us-east-1b"]

# Subnet CIDRs — each /24 gives 256 IPs (251 usable, AWS reserves 5)
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.101.0/24", "10.0.102.0/24"]

# Set to true if you need outbound internet from private subnets
# WARNING: NAT Gateway costs ~$32/mo — leave false to save money
enable_nat_gateway = false
