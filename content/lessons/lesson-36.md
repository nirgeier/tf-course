- **Configuration drift** is one of the most important - and most overlooked - concepts in
  Terraform state management.
- It is when the **actual infrastructure** is no longer equal to what Terraform believes
  exists in `terraform.tfstate`.

- (Concept covered in the Kubesimplify Terraform Crash Course, "Terraform State" chapter;
  HashiCorp's reference:
  <https://www.hashicorp.com/blog/detecting-and-managing-drift-with-terraform>)

---

## 01. How does drift happen?

- Imagine `main.tf` defines an EC2 instance and an RDS instance, and you run `terraform apply`.
- Both exist in the state file - everything is fine.

- Now someone on the team - perhaps a beginner following the AWS console instead of the code
  - **manually deletes the EC2 instance from the UI**.

- According to your state file: the resource exists.
- According to reality: the resource is gone.

- That mismatch is **drift**.
- Common causes:

- Manual changes in the cloud console / CLI (the classic).
- Another tool or pipeline modifying the same resources.
- Partial `apply` runs that were interrupted.
- Resources created outside Terraform entirely (see lesson 9, `import`).

---

## 02. Detect drift with `terraform plan`

- `terraform plan` always compares three things:

- 1. your **configuration** (desired state), 2. your **state file**, and 3. the **real
  infrastructure** (it refreshes first).

- If someone deleted the EC2 instance behind your back, `plan` shows it wants to **create**
  that resource again - that is drift surfacing in the plan output:

```sh
terraform plan

#   # aws_instance.web must be replaced
```

- In CI, you can run `terraform plan` on a schedule and alert when it is not empty - that is how teams
  catch drift before it becomes an outage.

---

## 03. Fix drift - three strategies

### A. Bring reality back to the code (`terraform apply`)

- The infrastructure-as-code purist fix: let Terraform recreate whatever is missing.
- The code is the truth.

```sh
terraform apply        # recreates the deleted instance
```

### B. Update the code to match reality

- If the manual change was actually *wanted*, encode it: edit the `.tf` files to describe the
  new reality, then `plan` / `apply` until the plan is empty.

### C. Sync the state only (`terraform apply -refresh-only`)

- When the real world changed but your configuration should stay as-is and the state file
  just needs to catch up:

```sh
terraform apply -refresh-only
terraform plan         # should now be clean
```

> **Warning**
> `-refresh-only` updates state from reality *without* changing real
> resources. If the config and reality disagree, the next normal `apply`
> will still try to "fix" reality - decide which side is the truth first.

---

## 04. See drift explicitly

```sh
# what does Terraform think exists?
terraform state list

# refresh state from reality without applying anything
terraform refresh -verbose
```

- A clean way to audit: `terraform plan -detailed-exitcode` returns `2` when a plan is non-empty - script it in a cron job
  for drift alarms.

---

## 05. Prevent drift

- **Remote state with locking** (lesson 17) so one run can't corrupt another.
- **No console changes** - changes go through pull requests like any code.
- **Immutable infrastructure** - replace, don't patch.
- **Periodic `plan` runs** in CI with alerts on non-empty plans.
- **Least privilege** - not everyone should be able to click in production.

---

## 06. Cleanup

```sh
terraform destroy -auto-approve
```
