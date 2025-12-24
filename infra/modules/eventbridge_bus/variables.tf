variable "bus_name" {
  description = "Name of the EventBridge bus"
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

