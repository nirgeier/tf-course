- `terraform graph` produces a visual representation of your Terraform configuration - the **resource
  graph** Terraform uses to decide what to create, update and destroy, and in what order.

- Official docs: <https://developer.hashicorp.com/terraform/cli/commands/graph>

---

## 01. Generate the graph

- Terraform outputs the graph in [DOT](https://graphviz.org/doc/info/lang.html) format.
- Render it to an image with Graphviz:

```sh

brew install graphviz
# Linux
sudo apt-get install graphviz

terraform graph | dot -Tsvg > graph.svg
open graph.svg        # macOS
```

- Other useful outputs:

```sh
# only the resources (drop the module nodes)
terraform graph -type plan

# just one resource and its dependencies
terraform graph -type plan | dot -Tsvg > one.svg
```

---

## 02. Read the graph

- Nodes are resources (`kubernetes_namespace.codewizard`) and module calls.
- Edges are dependencies - Terraform creates nodes with no dependencies
  **in parallel**, and waits for dependencies before creating dependents.
- This is why an `apply` sometimes looks "slow": the graph shows the true
  dependency chain.

---

## 03. Why graphs matter

- **Debugging** - when `apply` fails or a resource is replaced unexpectedly,
  the graph shows who depends on whom.
- **Design** - big fan-in/fan-out patterns hint at modules worth extracting.
- **Performance** - independent resources in one apply run concurrently.

---

## 04. Cleanup

```sh
rm -f graph.svg one.svg
```

> **Tip**
> `terraform graph` works on any configuration - even one that fails
> `validate`, as long as the syntax parses.
