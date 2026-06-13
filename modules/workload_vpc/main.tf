###############################################################
# Module: workload_vpc
# Workload VPC — IPAM-backed, attaches to shared TGW from hub
#
# The VPC CIDR is allocated dynamically from the workload
# account's IPAM pool (10.220.128.0/19). No hardcoded CIDRs.
# All subnet CIDRs are carved from aws_vpc.this.cidr_block
# using cidrsubnet() — same pattern as the hub modules.
#
# Subnet layout for a /21 VPC (default):
#   Private (app) : /24 per AZ  indices 0,1,2
#   Data (DB)     : /25 per AZ  indices 6,7,8  (avoids /24 overlap)
#   TGW attach    : /27 per AZ  indices 56,57,58 (upper range)
#
# Route table summary:
#   Private RT  : 0.0.0.0/0 → TGW (internet via hub inspect NAT)
#                 hub_cidrs  → TGW (reach endpoints + ingress VPCs)
#   Data RT     : hub_cidrs  → TGW (SSM, Secrets Manager via endpoints VPC)
#                 no internet route — data tier is isolated
#   TGW RT      : local only
###############################################################

###############################################################
# VPC — IPAM-backed
###############################################################
resource "aws_vpc" "this" {
  ipv4_ipam_pool_id   = var.ipam_pool_id
  ipv4_netmask_length = var.ipam_netmask_length

  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-vpc"
  })
}

###############################################################
# Subnet CIDR calculations
# Always derived from aws_vpc.this.cidr_block so they track
# whatever CIDR IPAM assigned — never use var.ipam_pool_id
# or hardcoded strings for subnet math.
#
# For a /21 VPC with default newbits:
#   private_subnet_newbits = 3  → /21+3 = /24
#   data_subnet_newbits    = 4  → /21+4 = /25
#   tgw_subnet_newbits     = 6  → /21+6 = /27
#
# Index layout (prevents overlap between tiers):
#   Private /24 : netnum 0,1,2   (first 3 x /24 of the /21)
#   Data    /25 : netnum 6,7,8   (after private /24s — offset by 2x3=6)
#   TGW     /27 : netnum 56,57,58 (near end of the /21 /27 space)
###############################################################
locals {
  vpc_cidr = aws_vpc.this.cidr_block

  private_subnet_cidrs = [
    for i in range(length(var.azs)) :
    cidrsubnet(local.vpc_cidr, var.private_subnet_newbits, i)
  ]

  # Data subnets offset by (2 ^ (data_newbits - private_newbits)) * num_azs
  # For /24 → /25: each /24 = 2x /25, so offset = 2 * 3 = 6
  data_subnet_cidrs = [
    for i in range(length(var.azs)) :
    cidrsubnet(local.vpc_cidr, var.data_subnet_newbits, length(var.azs) * 2 + i)
  ]

  # TGW subnets at high end of address space to avoid future collisions
  # For a /21+6=/27: 128 possible /27s — use indices 56,57,58
  tgw_subnet_cidrs = [
    for i in range(length(var.azs)) :
    cidrsubnet(local.vpc_cidr, var.tgw_subnet_newbits, 56 + i)
  ]
}

###############################################################
# Subnets — Private (app tier)
###############################################################
resource "aws_subnet" "private" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = local.private_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-private-${substr(var.azs[count.index], -1, 1)}"
    Tier = "private"
  })
}

###############################################################
# Subnets — Data tier (RDS, ElastiCache, etc.)
###############################################################
resource "aws_subnet" "data" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = local.data_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-data-${substr(var.azs[count.index], -1, 1)}"
    Tier = "data"
  })
}

###############################################################
# Subnets — TGW Attachment
###############################################################
resource "aws_subnet" "tgw" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = local.tgw_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-tgw-${substr(var.azs[count.index], -1, 1)}"
    Tier = "tgw-attach"
  })
}

