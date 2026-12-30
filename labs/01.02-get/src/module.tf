# Registry module used to inspect what terraform get downloads; not a deployment recipe.
module "consul" {
  source = "hashicorp/consul/aws"
}
