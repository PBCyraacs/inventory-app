# Which Terraform and which plugins ("providers") this folder needs. `terraform init` downloads them.
terraform {
  required_version = ">= 1.10"
  required_providers {
    aws    = { source = "hashicorp/aws", version = "~> 6.75" }
    random = { source = "hashicorp/random", version = "~> 3.9" }
  }
}

provider "aws" {
  region = "ap-southeast-2"
  # Added to everything this folder creates, so it can always be found and torn down.
  default_tags {
    tags = { Project = "inventory-app", ManagedBy = "terraform" }
  }
}
