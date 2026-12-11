variable "aws_region" {
  type    = string      // This variable defines the AWS region to be used for the Terraform deployment
  default = "us-east-2" // This sets the default value for the AWS region
}

variable "project_name" {
  type    = string       // This variable defines the name of the project for which the Terraform deployment is being done
  default = "doc-intake" // This sets the default value for the project name
}