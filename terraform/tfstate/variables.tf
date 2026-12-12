variable "bucket_name" {
  description = "Bucket where we are going to store the .tfstate file of the AWS architecture"
  type        = string
  default     = "aitor-ironhack-tfstate-bucket" 
}