output "ec2_public_ip" {
  value = aws_instance.app.public_ip
}

output "sns_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.flask_logs.name
}