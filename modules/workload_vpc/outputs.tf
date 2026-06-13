###############################################################
# Module: workload_vpc — Outputs
###############################################################

output "vpc_id" {
  value = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "Actual CIDR block assigned to this VPC by IPAM"
  value       = aws_vpc.this.cidr_block
}

output "private_subnet_ids" {
  description = "Private (app) subnet IDs — one per AZ"
  value       = aws_subnet.private[*].id
}

output "data_subnet_ids" {
  description = "Data tier subnet IDs — one per AZ"
  value       = aws_subnet.data[*].id
}

output "tgw_subnet_ids" {
  description = "TGW attachment subnet IDs"
  value       = aws_subnet.tgw[*].id
}

output "tgw_attachment_id" {
  description = "TGW VPC attachment ID"
  value       = aws_ec2_transit_gateway_vpc_attachment.this.id
}

output "private_route_table_ids" {
  value = aws_route_table.private[*].id
}

output "data_route_table_ids" {
  value = aws_route_table.data[*].id
}

output "private_zone_id" {
  description = "Route53 private hosted zone ID"
  value       = aws_route53_zone.private.zone_id
}

output "flow_log_group_name" {
  value = var.enable_flow_logs ? aws_cloudwatch_log_group.flow[0].name : null
}
