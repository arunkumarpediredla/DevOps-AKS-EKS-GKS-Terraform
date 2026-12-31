terraform {
  # Minimum Terraform CLI version required
  required_version = ">= 1.12.0"

  # Required providers and version constraints
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6.0"
    }
  }

  # Remote backend configuration using S3 
  backend "s3" {
    bucket       = "tfstate-642586420242-ap-south-1-jpjtof"
    key          = "retail-persistent-endpoints/dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  # AWS region to use for all resources (from variables)
  region = var.aws_region
}


# Secondary provider specifically for Cart's DynamoDB table
provider "aws" {
  alias  = "west2"
  region = "us-west-2"
}

# Keep this alias available for the DynamoDB table already tracked in state.
provider "aws" {
  alias  = "ap_south_1"
  region = "ap-south-1"
}