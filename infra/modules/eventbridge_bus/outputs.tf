output "bus_arn" {
  description = "ARN of the EventBridge bus"
  value       = aws_cloudwatch_event_bus.this.arn
}

output "bus_name" {
  description = "Name of the EventBridge bus"
  value       = aws_cloudwatch_event_bus.this.name
}

