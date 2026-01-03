# =========================================================================
# ROOT LEVEL VARIABLES
# =========================================================================

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name for resource naming and tagging"
  type        = string
  default     = "RVK-school-tf-ecs"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "prod"
}

# =========================================================================
# NETWORKING VARIABLES
# =========================================================================

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_a_cidr" {
  description = "CIDR block for public subnet in AZ A"
  type        = string
  default     = "10.0.0.0/24"
}

variable "public_subnet_b_cidr" {
  description = "CIDR block for public subnet in AZ B"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_a_cidr" {
  description = "CIDR block for private subnet in AZ A"
  type        = string
  default     = "10.0.10.0/24"
}

variable "private_subnet_b_cidr" {
  description = "CIDR block for private subnet in AZ B"
  type        = string
  default     = "10.0.11.0/24"
}

variable "availability_zone_a" {
  description = "First availability zone"
  type        = string
  default     = "us-east-1a"
}

variable "availability_zone_b" {
  description = "Second availability zone"
  type        = string
  default     = "us-east-1b"
}

# =========================================================================
# SECURITY VARIABLES
# =========================================================================

variable "alb_port" {
  description = "Port for the Application Load Balancer"
  type        = number
  default     = 80
}

variable "app_port" {
  description = "Port for the application server"
  type        = number
  default     = 3000
}

variable "ssh_port" {
  description = "Port for SSH access"
  type        = number
  default     = 22
}

# =========================================================================
# LOAD BALANCER VARIABLES
# =========================================================================

variable "health_check_path" {
  description = "Health check path for the load balancer"
  type        = string
  default     = "/"
}

variable "health_check_matcher" {
  description = "Health check status codes"
  type        = string
  default     = "200-499"
}

# =========================================================================
# COMPUTE VARIABLES
# =========================================================================

variable "ecs_instance_type" {
  description = "Instance type for ECS EC2 nodes"
  type        = string
  default     = "t3.small"
}

variable "ecs_desired_capacity" {
  description = "Desired number of ECS EC2 instances"
  type        = number
  default     = 1
}

variable "ecs_min_size" {
  description = "Minimum number of ECS EC2 instances"
  type        = number
  default     = 1
}

variable "ecs_max_size" {
  description = "Maximum number of ECS EC2 instances"
  type        = number
  default     = 2
}

variable "ecs_volume_size" {
  description = "EBS volume size for ECS nodes in GB"
  type        = number
  default     = 30
}

variable "key_name" {
  description = "SSH key pair name for EC2 instances"
  type        = string
  default     = "rvk-server"
}

# =========================================================================
# ECS VARIABLES
# =========================================================================
# here we can use Fargate or Fargate Spot in future, but for now only EC2 is supported
variable "default_capacity_provider" {
  description = "Default capacity provider (EC2 only - self-managed instances)"
  type        = string
  default     = "EC2"
}

variable "task_cpu" {
  description = "CPU units for the ECS task (256, 512, 1024, 2048, 4096)"
  type        = string
  default     = "512"
}

variable "task_memory" {
  description = "Memory for the ECS task in MB"
  type        = string
  default     = "1024"
}

variable "api_container_name" {
  description = "Name of the API container"
  type        = string
  default     = "api-container"
}

variable "api_container_image" {
  description = "Docker image for the API container"
  type        = string
  default     = "343218189535.dkr.ecr.ap-southeast-1.amazonaws.com/rvk-school-management-api:latest"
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

variable "api_environment_variables" {
  description = "Environment variables for the API container"
  type = list(object({
    name  = string
    value = string
  }))
  default = [
    {
      name  = "MONGO_URI"
      value = "mongodb://mongodb.RVK-school-tf-ecs.local:27017/school_db"  # this actual service discovery endpoint 
    },  
    {
      name  = "PORT"
      value = "3000"
    }
  ]
}

variable "mongo_container_name" {
  description = "Name of the mongo container"
  type        = string
  default     = "mongo-container"
}

# The Docker image to use for the MongoDB container.
# This variable specifies the container image that will be pulled and used
# when deploying the MongoDB service in the ECS cluster.
# Default value is typically "mongo:latest" which pulls the latest MongoDB image
# from Docker Hub.
# Example values:
#   - "mongo:latest" (latest version)
#   - "mongo:5.0" (specific version)
#   - "mongo:4.4-focal" (specific version with OS variant)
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

variable "ecs_service_desired_count" {
  description = "Desired number of API ECS tasks"
  type        = number
  default     = 1
}

