# Pass -var-file=v1.pkrvars.hcl from this directory. Builds the initial
# packer-course-web:v1 image and bakes "Packer workshop release v1" into
# its page. Keep that exact image ID for the rollback.
release = "v1"
