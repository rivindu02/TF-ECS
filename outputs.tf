# =========================================================================
# ROOT LEVEL OUTPUTS
# =========================================================================

# Networking Outputs
output "vpc_id" {
  description = "The ID of the VPC"
  value       = module.networking.vpc_id
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = module.networking.private_subnet_ids
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = module.networking.public_subnet_ids
}

# Load Balancer Outputs
output "alb_dns_name" {
  description = "The URL to access your API"
  value       = module.load_balancer.alb_dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = module.load_balancer.alb_arn
}

output "target_group_arn" {
  description = "ARN of the target group"
  value       = module.load_balancer.target_group_arn
}

output "asg_arn" {
  description = "ARN of the ECS Auto Scaling Group"
  value       = module.compute.asg_arn
}

output "asg_name" {
  description = "Name of the ECS Auto Scaling Group"
  value       = module.compute.asg_name
}

# ECS Outputs
output "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  value       = module.ecs.cluster_name
}

output "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = module.ecs.cluster_arn
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = module.ecs.service_name
}

output "ecs_task_definition_arn" {
  description = "ARN of the ECS task definition"
  value       = module.ecs.task_definition_arn
}

output "cloudwatch_log_group" {
  description = "Name of the CloudWatch log group for ECS"
  value       = module.ecs.log_group_name
}

# API Access
output "api_url" {
  description = "URL to access the API"
  value       = "http://${module.load_balancer.alb_dns_name}"
}
