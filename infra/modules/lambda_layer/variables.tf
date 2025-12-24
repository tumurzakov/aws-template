variable "layer_name" {
  description = "Name of the Lambda layer"
  type        = string
}

variable "source_paths" {
  description = "List of source directories to include in the layer"
  type        = list(string)
}

variable "compatible_runtimes" {
  description = "List of compatible Python runtimes"
  type        = list(string)
  default     = ["python3.11"]
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

