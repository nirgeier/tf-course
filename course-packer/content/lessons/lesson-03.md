## Read the HCL

| Block | Role in this template |
| --- | --- |
| `packer` | Core version constraint and pinned plugin source/version |
| `variable` | Typed public input, optional default and validation |
| `locals` | Derived values or shared names internal to the template |
| `source` | Builder type, label and builder options |
| `build` | Selects sources and attaches provisioners and post-processors |

- `source "docker" "nginx"` is addressed as `source.docker.nginx` in HCL.
- The build name `web` makes the CLI build selector `web.docker.nginx`.
- In a multi-target template, split platform details into distinct sources and
  choose `-only` or `-except` to scope a run; each source produces a separate
  artifact.

## Try inputs and selection

- From `capstone/image`, compare an explicit file, a CLI override and an
  environment input:

```bash
cd "$PACKER_WORKSPACE/capstone/image"
packer validate -var-file=v1.pkrvars.hcl .
packer validate -var-file=v1.pkrvars.hcl -var='release=preview-1' .
PKR_VAR_release=preview-2 packer validate .
packer build -only=web.docker.nginx -var='release=preview-1' .
docker image inspect packer-course-web:preview-1 --format '{{.Id}}'
```

- Explicit variables override defaults.
- Environment inputs use `PKR_VAR_`, unlike Terraform's `TF_VAR_`.
- Packer automatically loads `.auto.pkrvars.hcl` files; `v1.pkrvars.hcl` is
  deliberately explicit.
- Keep only nonsecret inputs in committed variable files.
- `sensitive = true` is not a guarantee that scripts, artifacts, or debug logs
  cannot disclose the value.

## Check a failure case

```bash
packer validate -var='release=Invalid Tag' .
```

- Expect a nonzero exit and a validation message.
- No image should be created.
- Remove the successful scratch image:

```bash
docker image rm packer-course-web:preview-1
```
