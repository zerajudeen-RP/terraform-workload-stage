###############################################################
# MCT Australia Stage — Workload Account
# Region: ap-southeast-2 (Sydney)
#
# Before applying:
#   1. Replace WORKLOAD_ACCOUNT_ID placeholders
#   2. Accept the RAM share in the workload account:
#      aws ram accept-resource-share-invitation \
#        --resource-share-invitation-arn <arn> \
#        --region ap-southeast-2
#   3. Ensure AWS credentials point to the WORKLOAD account
###############################################################

region      = "ap-southeast-2"
name        = "mct-au"
environment = "stage"

azs = [
  "ap-southeast-2a",
  "ap-southeast-2b",
  "ap-southeast-2c"
]

# IAM role in workload account — leave empty when running with
# workload account credentials directly
workload_role_arn = ""  # "arn:aws:iam::WORKLOAD_ACCOUNT_ID:role/TerraformDeployRole"

###############################################################
# Network Hub remote state
###############################################################
hub_state_bucket = "mct-au-terraform-state-test"
hub_state_key    = "stage/network-hub/terraform.tfstate"
hub_state_region = "ap-southeast-2"

###############################################################
# Workload VPC — IPAM
# CIDR is allocated dynamically from the workload account IPAM pool.
# Pool: 10.220.128.0/19 in account 034866042265
# A /21 allocation gives 2048 IPs per VPC.
#
# After apply, run: terraform output vpc_cidr
# Then update hub terraform.tfvars spoke_cidrs with the allocated CIDR.
###############################################################
ipam_pool_id        = "ipam-pool-0aeb9a71b1f9f29c9"
ipam_netmask_length = 21  # /21 — 2048 IPs

private_subnet_newbits = 3   # /21 + 3 = /24 per AZ (256 IPs)
data_subnet_newbits    = 4   # /21 + 4 = /25 per AZ (128 IPs)
tgw_subnet_newbits     = 6   # /21 + 6 = /27 per AZ  (32 IPs)

###############################################################
# DNS
###############################################################
private_zone_name       = "stage.mct-au.internal"
flow_log_retention_days = 30
enable_flow_logs        = false  # set true once iam:CreateRole is granted to the Terraform role

###############################################################
# ALB target registration
# Set register_alb_targets = true and fill alb_target_group_arns
# after compute resources (ECS/EKS/EC2) are deployed.
# Get the ARNs from: terraform output -state=../network-hub/terraform.tfstate alb_rule_target_group_arns
###############################################################
register_alb_targets  = false
alb_target_group_arns = {}
alb_target_port       = 443
alb_target_ips        = []  # add private IPs once compute is deployed
