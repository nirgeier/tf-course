## Before you start
Check that port `18082` and container name `packer-course-smoke` are available.
## Scope
One disposable container.
## Exercises
1. Boot the v1 image using its default entrypoint.
2. Verify the release string over HTTP.
3. View the container logs and remove the container.
## Goal
Prove the shipped artifact serves traffic.

## Solution

```bash
docker run -d --name packer-course-smoke -p 127.0.0.1:18082:80 packer-course-web:v1
curl -fsS --retry 10 --retry-connrefused http://127.0.0.1:18082/ |
  grep -F 'Packer workshop release v1'
docker logs packer-course-smoke
```

Expect the v1 heading in the response. After inspecting the logs:

```bash
docker rm -f packer-course-smoke
```
