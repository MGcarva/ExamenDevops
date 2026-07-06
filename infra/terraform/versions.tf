terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Estado local (default). En AWS Academy Learner Lab la cuenta se resetea
  # entre sesiones, por lo que no se configura un backend remoto (S3+DynamoDB):
  # agregaria complejidad sin beneficio real para un ambiente efimero.
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "inventario-eft"
      ManagedBy   = "terraform"
      Environment = "academy-lab"
    }
  }
}
