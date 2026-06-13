variable "register_targets" {
  description = "Gate — set true to actually register targets. False = no-op."
  type        = bool
  default     = false
}

variable "target_group_arns" {
  description = "Map of service name → ALB target group ARN from the hub"
  type        = map(string)
  default     = {}
}

variable "target_ips" {
  description = "List of workload private IPs to register in ALL target groups"
  type        = list(string)
  default     = []
}

variable "target_port" {
  description = "Port the workload targets listen on"
  type        = number
  default     = 443
}

variable "tags" {
  type    = map(string)
  default = {}
}
