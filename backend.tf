###############################################################
# Backend — S3 state for workload account
# Stored in the same bucket as the hub but under a different key.
# Update bucket name before applying.
###############################################################

terraform {
  backend "s3" {
    bucket = "mct-au-terraform-state-workload"        # update with your bucket name
    key    = "stage/workload/terraform.tfstate"
    region = "ap-southeast-2"
    #encrypt        = true
    #dynamodb_table = "mct-au-terraform-locks"
  }
}
