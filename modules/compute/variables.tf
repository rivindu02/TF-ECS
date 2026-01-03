# =========================================================================
# COMPUTE MODULE - VARIABLES.TF
# =========================================================================

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

# =========================================================================
# ECS NODE VARIABLES
# =========================================================================

variable "private_subnet_ids" {
  description = "List of private subnet IDs for ECS nodes"
  type        = list(string)
}

variable "app_sg_id" {
  description = "Security group ID for the ECS nodes"
  type        = string
}

variable "ecs_instance_type" {
  description = "Instance type for ECS nodes"
  type        = string
  default     = "t3.small"
}

variable "ecs_ami_id" {
  description = "AMI ID for ECS nodes (leave empty for latest ECS-optimized)"
  type        = string
  default     = ""
}

variable "ecs_cluster_name" {
  description = "Name of the ECS cluster for node registration"
  type        = string
}

variable "ecs_instance_profile_name" {
  description = "Name of the IAM instance profile for ECS nodes"
  type        = string
}

variable "ecs_volume_size" {
  description = "EBS volume size for ECS nodes in GB"
  type        = number
  #default     = 30
}

# =========================================================================
# AUTO SCALING GROUP VARIABLES
# =========================================================================

variable "ecs_desired_capacity" {
  description = "Desired number of ECS instances"
  type        = number
  #default     = 1
}

variable "ecs_min_size" {
  description = "Minimum number of ECS instances"
  type        = number
  #default     = 1
}

variable "ecs_max_size" {
  description = "Maximum number of ECS instances"
  type        = number
  #default     = 2
}

variable "protect_from_scale_in" {
  description = "Protect instances from scale-in"
  type        = bool
  default     = false
}

variable "health_check_grace_period" {
  description = "Health check grace period in seconds"
  type        = number
  default     = 300
}

# =========================================================================
# COMMON VARIABLES
# =========================================================================

variable "key_name" {
  description = "SSH key pair name"
  type        = string
}

variable "enable_detailed_monitoring" {
  description = "Enable detailed CloudWatch monitoring"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default     = {}
}
