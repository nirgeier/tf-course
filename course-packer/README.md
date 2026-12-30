# Packer Course

Nine labs and practice tasks cover HCL templates, plugins, builders, provisioners,
artifact metadata, testing, CI/CD, and image promotion.
The capstone bakes two releases of a web image and uses Terraform to deploy,
verify, upgrade and roll back the application on local Docker.

## Start the course

From the repository root, run `./start.sh --rebuild` and choose **Packer Course**
at <http://localhost:3000/>. To serve only this course:

```bash
python3 build-site.py --course course-packer
python3 -m http.server 3002 --bind 127.0.0.1 --directory course-packer/site
```

Open <http://localhost:3002/>. Start from an empty directory in Lab 01 and
follow the labs in order. Each file is shown where you create it; each
task has a copyable solution. The [lab files](labs/) and ZIP are optional
finished references. No cloud account is required.
