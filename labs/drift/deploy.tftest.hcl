# Native Terraform test scenarios (Terraform >= 1.6).
# Reference only in this directory: these runs expect the testing lab's
# local_file.demo, number_of_files and file_count, not local_file.drift_demo.
# Use ../testing/ for the matching root and numeric file_count assertion.

run "defaults_create_two_files" {
  command = plan

  assert {
    condition     = length(local_file.demo) == 2
    error_message = "Default number_of_files should create 2 files"
  }
}

run "validation_rejects_zero" {
  command = plan

  variables {
    number_of_files = 0
  }

  expect_failures = [
    var.number_of_files,
  ]
}

run "explicit_count_applies" {
  command = apply

  variables {
    number_of_files = 3
  }

  assert {
    condition     = output.file_count == "3"
    error_message = "Expected the output to report 3 files"
  }
}