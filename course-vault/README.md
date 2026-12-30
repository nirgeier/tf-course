# Vault Course

Seven labs cover secret storage and versioning, policies, AppRole, short-lived
credentials, Transit encryption, and production operations. In the capstone,
an application identity reads a secret, sees it rotate, and loses access when
its token is revoked.

Run `./start.sh --rebuild` at the repository root and choose **Vault Course** at
<http://localhost:3000/>. For a standalone preview:

```bash
python3 build-site.py --course course-vault
python3 -m http.server 3003 --bind 127.0.0.1 --directory course-vault/site
```

Download the lab bundle from the workshop or start with the
[capstone guide](labs/capstone/README.md). The labs use local Docker and fake
data only. Vault dev mode is not suitable for production.
