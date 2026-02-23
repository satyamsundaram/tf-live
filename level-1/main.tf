# ============================================================================
# MAIN.TF — The core infrastructure: VPC, Subnets, IGW, NAT, Route Tables
# ============================================================================
#
# KEY CONCEPT: Resources
# A "resource" is a single infrastructure component (a VPC, a subnet, etc.).
# Format: resource "<PROVIDER>_<TYPE>" "<LOCAL_NAME>" { ... }
#
# <LOCAL_NAME> is how YOU refer to it in this Terraform config.
# The actual cloud resource gets a separate ID (e.g., vpc-0abc123).
#
# KEY CONCEPT: Resource Lifecycle
# When you run `terraform apply`, Terraform:
#   1. CREATE — if the resource doesn't exist in state
#   2. UPDATE — if the resource exists but config changed
#   3. DELETE — if the resource was removed from config
#   4. NO-OP — if nothing changed (idempotent!)
# ============================================================================


# ============================================================================
# VPC
# ============================================================================
# A VPC is an isolated virtual network in AWS. Everything lives inside it.
# Think of it as your own private data center in the cloud.
#
#   10.0.0.0/16 = 65,536 IP addresses (10.0.0.0 — 10.0.255.255)
#
# enable_dns_hostnames: allows EC2 instances to get public DNS names
# enable_dns_support:   enables DNS resolution within the VPC
# ============================================================================

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}


# ============================================================================
# INTERNET GATEWAY (IGW)
# ============================================================================
# The IGW connects your VPC to the public internet.
# Without it, nothing in your VPC can reach the internet (or be reached).
# A VPC can have only ONE IGW.
# ============================================================================

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id # <-- this is a REFERENCE to the VPC above

  tags = {
    Name = "${var.project_name}-igw"
  }
}
# KEY CONCEPT: References
# `aws_vpc.main.id` references the VPC's ID. Terraform uses this to:
#   1. Know the IGW depends on the VPC (implicit dependency)
#   2. Build the dependency graph (VPC must be created first)
#   3. Pass the actual VPC ID value at apply time


# ============================================================================
# PUBLIC SUBNETS
# ============================================================================
# Public subnets have a route to the IGW → instances can have public IPs.
# We create one per AZ for high availability.
#
# KEY CONCEPT: count vs for_each
#   count = length(list)  → creates N copies, referenced by index [0], [1]...
#   for_each = map/set    → creates copies keyed by name (preferred, more stable)
#
# We use `count` here for simplicity. In Level 3, we'll switch to `for_each`.
# Why count is risky: if you remove item [0] from the list, ALL subsequent
# items shift indices, causing unnecessary destroy/recreate. for_each avoids this.
# ============================================================================

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true # Instances in this subnet auto-get public IPs

  tags = {
    Name = "${var.project_name}-public-${var.availability_zones[count.index]}"
    Tier = "public"
  }
}


# ============================================================================
# PRIVATE SUBNETS
# ============================================================================
# Private subnets have NO direct internet access. Resources here (databases,
# internal services) are shielded from the internet. They can reach the
# internet via NAT Gateway (outbound only).
# ============================================================================

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${var.project_name}-private-${var.availability_zones[count.index]}"
    Tier = "private"
  }
}


# ============================================================================
# PUBLIC ROUTE TABLE
# ============================================================================
# A route table is a set of rules (routes) that determine where network
# traffic goes. Public subnets route 0.0.0.0/0 (all traffic) → IGW.
#
# KEY CONCEPT: Separate Resources vs Inline Blocks
# AWS routes can be defined:
#   1. Inline in aws_route_table (using `route { }` block)
#   2. As separate aws_route resources (preferred — avoids conflicts)
# We use separate aws_route resources — this is the best practice because
# inline routes and separate routes CONFLICT with each other.
# ============================================================================

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0" # All traffic
  gateway_id             = aws_internet_gateway.main.id
}

# Associate each public subnet with the public route table
resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}


# ============================================================================
# NAT GATEWAY (Optional — costs ~$32/mo)
# ============================================================================
# NAT Gateway lets private subnet resources make OUTBOUND internet requests
# (e.g., downloading packages, calling APIs) without being reachable from
# the internet. It's a one-way door.
#
# KEY CONCEPT: Conditional Resources
# `count = var.enable_nat_gateway ? 1 : 0` is the Terraform pattern for
# "create this resource only if the condition is true."
# When count = 0, the resource doesn't exist. When count = 1, it does.
#
# Elastic IP (EIP) is required — NAT Gateway needs a static public IP.
# ============================================================================

resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip"
  }

  # KEY CONCEPT: depends_on (Explicit Dependency)
  # Usually Terraform infers dependencies from references. But here,
  # AWS requires the IGW to exist before allocating an EIP for NAT.
  # depends_on forces this ordering when there's no direct reference.
  depends_on = [aws_internet_gateway.main]
}

resource "aws_nat_gateway" "main" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id # NAT GW lives in a PUBLIC subnet

  tags = {
    Name = "${var.project_name}-nat-gw"
  }

  depends_on = [aws_internet_gateway.main]
}


# ============================================================================
# PRIVATE ROUTE TABLE
# ============================================================================
# Private subnets route traffic through NAT Gateway (if enabled) for outbound
# internet access. If NAT is disabled, private subnets are fully isolated.
# ============================================================================

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-private-rt"
  }
}

# Only add NAT route if NAT Gateway is enabled
resource "aws_route" "private_nat" {
  count = var.enable_nat_gateway ? 1 : 0

  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[0].id
}

resource "aws_route_table_association" "private" {
  count = length(var.private_subnet_cidrs)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
