###############################################################
# Root Variables — Workload Stage Account
###############################################################

variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-2"
}

variable "name" {
  description = "Project / deployment name prefix"
  type        = string
  default     = "mct-au"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "stage"
}

variable "azs" {
  description = "Availability zones"
  type        = list(string)
  default     = ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"]
}

###############################################################
# Cross-account role
# The workload deploy role is assumed by Terraform when running
# in CI/CD. Replace with the actual role ARN in the workload account.
###############################################################
variable "workload_role_arn" {
  description = "IAM role ARN to assume in the workload account for resource deployment"
  type        = string
  default     = ""
}

###############################################################
# Network Hub remote state
# Used to read TGW ID, spoke RT ID, ALB target group ARNs, etc.
###############################################################
variable "hub_state_bucket" {
  description = "S3 bucket holding the network hub Terraform state"
  type        = string
  default     = "mct-au-terraform-state-test"
}

variable "hub_state_key" {
  description = "S3 key for the network hub Terraform state"
  type        = string
  default     = "stage/network-hub/terraform.tfstate"
}

variable "hub_state_region" {
  description = "Region where the hub state bucket lives"
  type        = string
  default     = "ap-southeast-2"
}

###############################################################
# Workload VPC — IPAM
# The VPC CIDR is allocated dynamically from the workload
# account's IPAM pool. No hardcoded vpc_cidr needed.
###############################################################
variable "ipam_pool_id" {
  description = "IPAM pool ID in the workload account (034866042265). Pool: 10.220.128.0/19"
  type        = string
  default     = "ipam-pool-0aeb9a71b1f9f29c9"
}

variable "ipam_netmask_length" {
  description = "Netmask length for the IPAM VPC allocation. Default /21 gives 2048 IPs."
  type        = number
  default     = 21
}

variable "private_subnet_newbits" {
  description = "cidrsubnet newbits for private (app) subnets. /21 + 3 = /24 per AZ."
  type        = number
  default     = 3
}

variable "data_subnet_newbits" {
  description = "cidrsubnet newbits for data (RDS/cache) subnets. /21 + 4 = /25 per AZ."
  type        = number
  default     = 4
}

variable "tgw_subnet_newbits" {
  description = "cidrsubnet newbits for TGW attachment subnets. /21 + 6 = /27 per AZ."
  type        = number
  default     = 6
}

###############################################################
# ALB target registration
# These control whether this workload's IPs/instances are
# registered in the hub ALB target groups.
###############################################################
variable "register_alb_targets" {
  description = "Set true to register workload IPs in the hub ALB target groups"
  type        = bool
  default     = false
}

variable "alb_target_group_arns" {
  description = "Map of service name → ALB target group ARN (read from hub outputs or passed manually)"
  type        = map(string)
  default     = {}
}

variable "alb_target_port" {
  description = "Port workload targets listen on"
  type        = number
  default     = 443
}

variable "alb_target_ips" {
  description = "Private IPs of workload instances/tasks to register in hub ALB target groups. Only used when register_alb_targets = true."
  type        = list(string)
  default     = []
}

###############################################################
# DNS / Route53
###############################################################
variable "private_zone_name" {
  description = "Route53 private hosted zone name for the workload VPC"
  type        = string
  default     = "stage.mct-au.internal"
}

###############################################################
# Tags / misc
###############################################################
variable "flow_log_retention_days" {
  description = "VPC Flow Log CloudWatch retention in days"
  type        = number
  default     = 30
}

variable "enable_flow_logs" {
  description = "Enable VPC flow logs. Requires iam:CreateRole on the Terraform role. Set false if using a restricted SSO role."
  type        = bool
  default     = false
}
