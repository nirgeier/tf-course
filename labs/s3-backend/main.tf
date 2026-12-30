# The shown source is unresolved in this root: the globals example lives under
# backend-s3/modules/globals/. Inspect it before adapting the module path.
# "import" the global module with the vars
module "globals" {
  source = "./modules/globals"
}
