###############################################################
# Root main.tf — MCT Australia Stage Workload Account
# Region: ap-southeast-2 (Sydney)
#
# This repo deploys into the WORKLOAD AWS account.
# It attaches to the shared TGW from the network hub account.
#
# Deployment order:
#   1. Network hub repo applied first (TGW + RAM share exist)
#   2. Accept RAM share invitation in workload account (if not auto-accepted)
#   3. Apply this repo
###############################################################

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

###############################################################
# Provider — Workload account
# When running locally: ensure AWS_PROFILE or env vars point
# to the workload account credentials.
# When running in CI/CD: use assume_role with workload_role_arn.
###############################################################
provider "aws" {
  region = var.region

  dynamic "assume_role" {
    for_each = var.workload_role_arn != "" ? [1] : []
    content {
      role_arn = var.workload_role_arn
    }
  }
}

###############################################################
# Remote state — read outputs from the network hub
#
# Gives us: tgw_id, tgw_spoke_route_table_id, alb ARNs, etc.
# The hub state bucket must be readable by the workload account
# (add a bucket policy or cross-account role if needed).
###############################################################
data "terraform_remote_state" "hub" {
  backend = "s3"
  config = {
    bucket = var.hub_state_bucket
    key    = var.hub_state_key
    region = var.hub_state_region
  }
}

###############################################################
# Workload VPC
###############################################################
module "workload_vpc" {
  source = "./modules/workload_vpc"

  name        = var.name
  environment = var.environment
  azs         = var.azs

  # IPAM allocates the VPC CIDR from the workload account pool
  ipam_pool_id        = var.ipam_pool_id
  ipam_netmask_length = var.ipam_netmask_length

  private_subnet_newbits = var.private_subnet_newbits
  data_subnet_newbits    = var.data_subnet_newbits
  tgw_subnet_newbits     = var.tgw_subnet_newbits

  # TGW from hub — workload account only creates the attachment.
  # RT association + propagation are handled by the hub account
  # via the tgw_spoke_attachments step after this attachment is accepted.
  tgw_id = data.terraform_remote_state.hub.outputs.tgw_id

  # Hub CIDRs the workload needs to reach (endpoints VPC, ingress VPC, inspect VPC)
  hub_cidrs = [
    data.terraform_remote_state.hub.outputs.endpoints_vpc_cidr,
    data.terraform_remote_state.hub.outputs.ingress_vpc_cidr,
    data.terraform_remote_state.hub.outputs.inspect_vpc_cidr,
  ]

  enable_flow_logs        = var.enable_flow_logs
  flow_log_retention_days = var.flow_log_retention_days
  private_zone_name       = var.private_zone_name

  tags = local.common_tags
}

###############################################################
# Security Groups
###############################################################
module "security_groups" {
  source = "./modules/security_groups"

  name        = var.name
  environment = var.environment
  vpc_id      = module.workload_vpc.vpc_id
  vpc_cidr    = module.workload_vpc.vpc_cidr  # actual IPAM-assigned CIDR

  # Allow inbound from the hub ingress VPC (ALB sits here)
  ingress_vpc_cidr = data.terraform_remote_state.hub.outputs.ingress_vpc_cidr

  tags = local.common_tags
}

###############################################################
# ALB Target Registration
# Registers workload private IPs into the hub ALB target groups.
# Only runs when register_alb_targets = true and target IPs
# are known (i.e. after workload compute is deployed).
#
# For ECS/EKS: skip this module — the container orchestrator
# registers targets automatically via the service definition.
# For EC2: set register_alb_targets = true and pass actual
# private IPs via alb_target_ips in terraform.tfvars.
###############################################################
module "alb_targets" {
  source = "./modules/alb_targets"

  register_targets  = var.register_alb_targets
  target_group_arns = var.alb_target_group_arns
  target_port       = var.alb_target_port
  target_ips        = var.alb_target_ips

  tags = local.common_tags
}
