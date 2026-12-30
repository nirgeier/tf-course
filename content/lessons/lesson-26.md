## Terraform docs - functions

- Docs: [https://developer.hashicorp.com/terraform/language/functions](https://developer.hashicorp.com/terraform/language/functions)

#### Notes

- Terraform ships a large built-in function library: strings, collections, numbers, encoding, filesystem and IP/CIDR math.
- This lab drills the everyday families with runnable `terraform console` one-liners - everything here can be rehearsed in the console lab (18) before it goes into configuration.

## 01. String functions

```hcl
> upper("terraform")                      # "TERRAFORM"
> lower("TERRAFORM")                      # "terraform"
> title("hello world")                    # "Hello World"
> trimspace("  padded  ")                 # "padded"
> replace("a-b-c", "-", "/")              # "a/b/c"
> split(",", "a,b,c")                     # ["a", "b", "c"]
> join("-", ["a", "b", "c"])              # "a-b-c"
> format("instance-%03d", 7)              # "instance-007"
> formatlist("%s.example.com", ["a","b"]) # ["a.example.com", "b.example.com"]
> substr("terraform", 0, 4)               # "terr"
> regex("[0-9]+", "v1.2.3")               # ["1", "2", "3"] - wait: first match
> regexall("[0-9]+", "v1.2.3")            # ["1", "2", "3"] - all matches
```

- `format`/`formatlist` are printf-style: `%s` string, `%d` number, `%03d` zero-padded.
- `regex` returns the first match as a list; `regexall` returns every match - a classic gotcha.

## 02. Collection functions

```hcl
> length(["a", "b", "c"])                 # 3
> length({ a = 1, b = 2 })               # 2 (keys)
> keys({ b = 2, a = 1 })                  # ["a", "b"] - sorted
> values({ b = 2, a = 1 })                # [2, 1] - in key order
> merge({ a = 1 }, { b = 2 })             # { a = 1, b = 2 }
> lookup({ a = 1 }, "b", "fallback")     # "fallback" - safe map access
> contains(["a", "b"], "a")               # true
> index(["a", "b"], "b")                  # 1
> distinct(["a", "a", "b"])               # ["a", "b"]
> flatten([[1, 2], [3]])                  # [1, 2, 3]
> slice(["a","b","c","d"], 1, 3)          # ["b", "c"] - end exclusive
> sort(["c", "a", "b"])                   # ["a", "b", "c"]
> reverse([1, 2, 3])                      # [3, 2, 1]
> setproduct(["a","b"], [1,2])            # [["a",1],["a",2],["b",1],["b",2]]
> zipmap(["a","b"], [1,2])                # { a = 1, b = 2 }
```

- `lookup(map, key, default)` never errors on a missing key - prefer it over `map[key]` when the key may be absent.
- `setproduct` is the generator behind "every zone x every instance type" matrices.

## 03. Numeric and math functions

```hcl
> max(1, 5, 3)                            # 5
> min(1, 5, 3)                            # 1
> ceil(1.2)                               # 2
> floor(1.8)                              # 1
> abs(-3)                                 # 3
> pow(2, 10)                              # 1024
> parseint("42", 10)                      # 42
> parseint("ff", 16)                      # 255 - hex!
> element(["a","b","c"], 1)               # "b" - wraps around on overflow
```

- `element(list, i)` wraps: index 3 of a 2-item list is item 1, not an error - handy for round-robin patterns, dangerous when you expect bounds checks.

## 04. Encoding, crypto and type conversion

```hcl
> base64encode("hello")                   # "aGVsbG8="
> base64decode("aGVsbG8=")               # "hello"
> jsonencode({ a = 1 })                   # "{\"a\":1}"
> jsondecode("{\"a\":1}")                 # { a = 1 }
> yamldecode("a: 1\n")                    # { a = 1 }
> jsonencode([for i in [1,2] : i])       # "[1,2]"
> tostring(42)                            # "42"
> tonumber("42")                          # 42
> tolist(["a"])                           # ["a"] - already a list
> toset(["a", "a"])                       # ["a"] - deduplicated set
> tomap({ a = 1 })                        # { a = 1 }
```

- Conversion direction matters: `for_each` needs map/set - `toset(var.list)` turns a list into a stable-keyed set.
- `jsonencode`/`jsondecode` are the bridge to user_data scripts and API payloads.

## 05. Filesystem and template functions

```hcl
> file("data.json")                       # raw contents of a file
> fileexists("data.json")                 # true/false - guard before file()
> fileset("${path.module}/conf", "*.tf")  # list files matching a glob
> templatefile("user_data.tftpl", { n = 1 })   # render a template
> path.module                             # directory of the current module
> path.cwd                                # where you ran terraform
```

- `file()` on a missing path fails the whole plan - pair it with `fileexists()` or `try()` (lab 27).

## 06. IP and CIDR functions

```hcl
> cidrsubnet("10.0.0.0/16", 8, 3)         # "10.0.3.0/24"
> cidrsubnet("10.0.0.0/16", 8, 200)       # more subnets than /24s: works
> cidrhost("10.0.0.0/24", 5)              # "10.0.0.5"
> cidrnetmask("10.0.0.0/24")              # "255.255.255.0"
> cidrcontains("10.0.0.0/16", "10.0.5.9") # true
```

- The backbone of "compute every subnet from one VPC CIDR" - combine with `for_each` over `var.azs` to build a whole network in a few lines.

## 07. Hands-On

- 1.
- In `terraform console`, evaluate one expression from each section.
- 2.
- Build a subnet list for three AZs from `10.0.0.0/16` with `cidrsubnet` + `for`.
- 3.
- Use `zipmap` to turn a list of names and a list of ports into a map, then feed it to a `for_each`.
- 4.
- Read a JSON file with `file` + `jsondecode` and pull one value out.
