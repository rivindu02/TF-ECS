# =========================================================================
# COMPUTE MODULE - OUTPUTS.TF
# =========================================================================

# ECS ASG Outputs
output "asg_arn" {
  description = "ARN of the ECS Auto Scaling Group"
  value       = aws_autoscaling_group.ecs_asg.arn
}

output "asg_id" {
  description = "ID of the ECS Auto Scaling Group"
  value       = aws_autoscaling_group.ecs_asg.id
}

output "asg_name" {
  description = "Name of the ECS Auto Scaling Group"
  value       = aws_autoscaling_group.ecs_asg.name
}

output "launch_template_id" {
  description = "ID of the ECS launch template"
  value       = aws_launch_template.ecs_nodes.id
}

output "launch_template_latest_version" {
  description = "Latest version of the ECS launch template"
  value       = aws_launch_template.ecs_nodes.latest_version
}

output "ecs_optimized_ami_id" {
  description = "ID of the ECS-optimized AMI"
  value       = data.aws_ami.ecs_optimized.id
}

output "asg_capacity_provider_name" {
  description = "Name of the ECS Auto Scaling Group capacity provider"
  value       = "${var.project_name}-asg-provider"
}
