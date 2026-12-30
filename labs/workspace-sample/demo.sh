#!/bin/bash

# Apply in dev and prod with separate state; both runs can overwrite the checked-in text samples.

terraform init
terraform workspace new dev
terraform workspace new prod

terraform workspace select dev
terraform apply \
     -var-file="./dev/vars.tf"

terraform workspace select prod
terraform apply \
     -var-file="./prod/vars.tf" 