###############################################################
# Route Tables — Private subnets
###############################################################
resource "aws_route_table" "private" {
  count  = length(var.azs)
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-rt-private-${substr(var.azs[count.index], -1, 1)}"
  })
}

resource "aws_route_table_association" "private" {
  count          = length(var.azs)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

# 0.0.0.0/0 → TGW (internet egress via hub inspect VPC NAT)
resource "aws_route" "private_default" {
  count                  = length(var.azs)
  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

# Hub CIDRs → TGW
# Flattened: for each AZ route table, one route per hub CIDR
resource "aws_route" "private_to_hub" {
  count = length(var.azs) * length(var.hub_cidrs)

  route_table_id         = aws_route_table.private[count.index % length(var.azs)].id
  destination_cidr_block = var.hub_cidrs[floor(count.index / length(var.azs))]
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

###############################################################
# Route Tables — Data subnets (no internet)
###############################################################
resource "aws_route_table" "data" {
  count  = length(var.azs)
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-rt-data-${substr(var.azs[count.index], -1, 1)}"
  })
}

resource "aws_route_table_association" "data" {
  count          = length(var.azs)
  subnet_id      = aws_subnet.data[count.index].id
  route_table_id = aws_route_table.data[count.index].id
}

# Hub CIDRs → TGW (reach SSM/Secrets via endpoints VPC)
resource "aws_route" "data_to_hub" {
  count = length(var.azs) * length(var.hub_cidrs)

  route_table_id         = aws_route_table.data[count.index % length(var.azs)].id
  destination_cidr_block = var.hub_cidrs[floor(count.index / length(var.azs))]
  transit_gateway_id     = var.tgw_id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

###############################################################
# Route Tables — TGW subnets (local routing only)
###############################################################
resource "aws_route_table" "tgw" {
  count  = length(var.azs)
  vpc_id = aws_vpc.this.id

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-rt-tgw-${substr(var.azs[count.index], -1, 1)}"
  })
}

resource "aws_route_table_association" "tgw" {
  count          = length(var.azs)
  subnet_id      = aws_subnet.tgw[count.index].id
  route_table_id = aws_route_table.tgw[count.index].id
}

###############################################################
# TGW Attachment
#
# The workload account creates the attachment only.
# Route table association and propagation CANNOT be done from
# the workload account — the spoke route table lives in the
# hub account. Those operations are handled by the hub repo's
# tgw_spoke_attachments module after this attachment ID is known.
###############################################################
resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  transit_gateway_id                              = var.tgw_id
  vpc_id                                          = aws_vpc.this.id
  subnet_ids                                      = aws_subnet.tgw[*].id
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-tgw-attach"
  })
}

###############################################################
# VPC Flow Logs (optional — requires iam:CreateRole permission)
# Set enable_flow_logs = false if the SSO role lacks IAM perms.
###############################################################
resource "aws_cloudwatch_log_group" "flow" {
  count             = var.enable_flow_logs ? 1 : 0
  name              = "/aws/vpc/flowlogs/${var.name}-${var.environment}-workload"
  retention_in_days = var.flow_log_retention_days

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-flow-logs"
  })
}

resource "aws_iam_role" "flow_log" {
  count = var.enable_flow_logs ? 1 : 0
  name  = "${var.name}-${var.environment}-workload-flow-log-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "flow_log" {
  count = var.enable_flow_logs ? 1 : 0
  name  = "${var.name}-${var.environment}-workload-flow-log-policy"
  role  = aws_iam_role.flow_log[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_flow_log" "this" {
  count           = var.enable_flow_logs ? 1 : 0
  vpc_id          = aws_vpc.this.id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow_log[0].arn
  log_destination = aws_cloudwatch_log_group.flow[0].arn

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-flow-log"
  })
}

###############################################################
# Route53 Private Hosted Zone
###############################################################
resource "aws_route53_zone" "private" {
  name = var.private_zone_name

  vpc {
    vpc_id = aws_vpc.this.id
  }

  tags = merge(var.tags, {
    Name = var.private_zone_name
  })
}
