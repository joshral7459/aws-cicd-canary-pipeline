# Root Module - Terraform Configuration for Canary Deployments Infrastructure
# Converted from CloudFormation root-stack.yaml

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      ManagedBy = "Terraform"
      Project   = var.project_name
    }
  }
}

# Network Module - VPC, Subnets, Internet Gateway, Route Tables
module "network" {
  source = "./modules/network"

  project_name = var.project_name
  environment  = var.environment
}

# IAM Module - IAM Roles and Policies
module "iam" {
  source = "./modules/iam"

  project_name = var.project_name
  environment  = var.environment
}

# Security Module - Security Groups
module "security" {
  source = "./modules/security"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.network.vpc_id

  depends_on = [module.iam, module.network]
}

# ALB Module - Application Load Balancer, Listeners, Target Groups
module "alb" {
  source = "./modules/alb"

  project_name          = var.project_name
  environment           = var.environment
  vpc_id                = module.network.vpc_id
  public_subnet_1_id    = module.network.public_subnet_1_id
  public_subnet_2_id    = module.network.public_subnet_2_id
  alb_security_group_id = module.security.alb_security_group_id

  depends_on = [module.security, module.network]
}

# ECR Module - Container Registry
module "ecr" {
  source = "./modules/ecr"

  project_name = var.project_name
  environment  = var.environment
}

# ECS Module - Cluster, Task Definitions, Services
module "ecs" {
  source = "./modules/ecs"

  project_name                = var.project_name
  environment                 = var.environment
  vpc_id                      = module.network.vpc_id
  ecs_security_group_id       = module.security.ecs_security_group_id
  production_target_group_arn = module.alb.production_target_group_arn
  canary_target_group_arn     = module.alb.canary_target_group_arn
  public_subnet_1_id          = module.network.public_subnet_1_id
  public_subnet_2_id          = module.network.public_subnet_2_id
  task_execution_role_arn     = module.iam.task_execution_role_arn
  task_role_arn               = module.iam.task_role_arn

  depends_on = [module.ecr, module.security, module.iam]
}
