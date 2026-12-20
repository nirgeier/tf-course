# Guided Lab: Terraform data sources

## Before you start
  - Work through the lesson material - a sandbox with one provider configured.

## Scope
  - Read existing infrastructure with data blocks
  - count / for_each / provider / depends_on on data
  - terraform_remote_state between stacks
  - http and external data sources
  - The data vs variable vs resource decision

## Exercises
1. Write a `data` block that looks up an existing resource (an AMI, a VPC, or a Kubernetes namespace) and reference it from a `resource` block.
2. Apply and confirm the plan shows the data block as "read", never as "+ create".
3. Change the external resource (or its filter) and re-plan - observe that data is read at plan time.
4. Loop a data source with `for_each` over two zones/regions and index the results.
5. Read another stack's outputs with `terraform_remote_state` and pass one value into a resource.
6. Fetch a URL with `data.http` and use the value inside a `templatefile`.
7. For three values in your configuration, decide and write down whether each should be a variable, a data source or a resource - and why.

## Goal
Finish able to read any external fact into configuration - and know when data is the right tool.
