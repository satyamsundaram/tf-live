# ============================================================================
# OUTPUTS.TF — Values exported after `terraform apply`
# ============================================================================
#
# KEY CONCEPT: Outputs
# Outputs serve two purposes:
#   1. Display useful info after apply (VPC ID, subnet IDs, etc.)
#   2. Share data between Terraform configurations (cross-stack references)
#      → In Level 2, other stacks can read these via `terraform_remote_state`
#
# BEST PRACTICE: Output everything downstream consumers might need.
# Think of outputs as the "public API" of this configuration.
# ============================================================================

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = aws_subnet.public[*].id
  # [*] is the "splat expression" — expands a list of resources into a list of attributes
  # aws_subnet.public[*].id → ["subnet-abc", "subnet-def"]
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "public_subnet_cidrs" {
  description = "List of public subnet CIDR blocks"
  value       = aws_subnet.public[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "List of private subnet CIDR blocks"
  value       = aws_subnet.private[*].cidr_block
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway (null if disabled)"
  value       = var.enable_nat_gateway ? aws_nat_gateway.main[0].id : null
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID of the private route table"
  value       = aws_route_table.private.id
}
