# Remote state backend config for the DEV environment.
# Used with: terraform init -backend-config=envs/dev/backend.hcl
#
# Separate `key` from prod => separate state file, same bucket is fine.

bucket         = "REPLACE_ME-guardians-tfstate" # TODO: your S3 state bucket.
key            = "guardians/dev/terraform.tfstate"
region         = "ap-northeast-2"
dynamodb_table = "REPLACE_ME-guardians-tf-locks" # TODO: your DynamoDB lock table.
encrypt        = true
