Sometimes a resource is healthy in the real world but you want Terraform to
**rebuild it from scratch** - after a bad manual change, a moved certificate,
or a corrupted disk. This lab covers forcing replacement, the legacy `taint`
workflow, and the modern `-replace` flag.

Official docs:
<https://developer.hashicorp.com/terraform/cli/commands/apply#replace>

---

## 01. Mark a resource for replacement (legacy `taint`)

Historically Terraform had dedicated commands:

```sh
# mark a resource as "tainted" - it will be destroyed & recreated
terraform taint kubernetes_namespace.codewizard_namespace

# undo the taint without touching the resource
terraform untaint kubernetes_namespace.codewizard_namespace
```

> **Warning**
> `terraform taint` / `untaint` were **deprecated and removed** in modern
> Terraform (1.9+). They still appear in older labs and articles - know them,
> but use `-replace` instead.

---

## 02. The modern way: `apply -replace`

```sh
# plan + apply a replacement of one resource instance
terraform apply -replace="kubernetes_namespace.codewizard_namespace"

# or preview only
terraform plan -replace="kubernetes_namespace.codewizard_namespace"
```

`-replace` can be repeated, and also accepts an address with an index for
`count`/`for_each` resources:

```sh
terraform apply -replace='local_file.counter_demo[1]'
```

---

## 03. What happens during a replacement

1. Terraform plans a **destroy + create** for that single resource.
2. `create_before_destroy` (if set in the resource lifecycle) keeps the old
   instance alive until the new one is ready.
3. Dependents of the replaced resource are also re-evaluated.

---

## 04. Verify and clean up

```sh
terraform plan          # should show "No changes"
terraform state list    # resource still present, freshly created
```

> **Note**
> If you only want Terraform to *stop managing* a resource without deleting
> it, use `terraform state rm` - that is the opposite of tainting.