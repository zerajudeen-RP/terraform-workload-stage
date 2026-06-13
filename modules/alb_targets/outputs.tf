output "registered_targets" {
  description = "Map of registration key → target group attachment ID"
  value       = { for k, v in aws_lb_target_group_attachment.workload : k => v.id }
}
