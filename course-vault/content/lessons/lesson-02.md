## Work with versions

- Keep the Lab 01 server running.
- All values in this exercise are fictional. `kv put` replaces the data at a path; `kv patch` adjusts
  selected fields in KV v2 without dropping the others.

```bash
v kv put -mount=secret course/version-demo message=first format=text
v kv patch -mount=secret course/version-demo message=second
v kv get -mount=secret course/version-demo
v kv get -mount=secret -version=1 course/version-demo
v kv metadata get -mount=secret course/version-demo
```

- The current result contains `second` and still contains `format=text`; version 1 says `first`.
- Use check-and-set for concurrent writers so they don't accidentally overwrite one another.
- For example, adding `-cas=1` to a `kv put` now should fail because current version is 2.

## Recover a soft-deleted version

```bash
v kv delete -mount=secret -versions=2 course/version-demo
v kv metadata get -mount=secret course/version-demo
v kv undelete -mount=secret -versions=2 course/version-demo
v kv get -mount=secret -version=2 -field=message course/version-demo
```

- Soft delete marks a version unavailable; `undelete` restores it. `kv destroy` permanently removes
  selected versions.
- Deleting metadata is broader still: it removes the entire key and all versions.
