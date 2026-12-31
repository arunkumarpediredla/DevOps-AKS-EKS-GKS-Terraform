# ---------------------------------------------------------------
# DynamoDB Table: Items
# ---------------------------------------------------------------
# NOTE:
# The Cart microservice code is currently hardcoded to connect
# to the AWS region "us-west-2" (DynamoDB endpoint).
# The current Terraform table is in ap-south-1. The application note below
# documents its us-west-2 setting, which may need separate reconciliation.
# File: DynamoDBConfiguration.java
# GitHub Link: https://github.com/aws-containers/retail-store-sample-app/blob/v1.3.0/src/cart/src/main/java/com/amazon/sample/carts/config/DynamoDBConfiguration.java
# CodeLine: builder.region(Region.US_WEST_2);
# ---------------------------------------------------------------

# DynamoDB Table: Items - ap-south-1
resource "aws_dynamodb_table" "items_ap_south_1" {
  provider     = aws.ap_south_1
  name         = "Items"
  billing_mode = "PAY_PER_REQUEST" # On-demand pricing (no capacity planning)
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "customerId"
    type = "S"
  }

  # Global Secondary Index for customer-based lookups
  global_secondary_index {
    name            = "idx_global_customerId"
    projection_type = "ALL"

    key_schema {
      attribute_name = "customerId"
      key_type       = "HASH"
    }
  }

  tags = {
    Name        = "Items"
    Environment = var.environment_name
    Component   = "Cart"
  }
}