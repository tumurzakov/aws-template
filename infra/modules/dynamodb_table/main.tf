terraform {
  required_version = ">= 1.0"
}

resource "aws_dynamodb_table" "this" {
  name         = var.table_name
  billing_mode = var.billing_mode

  hash_key  = var.hash_key
  range_key = var.range_key

  attribute {
    name = var.hash_key
    type = var.hash_key_type
  }

  dynamic "attribute" {
    for_each = var.range_key != null ? [1] : []
    content {
      name = var.range_key
      type = var.range_key_type
    }
  }

  # Add attributes for GSI keys (deduplicate with main keys)
  dynamic "attribute" {
    for_each = {
      for gsi in var.global_secondary_indexes : gsi.hash_key => {
        name = gsi.hash_key
        type = gsi.hash_key_type
      }
      if gsi.hash_key != var.hash_key && (var.range_key == null || gsi.hash_key != var.range_key)
    }
    content {
      name = attribute.value.name
      type = attribute.value.type
    }
  }

  dynamic "attribute" {
    for_each = {
      for gsi in var.global_secondary_indexes : gsi.range_key => {
        name = gsi.range_key
        type = gsi.range_key_type
      }
      if gsi.range_key != null && gsi.range_key != var.hash_key && (var.range_key == null || gsi.range_key != var.range_key)
    }
    content {
      name = attribute.value.name
      type = attribute.value.type
    }
  }

  dynamic "global_secondary_index" {
    for_each = var.global_secondary_indexes
    content {
      name            = global_secondary_index.value.name
      hash_key        = global_secondary_index.value.hash_key
      range_key       = global_secondary_index.value.range_key
      projection_type = global_secondary_index.value.projection_type

      read_capacity  = var.billing_mode == "PROVISIONED" ? global_secondary_index.value.read_capacity : null
      write_capacity = var.billing_mode == "PROVISIONED" ? global_secondary_index.value.write_capacity : null
    }
  }

  read_capacity  = var.billing_mode == "PROVISIONED" ? var.read_capacity : null
  write_capacity = var.billing_mode == "PROVISIONED" ? var.write_capacity : null

  point_in_time_recovery {
    enabled = var.enable_point_in_time_recovery
  }

  tags = var.tags
}

