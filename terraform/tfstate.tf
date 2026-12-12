backend "s3" {
bucket         = "aitor-ironhack-tfstate-bucket"   # same name as in bootstrap
key            = "project1/terraform.tfstate"
region         = "eu-central-1"
dynamodb_table = "ironhack-tf-lock"
encrypt        = true
}