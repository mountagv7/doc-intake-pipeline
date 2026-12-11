output "uploads_bucket_name" {
    value = aws_s3_bucket.uploads.bucket // This output returns the name of the S3 bucket created for uploads
}

output "documents_table_name" {
    value = aws_dynamodb_table.documents.name // This output returns the name of the DynamoDB table created for documents
}