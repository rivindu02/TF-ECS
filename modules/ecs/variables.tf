# =========================================================================
# ECS MODULE - VARIABLES.TF
# =========================================================================

# =========================================================================
# GENERAL VARIABLES
# =========================================================================

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for service discovery"
  type        = string
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default     = {}
}

# =========================================================================
# CLUSTER VARIABLES
# =========================================================================

variable "enable_container_insights" {
  description = "Enable CloudWatch Container Insights"
  type        = bool
  default     = true
}

# =========================================================================
# CAPACITY PROVIDER VARIABLES
# =========================================================================

variable "asg_arn" {
  description = "ARN of the Auto Scaling Group for EC2 capacity provider"
  type        = string
}

variable "enable_managed_termination_protection" {
  description = "Enable managed termination protection for ASG"
  type        = bool
  default     = false
}

variable "target_capacity" {
  description = "Target capacity percentage for managed scaling"
  type        = number
  default     = 100
}

variable "min_scaling_step_size" {
  description = "Minimum scaling step size"
  type        = number
  default     = 1
}

variable "max_scaling_step_size" {
  description = "Maximum scaling step size"
  type        = number
  default     = 10
}

variable "default_capacity_provider" {
  description = "Default capacity provider (EC2 only)"
  type        = string
  default     = "EC2"
}

# =========================================================================
# TASK DEFINITION VARIABLES
# =========================================================================

variable "task_cpu" {
  description = "CPU units for the task (256, 512, 1024, 2048, 4096)"
  type        = string
  default     = "512"
}

variable "task_memory" {
  description = "Memory for the task in MB"
  type        = string
  default     = "1024"
}

variable "ecs_execution_role_arn" {
  description = "ARN of the ECS task execution role"
  type        = string
}

variable "ecs_task_role_arn" {
  description = "ARN of the ECS task role (optional)"
  type        = string
  default     = null
}

# =========================================================================
# API CONTAINER VARIABLES
# =========================================================================

variable "api_container_name" {
  description = "Name of the API container"
  type        = string
  #default     = "api-container"
}

variable "api_container_image" {
  description = "Docker image for the API container"
  type        = string
}

variable "api_container_cpu" {
  description = "CPU units for the API container"
  type        = number
  default     = 256
}

variable "api_container_memory" {
  description = "Memory for the API container in MB"
  type        = number
  default     = 512
}

variable "app_port" {
  description = "Port the application listens on"
  type        = number
  default     = 3000
}

variable "api_environment_variables" {
  description = "Environment variables for the API container"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

# =========================================================================
# MONGO CONTAINER VARIABLES
# =========================================================================

variable "mongo_container_name" {
  description = "Name of the MongoDB container"
  type        = string
  #default     = "mongo"
}

variable "mongo_container_image" {
  description = "Docker image for MongoDB"
  type        = string
  default     = "mongo:latest"
}

variable "mongo_container_cpu" {
  description = "CPU units for the MongoDB container"
  type        = number
  default     = 256
}

variable "mongo_container_memory" {
  description = "Memory for the MongoDB container in MB"
  type        = number
  default     = 400
}

variable "mongo_task_cpu" {
  description = "CPU units for the MongoDB task"
  type        = string
  default     = "256"
}

variable "mongo_task_memory" {
  description = "Memory for the MongoDB task in MB"
  type        = string
  default     = "512"
}

variable "mongo_desired_count" {
  description = "Desired number of MongoDB tasks"
  type        = number
  default     = 1
}

variable "mongo_security_group_id" {
  description = "Security group ID for MongoDB tasks"
  type        = string
}


# =========================================================================
# LOGGING VARIABLES
# =========================================================================

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 30
}

# =========================================================================
# SERVICE VARIABLES
# =========================================================================

variable "desired_count" {
  description = "Desired number of tasks"
  type        = number
  default     = 1
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for ECS tasks"
  type        = list(string)
}

variable "app_security_group_id" {
  description = "Security group ID for the ECS tasks"
  type        = string
}

variable "target_group_arn" {
  description = "ARN of the target group for load balancing"
  type        = string
}

variable "deployment_maximum_percent" {
  description = "Maximum percent of desired count during deployment"
  type        = number
  default     = 200
}

variable "deployment_minimum_healthy_percent" {
  description = "Minimum healthy percent during deployment"
  type        = number
  default     = 100
}




