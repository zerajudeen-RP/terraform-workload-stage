###############################################################
# Module: security_groups
# Workload-account security groups
###############################################################

# App tier — accepts HTTPS from the hub ingress VPC ALB
resource "aws_security_group" "app" {
  name        = "${var.name}-${var.environment}-workload-app-sg"
  description = "App tier — inbound from hub ALB, outbound to data tier and internet via TGW"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.ingress_vpc_cidr]
    description = "HTTPS from hub ingress VPC ALB"
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.ingress_vpc_cidr]
    description = "HTTP from hub ingress VPC ALB"
  }

  # Allow internal VPC traffic (app → data, app → app)
  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
    description = "All traffic within workload VPC"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound"
  }

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-app-sg"
  })
}

# Data tier — accepts only from app SG
resource "aws_security_group" "data" {
  name        = "${var.name}-${var.environment}-workload-data-sg"
  description = "Data tier — inbound only from app security group"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
    description     = "PostgreSQL from app tier"
  }

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
    description     = "MySQL from app tier"
  }

  ingress {
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
    description     = "Redis from app tier"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.name}-${var.environment}-workload-data-sg"
  })
}
