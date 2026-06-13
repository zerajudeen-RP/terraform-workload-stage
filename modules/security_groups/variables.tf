variable "name" { type = string }
variable "environment" { type = string }
variable "vpc_id" { type = string }
variable "vpc_cidr" { type = string }
variable "ingress_vpc_cidr" {
  description = "CIDR of the hub ingress VPC — allows inbound from ALB"
  type        = string
}
variable "tags" {
  type    = map(string)
  default = {}
}
