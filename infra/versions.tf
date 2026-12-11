terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }


  # Backend blocks can't use variables, so the bucket name is written here
  backend "s3" {
    bucket       = "doc-intake-tfstate-505984296434" // This is the bucket name for the S3 backend
    key          = "doc-intake/terraform.tfstate"    // This is the path within the bucket where the state file will be stored
    region       = "us-east-2"                       // This is the region where the S3 bucket is located
    use_lockfile = true                              // This enables lock files for state management
    encrypt      = true                              // This enables encryption for the state file
  }

}