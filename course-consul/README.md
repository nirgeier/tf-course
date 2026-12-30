# Consul Course

Seven labs cover agents, catalog registration, health checks, DNS, KV, ACLs,
and service mesh design. The local capstone runs two web instances, observes a
failure through the health API and DNS, and verifies discovery after recovery.

Run `./start.sh --rebuild` at the repository root and choose **Consul Course** at
<http://localhost:3000/>. For a standalone preview:

```bash
python3 build-site.py --course course-consul
python3 -m http.server 3004 --bind 127.0.0.1 --directory course-consul/site
```

Download the lab bundle from the workshop or start with the
[capstone guide](labs/capstone/README.md). No cloud account is needed. The
single-node dev agent is local only, not a production deployment.
