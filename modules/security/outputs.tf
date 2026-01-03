# =========================================================================
# SECURITY MODULE - OUTPUTS.TF
# =========================================================================

output "alb_sg_id" {
  description = "ID of the ALB security group"
  value       = aws_security_group.alb.id
}


output "app_sg_id" {
  description = "ID of the application security group"
  value       = aws_security_group.app.id
}

output "mongo_sg_id" {
  description = "ID of the MongoDB security group"
  value       = aws_security_group.mongo.id
}

# ECS IAM Role Outputs
output "ecs_execution_role_arn" {
  description = "ARN of the ECS task execution role"
  value       = aws_iam_role.ecs_execution_role.arn
}

output "ecs_execution_role_name" {
  description = "Name of the ECS task execution role"
  value       = aws_iam_role.ecs_execution_role.name
}

output "ecs_task_role_arn" {
  description = "ARN of the ECS task role"
  value       = aws_iam_role.ecs_task_role.arn
}

output "ecs_task_role_name" {
  description = "Name of the ECS task role"
  value       = aws_iam_role.ecs_task_role.name
}

output "ecs_node_role_arn" {
  description = "ARN of the ECS node role"
  value       = aws_iam_role.ecs_node_role.arn
}

output "ecs_node_role_name" {
  description = "Name of the ECS node role"
  value       = aws_iam_role.ecs_node_role.name
}

output "ecs_node_instance_profile_name" {
  description = "Name of the ECS node instance profile"
  value       = aws_iam_instance_profile.ecs_node.name
}

output "ecs_node_instance_profile_arn" {
  description = "ARN of the ECS node instance profile"
  value       = aws_iam_instance_profile.ecs_node.arn
}
