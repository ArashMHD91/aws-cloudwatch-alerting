variable "aws_region" {
  default = "eu-central-1"
}

variable "project_name" {
  default = "cloudwatch-alerting"
}

variable "alert_email" {
  description = "Email address to receive CloudWatch alerts"
  type        = string
}