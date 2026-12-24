resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

# S3 Bucket for Trivy Reports
resource "aws_s3_bucket" "trivy_reports" {
  bucket = "trivy-reports-${random_string.bucket_suffix.result}"

  # object_lock disabled
  # object_lock_enabled = true  

  tags = {
    Name    = "trivy-reports"
    Purpose = "Trivy Report Store"
  }
}

# Enable versioning - required for lifecycle management
resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.trivy_reports.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "lifecycle" {
  bucket = aws_s3_bucket.trivy_reports.id

  rule {
    id     = "expire-old-reports"
    status = "Enabled"

    filter {}

    expiration {
      days = 90
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

