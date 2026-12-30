## Keep image baking and deployment separate

- Packer owns artifact creation; Terraform owns the running infrastructure and
  its state.
- Pass the approved artifact to Terraform as a normal input.
- Avoid invoking a Packer build inside `local-exec`: a routine plan or apply
  should not become an implicit image pipeline.

- In the local deployment, `docker_container.web` accepts a content-addressed
  image ID from the same engine.
- Use the complete `capstone/deploy/main.tf` you wrote in Lab 07 and the
  v1 image you baked in Lab 02:

```bash
cd "$PACKER_WORKSPACE/capstone/deploy"
ID=$(docker image inspect packer-course-web:v1 --format '{{.Id}}')
terraform init
terraform plan -var="image_id=$ID"
```

- The plan proposes one container on a fresh workspace.
- When v1 is deployed, selecting v2 proposes a replacement.
- Review both destruction and creation, check the target runtime, and apply a
  saved plan only against the state it was created for.

## Where other platforms differ

| Runtime | Handoff to Terraform |
| --- | --- |
| Same local Docker engine | Full `.Id` from `docker image inspect` |
| Registry-backed container deployment | Repository and digest; ensure the target can pull it |
| AWS EC2 | AMI ID in the target region and permission to use it |
| Autoscaling or fleets | New launch template or image version plus a controlled rollout |

- On rollback, plan against the current state using the previous known-good
  artifact.
- Restore any compatible runtime settings too.
- Image rollback alone cannot undo a destructive database migration; plan
  compatibility across releases.
