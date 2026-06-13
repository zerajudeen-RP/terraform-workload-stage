###############################################################
# Module: workload_vpc — Variables
###############################################################

variable "name" {
  type = string
}

variable "environment" {
  type = string
}

variable "azs" {
  type = list(string)
}

###############################################################
# IPAM — VPC CIDR assigned dynamically from the workload pool
###############################################################
variable "ipam_pool_id" {
  description = "IPAM pool ID in the workload account to allocate the VPC CIDR from"
  type        = string
}

variable "ipam_netmask_length" {
  description = "Netmask length for the VPC allocation. Pool is 10.220.128.0/19 — a /21 gives 2048 IPs per VPC."
  type        = number
  default     = 21
}

###############################################################
# Subnet sizing — newbits relative to the IPAM-assigned VPC CIDR
#
# Default layout for a /21 VPC (2048 IPs):
#   Private (app) : /21 + 3 = /24  — 256 IPs per AZ, 3 AZs
#   Data          : /21 + 4 = /25  — 128 IPs per AZ, 3 AZs
#   TGW attach    : /21 + 6 = /27  —  32 IPs per AZ, 3 AZs
###############################################################
variable "private_subnet_newbits" {
  description = "cidrsubnet newbits for private (app) subnets. /21 + 3 = /24."
  type        = number
  default     = 3
}

variable "data_subnet_newbits" {
  description = "cidrsubnet newbits for data (RDS/cache) subnets. /21 + 4 = /25."
  type        = number
  default     = 4
}

variable "tgw_subnet_newbits" {
  description = "cidrsubnet newbits for TGW attachment subnets. /21 + 6 = /27."
  type        = number
  default     = 6
}

variable "tgw_id" {
  description = "Transit Gateway ID (from hub account, shared via RAM)"
  type        = string
}

variable "hub_cidrs" {
  description = "List of hub VPC CIDRs (endpoints, ingress, inspect) — used for route table entries back to hub"
  type        = list(string)
  default     = []
}

variable "private_zone_name" {
  description = "Route53 private hosted zone name"
  type        = string
}

variable "flow_log_retention_days" {
  description = "VPC Flow Log CloudWatch retention in days"
  type        = number
  default     = 30
}

variable "enable_flow_logs" {
  description = "Set false if the Terraform role lacks iam:CreateRole. Flow logs can be enabled later once IAM permissions are granted."
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
