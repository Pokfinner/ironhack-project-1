# 1. The S3 bucket that will hold terraform.tfstate
resource "aws_s3_bucket" "tfstate-bucket" {
  bucket = var.bucket_name           # bucket name, must be globally unique across all of AWS

  lifecycle {
    prevent_destroy = true           # Terraform refuses to delete this bucket, even on "terraform destroy"
  }
}

# 2. Keep every old version of the state file
resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id  # attach to the bucket above (reference by its ID)
  versioning_configuration {
    status = "Enabled"               # each state change is saved as a new version, so you can roll back a bad one
  }
}

# 3. Encrypt the state file at rest
resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id  # attach to the same bucket
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"       # S3 encrypts every object with AWS-managed keys (free, no setup)
    }
  }
}

# 4. Make sure the bucket can never be public
resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true     # reject any request that tries to set a public ACL
  block_public_policy     = true     # reject any bucket policy that would make it public
  ignore_public_acls      = true     # ignore public ACLs that already exist
  restrict_public_buckets = true     # restrict access to the owner account and AWS services
}

# 5. The DynamoDB table that stores the state lock
resource "aws_dynamodb_table" "tflock" {
  name         = "ironhack-tf-lock"  # must match dynamodb_table in the tfstate block
  billing_mode = "PAY_PER_REQUEST"   # pay per read/write, so it costs almost nothing for a lock table
  hash_key     = "LockID"            # the primary key; Terraform requires exactly this name

  attribute {
    name = "LockID"                  # define the key column...
    type = "S"                       # ...as a String ("S")
  }
}