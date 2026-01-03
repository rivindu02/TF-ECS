terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    # hashicorp is a plugin that allows the infrastructure-as-code (IaC) tool Terraform to manage resources within Amazon Web Services (AWS) environments
    # This provider is essential for defining, provisioning, and managing AWS infrastructure (like EC2 instances, S3 buckets, and VPCs) using HashiCorp Configuration Language (HCL). 
  }
}

provider "aws" {
  region = var.aws_region
}

# This Terraform configuration uses the AWS provider. If the provider block 
# does not include explicit configuration details (e.g., access key, secret key, 
# or region), Terraform will rely on the AWS CLI configuration or environment 
# variables to authenticate and determine the region. Ensure that your AWS CLI 
# is properly configured with the necessary credentials and default region 
# before running this configuration.

locals {
  project_name = var.project_name
  environment  = var.environment
  tags = {
    Project     = local.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
  }
}

# =========================================================================
# NETWORKING MODULE
# =========================================================================
module "networking" {
  source = "./modules/networking"

  project_name           = local.project_name
  environment            = local.environment
  vpc_cidr               = var.vpc_cidr
  public_subnet_a_cidr   = var.public_subnet_a_cidr
  public_subnet_b_cidr   = var.public_subnet_b_cidr   
  private_subnet_a_cidr  = var.private_subnet_a_cidr
  private_subnet_b_cidr  = var.private_subnet_b_cidr
  availability_zone_a    = var.availability_zone_a
  availability_zone_b    = var.availability_zone_b

  tags = local.tags
}

# cidr is a method for efficiently allocating and routing IP addresses, 
# replacing older class-based systems to conserve IPv4 addresses and simplify internet routing. 
# It uses a compact "slash notation" (e.g., /24) to define an IP address range, 
# indicating how many bits are used for the network part, allowing for flexible network sizes and 
# better management of available IP space. 


# IP Address Structure: An IPv4 address has 32 bits, typically shown as four decimal numbers (e.g., 192.168.1.0).
# CIDR Notation: A "/n" suffix (like /24) is added, where 'n' is the number of bits used for the network portion of the address.
# Network Mask: The '/n' tells routers how many bits are fixed (network) and how many are variable (host), essentially defining a network mask.
# Example: In 192.168.1.0/24, the first 24 bits (192.168.1) identify the network, leaving the last 8 bits for host addresses

# =========================================================================
# SECURITY MODULE
# =========================================================================
module "security" {
  source = "./modules/security"

  project_name  = local.project_name
  environment   = local.environment
  vpc_id        = module.networking.vpc_id
  alb_port      = var.alb_port
  app_port      = var.app_port
  ssh_port      = var.ssh_port

  tags = local.tags
}

# =========================================================================
# LOAD BALANCER MODULE
# =========================================================================
module "load_balancer" {
  source = "./modules/load_balancer"

  project_name           = local.project_name
  environment            = local.environment
  vpc_id                 = module.networking.vpc_id           ## can't get before networking module is created, so use module.<module_name>.<output_name>
  public_subnets        = module.networking.public_subnet_ids ##
  alb_security_group_id = module.security.alb_sg_id         ##in order to reference a value from another module using the syntax module.<module_name>.<output_name>, you must define a corresponding output block within that source module's configuration file
  app_port              = var.app_port
  alb_port              = var.alb_port
  health_check_path     = var.health_check_path
  health_check_matcher  = var.health_check_matcher

  tags = local.tags
}

# =========================================================================
# COMPUTE MODULE
# =========================================================================
module "compute" {
  source = "./modules/compute"

  project_name              = local.project_name
  environment               = local.environment
  private_subnet_ids        = module.networking.private_subnet_ids    ##
  app_sg_id                 = module.security.app_sg_id               ##
  ecs_instance_type         = var.ecs_instance_type
  key_name                  = var.key_name
  ecs_cluster_name          = "${local.project_name}-cluster"
  ecs_instance_profile_name = module.security.ecs_node_instance_profile_name  ##
  ecs_desired_capacity      = var.ecs_desired_capacity  ## for fargate launch type these values are not required, but for ec2 launch type these values are required
  ecs_min_size              = var.ecs_min_size      
  ecs_max_size              = var.ecs_max_size
  ecs_volume_size           = var.ecs_volume_size    

  tags = local.tags
}

# =========================================================================
# ECS MODULE
# =========================================================================
module "ecs" {
  source = "./modules/ecs"

  project_name           = local.project_name
  environment            = local.environment
  aws_region             = var.aws_region
  vpc_id                 = module.networking.vpc_id
  
  # Capacity Provider Configuration
  asg_arn                = module.compute.asg_arn   ## asg-> Auto Scaling Group
  default_capacity_provider = var.default_capacity_provider ## used EC2
  
  # Task Definition Configuration
  task_cpu               = var.task_cpu # 512
  task_memory            = var.task_memory # 1024
  ecs_execution_role_arn = module.security.ecs_execution_role_arn  ## arn--> ARN (Amazon Resource Name)
  ecs_task_role_arn      = module.security.ecs_task_role_arn        ##

  #Grants the ECS agent permission to pull images from Amazon ECR, send container logs to CloudWatch, and retrieve secrets from Secrets Manager or Systems Manager Parameter Store.
  
  # API Container Configuration
  api_container_name     = var.api_container_name
  api_container_image    = var.api_container_image  # from the aws ecr repository
  api_container_cpu      = var.api_container_cpu  # 256
  api_container_memory   = var.api_container_memory # 512
  app_port               = var.app_port
  api_environment_variables = var.api_environment_variables # from service discovery endpoint (AWS cloud map)
  
  # MongoDB Container Configuration
  mongo_container_name    = var.mongo_container_name
  mongo_container_image  = var.mongo_container_image
  mongo_container_cpu    = var.mongo_container_cpu    # 256
  mongo_container_memory = var.mongo_container_memory # 400
  mongo_task_cpu         = var.mongo_task_cpu   # 256
  mongo_task_memory      = var.mongo_task_memory    # 512   ## set a Task Memory limit that is higher than an individual Container Memory limit.
  mongo_desired_count    = var.mongo_desired_count # 1
  
  # Service Configuration
  desired_count          = var.ecs_service_desired_count
  private_subnet_ids     = module.networking.private_subnet_ids
  app_security_group_id  = module.security.app_sg_id
  mongo_security_group_id = module.security.mongo_sg_id
  target_group_arn       = module.load_balancer.target_group_arn
  
  tags = local.tags

  depends_on = [module.compute]
}

## reason for making these module

# Root module that passes variables to child modules
# This module serves as the main entry point that defines variables once
# and passes them to child modules, eliminating the need to redefine
# variable values in each module folder. Child modules only need to
# declare variable names without default values, and receive the actual
# values from this root module through variable passing.



