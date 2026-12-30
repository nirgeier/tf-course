# Data for this environment, not a Terragrunt unit. The service uses
# read_terragrunt_config to load locals.environment from the nearest env.hcl.
# Edit the value here to change the producer's greeting; the consumer gets the
# changed greeting from the producer's applied output, not directly from here.
locals {
  environment = "dev"
}
