###############################################################
# Root Outputs — Workload Stage
###############################################################

output "vpc_id" {
  description = "Workload VPC ID"
  value       = module.workload_vpc.vpc_id
}

output "vpc_cidr" {
  description = "Actual CIDR block assigned to the workload VPC by IPAM — add this to hub spoke_cidrs after apply"
  value       = module.workload_vpc.vpc_cidr
}

output "private_subnet_ids" {
  description = "Private (app) subnet IDs — one per AZ"
  value       = module.workload_vpc.private_subnet_ids
}

output "data_subnet_ids" {
  description = "Data (RDS/cache) subnet IDs — one per AZ"
  value       = module.workload_vpc.data_subnet_ids
}

output "tgw_subnet_ids" {
  description = "TGW attachment subnet IDs"
  value       = module.workload_vpc.tgw_subnet_ids
}

output "tgw_attachment_id" {
  description = "TGW VPC attachment ID"
  value       = module.workload_vpc.tgw_attachment_id
}

output "app_security_group_id" {
  description = "Security group ID for app/workload instances"
  value       = module.security_groups.app_sg_id
}

output "data_security_group_id" {
  description = "Security group ID for data tier (RDS, ElastiCache)"
  value       = module.security_groups.data_sg_id
}

output "private_zone_id" {
  description = "Route53 private hosted zone ID"
  value       = module.workload_vpc.private_zone_id
}

output "private_zone_name" {
  description = "Route53 private hosted zone name"
  value       = var.private_zone_name
}
