provider "aws" {
  region = var.region
}

terraform {
  backend "s3" {
    bucket  = "ai-agent-store-infra-fidelity-tfstate-dev-cc1"
    region  = "ca-central-1"
    key     = "github-actions/terraform.tfstate"
    encrypt = true
  }

  required_version = ">= 1.14.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}


