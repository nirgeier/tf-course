# Terraform Modules Course

Eight short labs follow one module from a local project to a versioned Registry
release. The example creates a Kubernetes Namespace, an nginx Deployment, and
a ClusterIP Service. Test the module without a cluster, then deploy it and use
HTTP to verify the result.

Run `./start.sh --rebuild` from the repository root, open
<http://localhost:3000/>, and choose **Terraform Modules Course**. To preview
it on its own:

```bash
python3 build-site.py --course course-modules
python3 -m http.server 3005 --bind 127.0.0.1 --directory course-modules/site
```

Start with an empty directory in Lab 01 and work through the labs in order.
Each lab shows the complete contents of the files it creates or replaces.
Use **Copy** on the code blocks and open **Solution** on the Tasks tab for
the exact practice commands. **Download lab files** is an optional reference,
not starter code you need to follow the course.

Local exercises need no GitHub account. The publishing lab uses your own
public GitHub repository; it does not publish on your behalf or require a
cloud Kubernetes cluster.
