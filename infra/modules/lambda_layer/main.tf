terraform {
  required_version = ">= 1.0"
  required_providers {
    external = {
      source  = "hashicorp/external"
      version = "~> 2.0"
    }
  }
}

# Prepare layer using external data source (runs during plan)
data "external" "prepare_layer" {
  program = [
    "bash",
    "${path.module}/prepare_layer.sh",
    "${path.module}/.terraform/${var.layer_name}",
    "${join("\" \"", var.source_paths)}"
  ]
}

data "archive_file" "layer_zip" {
  type        = "zip"
  source_dir  = "${path.module}/.terraform/${var.layer_name}"
  output_path = "${path.module}/.terraform/${var.layer_name}.zip"
  
  depends_on = [data.external.prepare_layer]
}

resource "aws_lambda_layer_version" "this" {
  filename            = data.archive_file.layer_zip.output_path
  layer_name          = var.layer_name
  compatible_runtimes = var.compatible_runtimes
  source_code_hash    = data.archive_file.layer_zip.output_base64sha256
}

# Note: aws_lambda_layer_version doesn't support tags directly
# Tags can be applied via AWS CLI or console after creation if needed
