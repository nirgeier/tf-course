# Capstone skeleton (lesson 27) - fill in as you build bottom-up:
# networking -> security -> database -> app.
# The child module directories are not bundled. Build them and define their
# inputs/outputs before connecting the commented references or running init.
#
# Reference implementations:
#   https://github.com/kubesimplify/terraform-crash-course-2024
#   https://github.com/verma-kunal/nodejs-mysql

module "networking" {
  source = "./modules/networking"
  # vpc_cidr = var.vpc_cidr
}

module "security" {
  source = "./modules/security"
  # vpc_id = module.networking.vpc_id
}

module "database" {
  source = "./modules/database"
  # subnet_ids    = module.networking.private_subnet_ids
  # security_group = module.security.db_sg_id
}

module "app" {
  source = "./modules/app"
  # subnet_id     = module.networking.public_subnet_id
  # db_endpoint   = module.database.endpoint
}