# Packer lab files

These are the same files available from **Download lab files** in the Packer
course. Extract the ZIP into a writable directory, or start in
`course-packer/labs` from a repository checkout.

## Choose a lab

| Directory | Labs | What you need |
| --- | --- | --- |
| [`capstone/image/`](capstone/image/) | 02-06, 09 | Packer 1.14+, a running Docker engine, and access to download the plugin and base image |
| [`capstone/deploy/`](capstone/deploy/) | 08-09 | Terraform 1.6+, the same Docker engine, and an image already built by Packer |

- Start with the course's setup lab, then follow the
  [capstone walkthrough](capstone/README.md) from tool checks through rollback
  and cleanup. The Docker workflow needs no cloud account or credentials.
- Run Packer from the template directory and Terraform from the deployment
  directory. Use a fresh lab copy so old state and manifests don't get mixed
  with a new run.

## Follow one release from source to deployment

1. [`v1.pkrvars.hcl`](capstone/image/v1.pkrvars.hcl) selects `release = "v1"`.
   Pass it explicitly with `-var-file`; it isn't loaded automatically.
2. [`web.pkr.hcl`](capstone/image/web.pkr.hcl) starts a build container from
   `nginx:alpine` by default and passes `release` to the script as `RELEASE`.
3. [`bake.sh`](capstone/image/bake.sh) writes the release into nginx's default
   page. Packer checks the nginx configuration and that the page exists and
   is nonempty before committing the image.
4. Packer tags the image `packer-course-web:v1` and records build metadata in
   `packer-manifest.json`. The manifest doesn't store or deploy the image.
5. [`main.tf`](capstone/deploy/main.tf) takes the `sha256:...` image ID from
   `docker image inspect`, not the tag or the manifest. Terraform starts that
   image and exposes it at `http://127.0.0.1:18080/` by default.
6. Build `v2`, test its response, and then make a new Terraform plan with the
   original v1 ID. That rolls back the deployment without rebuilding v1.

## File-by-file reference

| File | What it controls |
| --- | --- |
| [`.gitignore`](.gitignore) | Keeps downloaded providers, state, plans, and Packer logs and manifests out of commits. |
| [`capstone/README.md`](capstone/README.md) | Exact commands, expected output, and troubleshooting for the Docker capstone. |
| [`capstone/image/web.pkr.hcl`](capstone/image/web.pkr.hcl) | Packer and plugin constraints, base image, release validation, provisioners, tagging, and manifest generation. |
| [`capstone/image/bake.sh`](capstone/image/bake.sh) | Page content. Runs **inside** the build container, not on your host. |
| [`capstone/image/v1.pkrvars.hcl`](capstone/image/v1.pkrvars.hcl) | Initial release used for the first deploy and rollback. |
| [`capstone/image/v2.pkrvars.hcl`](capstone/image/v2.pkrvars.hcl) | Candidate release used to verify promotion. The template and app script stay the same. |
| [`capstone/deploy/main.tf`](capstone/deploy/main.tf) | Validates the image ID, manages one Docker container, and returns the local test URL. |
