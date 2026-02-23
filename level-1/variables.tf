# ============================================================================
# VARIABLES.TF — Input variables (the "parameters" of this configuration)
# ============================================================================
#
# KEY CONCEPT: Variables
# Variables make your Terraform code reusable. Instead of hardcoding values,
# you parameterize them. Values are supplied via:
#   1. terraform.tfvars file (most common)
#   2. -var flag on CLI
#   3. Environment variables (TF_VAR_<name>)
#   4. Default values (fallback)
#
# BEST PRACTICE: Always add `description` — it's the documentation.
# BEST PRACTICE: Always add `type` — catches errors early.
# BEST PRACTICE: Use `validation` blocks for constraints.
# ============================================================================

variable "aws_region" {
  description = "AWS region to deploy resources in"
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]{1}$", var.aws_region))
    error_message = "Must be a valid AWS region format (e.g., us-east-1, ap-south-1)."
  }
}

variable "project_name" {
  description = "Project name used for naming and tagging resources"
  type        = string
  default     = "learn-tf"

  validation {
    condition     = length(var.project_name) > 0 && length(var.project_name) <= 20
    error_message = "Project name must be between 1 and 20 characters."
  }
}

# ============================================================================
# VPC & Networking Variables
# ============================================================================

variable "vpc_cidr" {
  description = "CIDR block for the VPC (e.g., 10.0.0.0/16 gives 65,536 IPs)"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "Must be a valid CIDR block (e.g., 10.0.0.0/16)."
  }
}

variable "availability_zones" {
  description = "List of AZs to deploy subnets into (use 2 for HA, 3 for production)"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

# ============================================================================
# KEY CONCEPT: Complex Types
# These use list(string). Terraform supports rich types:
#   - string, number, bool          (primitives)
#   - list(type), set(type)         (collections)
#   - map(type)                     (key-value)
#   - object({key = type, ...})     (structured)
#   - tuple([type, ...])            (ordered, mixed)
#
# In Level 3 (modules), we'll use map(object({})) for more advanced patterns.
# ============================================================================

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (one per AZ)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (one per AZ)"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24"]
}

variable "enable_nat_gateway" {
  description = "Whether to create a NAT Gateway (costs ~$32/mo — disable to save money)"
  type        = bool
  default     = false # Disabled by default to avoid surprise costs during learning
}
