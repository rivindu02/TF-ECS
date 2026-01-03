# =========================================================================
# ECS MODULE - OUTPUTS.TF
# =========================================================================

output "cluster_id" {
  description = "ID of the ECS cluster"
  value       = aws_ecs_cluster.main.id
}

output "cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.main.arn
}

output "cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.main.name
}

output "capacity_provider_name" {
  description = "Name of the EC2 capacity provider"
  value       = aws_ecs_capacity_provider.asg_provider.name
}

output "task_definition_arn" {
  description = "ARN of the API task definition"
  value       = aws_ecs_task_definition.api_task.arn
}

output "task_definition_family" {
  description = "Family of the API task definition"
  value       = aws_ecs_task_definition.api_task.family
}

output "task_definition_revision" {
  description = "Revision of the API task definition"
  value       = aws_ecs_task_definition.api_task.revision
}

output "mongo_task_definition_arn" {
  description = "ARN of the MongoDB task definition"
  value       = aws_ecs_task_definition.mongo_task.arn
}

output "mongo_service_id" {
  description = "ID of the MongoDB ECS service"
  value       = aws_ecs_service.mongo_service.id
}

output "mongo_service_name" {
  description = "Name of the MongoDB ECS service"
  value       = aws_ecs_service.mongo_service.name
}

output "service_id" {
  description = "ID of the API ECS service"
  value       = aws_ecs_service.api_service.id
}

output "service_name" {
  description = "Name of the API ECS service"
  value       = aws_ecs_service.api_service.name
}

output "service_discovery_namespace" {
  description = "Service discovery namespace"
  value       = aws_service_discovery_private_dns_namespace.main.name
}

output "mongodb_endpoint" {
  description = "MongoDB service discovery endpoint"
  value       = "mongodb.${aws_service_discovery_private_dns_namespace.main.name}:27017"
}

output "log_group_name" {
  description = "Name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.ecs_logs.name
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.ecs_logs.arn
}
