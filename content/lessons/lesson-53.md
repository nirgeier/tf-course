- The last lab: destroy everything you created and verify the emulator is empty again.
- Cleanup is part of every lab - and with the emulator there is a safety net: everything
  lives in memory, so stopping the emulator wipes it all anyway.

## 01. Destroy every step directory

- Every step directory has its own state, so destroy each one:

```bash
for d in ~/terraform-aws-labs/*/; do
  echo "=== $d"
  (cd "$d" && terraform destroy -auto-approve)
done
```

## 02. The S3 bucket is not empty

- `01-s3-bucket` also contains the object you uploaded with the CLI in the first lab.
- If the destroy of the bucket complains that it is not empty, empty it first:

```bash
aws s3 rm s3://lab-logs-bucket --recursive
(cd ~/terraform-aws-labs/01-s3-bucket && terraform destroy -auto-approve)
```

- This is the same lesson again: the CLI-created object was never in Terraform's state, so
  `terraform destroy` does not know it exists.

## 03. Verify that the emulator is empty again

```bash
aws s3 ls
aws sqs list-queues
aws dynamodb list-tables
```

- All three should print nothing.

## 04. Confirm the states are clean

```bash
for d in ~/terraform-aws-labs/*/; do
  (cd "$d" && echo "=== $d" && terraform state list)
done
```

- Every `terraform state list` should be empty.

- Remember: the emulator keeps everything in memory.
- Even if you leave something behind, stopping the emulator deletes all resources and the
  per-run credentials - nothing persists and nothing costs money.
- On real AWS the same cleanup is what keeps the bill at zero.
