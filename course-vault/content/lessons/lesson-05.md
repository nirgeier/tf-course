## Encrypt without storing the application payload in Vault

- Transit performs cryptographic operations.
- Your application normally stores the ciphertext outside Vault and sends it back when it
  needs decryption.
- The encryption key remains managed by Vault.
- Base64 is a transport encoding, not encryption.

```bash
v secrets enable transit
v write -f transit/keys/course
PLAINTEXT=$(printf %s 'transit-demo' | openssl base64 -A)
OLD=$(v write -field=ciphertext transit/encrypt/course plaintext="$PLAINTEXT")
printf '%s\n' "$OLD"
v write -f transit/keys/course/rotate
NEW=$(v write -field=ciphertext transit/rewrap/course ciphertext="$OLD")
printf '%s\n' "$NEW"
v write -field=plaintext transit/decrypt/course ciphertext="$NEW" | openssl base64 -d -A
```

- Expect `vault:v1:` then `vault:v2:` and recovered text `transit-demo`.
- Rotation changes the version used for encryption, but does not rewrite stored ciphertext.
  `rewrap` produces new ciphertext without returning plaintext.
- Don't raise the minimum decryption version until dependent data has been rewrapped and
  recovery has been tested.

- In production use separate encrypt/decrypt privileges where practical, control key
  rotation independently of app identities, and avoid logging sensitive request payloads.
