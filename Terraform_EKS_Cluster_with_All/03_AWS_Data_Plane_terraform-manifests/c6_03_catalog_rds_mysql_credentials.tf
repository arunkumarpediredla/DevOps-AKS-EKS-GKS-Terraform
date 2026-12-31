resource "random_password" "retailstore_db" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "retailstore_secret" {
  name                    = "retailstore-db-secret-1"
  recovery_window_in_days = 7

  tags = {
    Environment = var.environment_name
    Component   = "RetailStore databases"
  }
}

resource "aws_secretsmanager_secret_version" "retailstore_secret_value" {
  secret_id = aws_secretsmanager_secret.retailstore_secret.id
  secret_string = jsonencode({
    username = "retail_admin"
    password = random_password.retailstore_db.result
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}

data "aws_secretsmanager_secret_version" "retailstore_secret_value" {
  secret_id  = aws_secretsmanager_secret.retailstore_secret.id
  depends_on = [aws_secretsmanager_secret_version.retailstore_secret_value]
}

locals {
  retailstore_secret_json = jsondecode(data.aws_secretsmanager_secret_version.retailstore_secret_value.secret_string)
}