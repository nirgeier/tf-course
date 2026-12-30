# Guided Lab: Terratest - Automated Infrastructure Tests

## Before you start
  - Work through the lesson material - Go 1.21+ and Terraform installed.
  - One course module to test (the S3 or local_file module is enough).

## Scope
  - Go module setup with the terratest packages
  - InitAndApply + defer Destroy contract
  - Asserting on outputs and on the real world
  - A plan-only no-diff test for cheap CI gates
  - The full create-assert-destroy cycle

## Exercises
1. `go mod init` and `go get github.com/gruntwork-io/terratest/modules/terraform`.
2. Write `TestS3Bucket` (or TestLocalFile) pointing at a course module with one variable.
3. Assert on a terraform output with `terraform.Output` + `assert.Equal`.
4. Add a real-world assertion (bucket exists via the aws CLI/SDK, or the file exists on disk).
5. Add `TestPlanNoDiff`: init+plan twice, assert the second plan shows zero changes.
6. Run `go test ./test/ -v -timeout 30m` and watch apply -> assertions -> destroy.

## Suggested solution

```go
package test

import (
    "os"
    "testing"

    "github.com/gruntwork-io/terratest/modules/terraform"
    "github.com/stretchr/testify/assert"
)

func TestLocalFileModule(t *testing.T) {
    opts := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
        TerraformDir: "../modules/local",
        Vars: map[string]interface{}{"content": "terratest was here"},
    })

    defer terraform.Destroy(t, opts)   // contract: always clean up
    terraform.InitAndApply(t, opts)

    out := terraform.Output(t, opts, "filename")
    assert.NotEmpty(t, out)
    _, err := os.Stat(out)
    assert.NoError(t, err)             // real-world assertion
}

func TestPlanNoDiff(t *testing.T) {
    opts := &terraform.Options{TerraformDir: "../modules/local"}
    terraform.InitAndApply(t, opts)
    defer terraform.Destroy(t, opts)

    first, _ := terraform.InitAndPlanAndShowWithStruct(t, opts)
    _ = first
    second := terraform.InitAndPlan(t, opts)
    assert.NotContains(t, second, "to add", "second plan must be a no-op")
}
```

Run: `go test ./test/ -v -timeout 30m`.
Success = both tests pass, the log shows apply -> assertions -> destroy, and no
resources are left behind afterwards (`terraform state list` in the module dir
is empty, or the file is gone).

## Goal
Finish with a repeatable test suite that proves a module works against the real world - and cleans up after itself.
