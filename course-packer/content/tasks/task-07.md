## Before you start
Use the v1 local build as an example artifact.
## Scope
Design a promotion gate; no registry account required.
## Exercises
1. List checks to run on pull requests and on trusted build runners.
2. Specify the metadata that must accompany an approved image.
3. Describe how to reject a release that fails smoke tests.
## Goal
Promote an approved artifact without rebuilding it.

## Solution

After creating the deployment file in Lab 07, rehearse the pull-request
validation steps locally:

```bash
cd "$PACKER_WORKSPACE/capstone/image"
packer init .
packer fmt -check .
packer validate -var-file=v1.pkrvars.hcl .
terraform -chdir=../deploy fmt -check
terraform -chdir=../deploy init -backend=false -input=false
terraform -chdir=../deploy validate
```

On a trusted runner, build once and run the HTTP smoke check from Lab 06.
Reject the release if formatting, validation, HTTP checks, or scanning
fails. Record the base identity, source revision, test result, and
approved artifact identifier. Promote that same identifier, not a new
build. Nothing is published in this exercise.
