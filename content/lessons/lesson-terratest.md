## Terratest docs - automated infrastructure tests in Go

- Docs: [https://terratest.gruntwork.io](https://terratest.gruntwork.io)

#### Notes

- **Terratest** is a Go library for testing infrastructure: it runs `terraform init/plan/apply`, then asserts on the *real* world - HTTP endpoints, DB rows, file contents, cloud APIs.
- The course's Testing lab (38) covered `terraform test` (HCL-native).
- Terratest is the heavier, more flexible alternative for complex stacks and CI pipelines.

## 01. Setup

```sh
mkdir terratest-demo && cd terratest-demo
go mod init github.com/example/terratest-demo
go get github.com/gruntwork-io/terratest/modules/terraform
```

- You need Go 1.21+ and Terraform on PATH - Terratest shells out to the real binary.

## 02. Your first test - apply and assert

```go
package test

import (
    "testing"
    "github.com/gruntwork-io/terratest/modules/terraform"
    "github.com/stretchr/testify/assert"
)

func TestS3Bucket(t *testing.T) {
    terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
        TerraformDir: "../modules/s3",   // where the .tf files live
        Vars: map[string]interface{}{
            "bucket_name": "terratest-demo-bucket",
        },
    })

    defer terraform.Destroy(t, terraformOptions)  // always clean up
    terraform.InitAndApply(t, terraformOptions)

    // ... assertions here (section 03)
}
```

- `defer Destroy` is the Terratest contract: tests create real infrastructure and **must** tear it down, even on failure.
- `WithDefaultRetryableErrors` retries flaky cloud calls automatically.

## 03. What to assert on

```go
// 1. terraform outputs
bucketName := terraform.Output(t, terraformOptions, "bucket_name")
assert.Equal(t, "terratest-demo-bucket", bucketName)

// 2. the real world - an HTTP endpoint
body, _ := http.Get(t, "https://" + endpoint)
assert.Contains(t, body, "healthy")

// 3. the cloud API (aws-sdk-go, google api clients, kubectl, psql, ...)
// 4. files on disk, database rows, DNS records - anything you can query
```

- The unit of truth is the *running system*, not the plan - that is what makes Terratest stronger than plan-diffing.

## 04. plan-only tests - cheap CI gates

```go
func TestPlanNoDiff(t *testing.T) {
    opts := &terraform.Options{TerraformDir: "../modules/network"}
    stdout, _ := terraform.InitAndPlanAndShowWithStruct(t, opts)
    // a second plan must show zero changes (no drift)
    assert.NotContains(t, stdout, "Plan: 1 to add")
}
```

- Running `plan` in CI catches broken code before anything is created - reserve `apply` tests for the nightly/full suite.

## 05. Testing modules - the folder pattern

```text
repo/
├── modules/
│   └── s3/           # the code under test
└── test/
    └── s3_test.go    # go test ./test/...
```

- Every module gets a `test/` package; `go test ./...` runs them all.
- Parameterize with `t.Run(name, func(t *testing.T){...})` subtests for each input combination.

## 06. Running and reading results

```sh
go test ./test/ -v -timeout 30m          # verbose, long timeout (real infra)
go test ./test/ -run TestS3Bucket        # one test
TF_IN_AUTOMATION=1 go test ./test/       # quieter output in CI
```

- Failures print the terraform output plus the assertion diff; `-v` shows every apply/destroy.
- In CI: run plan-tests on every PR, apply-tests nightly or on merge - apply tests cost real money and real time.

## 07. Terratest vs terraform test - which when?

  | Need                                   | terraform test (HCL) | Terratest (Go)      |
  | -------------------------------------- | -------------------- | ------------------- |
  | Quick unit tests of expressions/plan   | yes                  | overkill            |
  | Assert on real running infrastructure  | limited              | built for it        |
  | Query APIs / DBs / HTTP in assertions  | no                   | yes                 |
  | Team language                          | HCL only             | any Go skill level  |
  | CI integration                         | good                 | excellent           |

- Pattern used in production teams: `terraform test` for fast PR gates, Terratest for end-to-end verification of the whole stack.

## 08. Hands-On

- 1.
- Initialize a Go module and write `TestS3Bucket` against one of the course's S3 modules.
- 2.
- Assert on an output, then on something in the real world (bucket exists via aws-sdk or
  CLI).
- 3.
- Add a plan-only no-diff test.
- 4.
- Run `go test ./test/ -v` and watch the full create-assert-destroy cycle.
