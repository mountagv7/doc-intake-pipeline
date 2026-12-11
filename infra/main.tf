provider "aws" {
  region = var.aws_region // This sets the AWS region for the provider using the value from the aws_region variable
  # Every resource gets these tags automatically, which helps with cost tracking
  default_tags {
    tags = {
      Project   = "doc-intake-pipeline" // This tag is applied to all resources created by this Terraform configuration
      ManagedBy = "Terraform"           // This tag indicates that the resource is managed by Terraform
    }
  }
}

data "aws_caller_identity" "current" {
  # This data source retrieves information about the AWS account and user making the request
}

# ---- Upload bucket -----
resource "aws_s3_bucket" "uploads" {
  bucket        = "${var.project_name}-uploads-${data.aws_caller_identity.current.account_id}" // This sets the name of the S3 bucket using the project name and AWS account ID
  force_destroy = true                                                                         // This allows the bucket to be destroyed even if it contains objects
}

resource "aws_s3_bucket_versioning" "uploads" {
  bucket = aws_s3_bucket.uploads.id // This enables versioning for the S3 bucket created above
  versioning_configuration {
    status = "Enabled" // This sets the versioning status to enabled
  }
}

resource "aws_s3_bucket_public_access_block" "uploads" {
  bucket                  = aws_s3_bucket.uploads.id // This sets the S3 bucket for which the public access block is being configured
  block_public_acls       = true                     // This blocks public ACLs for the bucket
  block_public_policy     = true                     // This blocks public policies for the bucket
  ignore_public_acls      = true                     // This ignores public ACLs for the bucket
  restrict_public_buckets = true                     // This restricts public buckets
}

# ---- Results table ----
resource "aws_dynamodb_table" "documents" {
  name         = "${var.project_name}-documents" // This sets the name of the DynamoDB table using the project name and AWS account ID
  billing_mode = "PAY_PER_REQUEST"               // This sets the billing mode to pay-per-request
  hash_key     = "document_id"                   // This sets the primary key for the table
  attribute {
    name = "document_id" // This defines the attribute for the primary key
    type = "S"           // This sets the attribute type to string
  }
}

