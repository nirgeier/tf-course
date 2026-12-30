# Match the KV v2 API data path, not the shorthand in vault kv get.
# Nothing here grants writes, metadata listing, or access to sibling secrets.
path "secret/data/course/app" {
  capabilities = ["read"]
}
