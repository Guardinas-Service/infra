# Remote state backend config for the PROD environment.
# Used with: terraform init -backend-config=envs/prod/backend.hcl
#
# Fill in your own state bucket + lock table. These must already exist (create
# them once, manually or via a bootstrap config). Keeping a distinct `key` per
# environment is what isolates prod state from dev state.

bucket         = "REPLACE_ME-guardians-tfstate" # TODO: your S3 state bucket.
key            = "guardians/prod/terraform.tfstate"
region         = "ap-northeast-2"
dynamodb_table = "REPLACE_ME-guardians-tf-locks" # TODO: your DynamoDB lock table.
encrypt        = true
