###############################################################
# Module: alb_targets
# Registers workload IPs into the hub ALB target groups.
#
# This module is a no-op when register_targets = false.
# Flip it to true once your compute (ECS tasks, EC2, pods) is
# deployed and you have actual private IPs to register.
#
# For ECS: targets are registered automatically by ECS service
#   — you don't need this module. Pass the TG ARN to the ECS
#   service's load_balancer block instead.
# For EKS: use AWS Load Balancer Controller — it registers pod
#   IPs automatically. No manual registration needed.
# For EC2: use this module with the instance private IPs.
###############################################################

locals {
  # Build a flat list of {tg_arn, ip} pairs for registration
  registrations = var.register_targets ? flatten([
    for tg_name, tg_arn in var.target_group_arns : [
      for ip in var.target_ips : {
        key    = "${tg_name}-${ip}"
        tg_arn = tg_arn
        ip     = ip
      }
    ]
  ]) : []
}

resource "aws_lb_target_group_attachment" "workload" {
  for_each = { for r in local.registrations : r.key => r }

  target_group_arn = each.value.tg_arn
  target_id        = each.value.ip
  port             = var.target_port
}
