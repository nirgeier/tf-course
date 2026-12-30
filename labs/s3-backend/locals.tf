# Naming exercise only: neither local is consumed by the backend resources.
locals {
  prefix = "dev"
  res    = "${local.prefix}_name"
}



