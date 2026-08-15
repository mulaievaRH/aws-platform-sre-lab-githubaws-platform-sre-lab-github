# VPC module
#
# This builds exactly what you drew by hand and clicked through in the
# console on Day 2/3: one VPC, split into 2 AZs, each AZ with one public
# and one private /26 subnet, one IGW (VPC-level, not per-AZ - see your
# earlier question about that), and one NAT Gateway per AZ (which, unlike
# the IGW, genuinely is per-AZ for redundancy).

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.environment}-vpc"
  }
}

# --- Internet Gateway: ONE per VPC, attached at the VPC level ---
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.environment}-igw"
  }
}

# --- Subnets ---
# cidrsubnet() carves up the VPC CIDR the same way you did by hand:
# a /24 VPC -> four /26 subnets (2 AZs x public/private)
resource "aws_subnet" "public" {
  count                   = length(var.azs)
  vpc_id                  = aws_vpc.this.id
  availability_zone       = var.azs[count.index]
  cidr_block              = cidrsubnet(var.vpc_cidr, 2, count.index)         # .0/26, .64/26
  map_public_ip_on_launch = true

  tags = {
    Name                                        = "${var.environment}-public-${var.azs[count.index]}"
    # EKS needs this tag to know which subnets to use for internet-facing load balancers
    "kubernetes.io/role/elb"                    = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

resource "aws_subnet" "private" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.this.id
  availability_zone = var.azs[count.index]
  cidr_block        = cidrsubnet(var.vpc_cidr, 2, count.index + 2)          # .128/26, .192/26

  tags = {
    Name                                        = "${var.environment}-private-${var.azs[count.index]}"
    "kubernetes.io/role/internal-elb"           = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

# --- NAT Gateways: one per AZ, so private subnets keep outbound internet
# access even if one AZ's NAT Gateway has an issue ---
resource "aws_eip" "nat" {
  count  = length(var.azs)
  domain = "vpc"

  tags = { Name = "${var.environment}-nat-eip-${var.azs[count.index]}" }
}

resource "aws_nat_gateway" "this" {
  count         = length(var.azs)
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = { Name = "${var.environment}-nat-${var.azs[count.index]}" }

  depends_on = [aws_internet_gateway.this]
}

# --- Route tables ---
# Public: one shared route table, 0.0.0.0/0 -> IGW
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = { Name = "${var.environment}-public-rt" }
}

resource "aws_route_table_association" "public" {
  count          = length(var.azs)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Private: one route table PER AZ (since each points to a different NAT GW)
resource "aws_route_table" "private" {
  count  = length(var.azs)
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this[count.index].id
  }

  tags = { Name = "${var.environment}-private-rt-${var.azs[count.index]}" }
}

resource "aws_route_table_association" "private" {
  count          = length(var.azs)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}
