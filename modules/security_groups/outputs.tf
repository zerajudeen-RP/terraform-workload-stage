output "app_sg_id" {
  description = "App tier security group ID"
  value       = aws_security_group.app.id
}

output "data_sg_id" {
  description = "Data tier security group ID"
  value       = aws_security_group.data.id
}
