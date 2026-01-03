# =========================================================================
# SECURITY MODULE - MAIN.TF
# =========================================================================
# This module handles all security-related resources:
# - Security Groups for ALB and Application Servers
# - Inbound/Outbound rules for security

# =========================================================================
# ALB SECURITY GROUP
# =========================================================================

resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-alb-sg-"   ## it is Mandatory to use name_prefix when using create_before_destroy
  description = "Security group for Application Load Balancer"
  vpc_id      = var.vpc_id

  # If a change requires the Security Group to be replaced (such as changing its name or description),
  # Terraform's default behavior is to delete the old group first and then create a new one. 

  # Avoids Dependency Errors: Security Groups attached to an active ALB cannot be deleted while they are "in use".
  # Without create_before_destroy, Terraform will attempt to delete the group, fail with a DependencyViolation error, 
  # and leave your infrastructure in a broken state.

  lifecycle {
    create_before_destroy = true    
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-alb-sg" }
  )
}

# Allow HTTP inbound
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow HTTP from anywhere"
  from_port         = var.alb_port
  to_port           = var.alb_port
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}

# Allow all outbound
resource "aws_vpc_security_group_egress_rule" "alb_egress" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow all outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# =========================================================================
# APPLICATION SERVER SECURITY GROUP
# =========================================================================

resource "aws_security_group" "app" {
  name_prefix = "${var.project_name}-app-sg-"   ## it is Mandatory to use name_prefix when using create_before_destroy
  description = "Security group for application servers"
  vpc_id      = var.vpc_id

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-app-sg" }
  )
}

# Allow app traffic from ALB
resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  description                  = "Allow app traffic from ALB"
  from_port                    = var.app_port
  to_port                      = var.app_port
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.alb.id
}

# Allow all outbound
resource "aws_vpc_security_group_egress_rule" "app_egress" {
  security_group_id = aws_security_group.app.id
  description       = "Allow all outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# =========================================================================
# MONGODB SECURITY GROUP
# =========================================================================

resource "aws_security_group" "mongo" {
  name_prefix = "${var.project_name}-mongo-sg-"
  description = "Security group for MongoDB ECS service"
  vpc_id      = var.vpc_id

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-mongo-sg" }
  )
}

# Allow MongoDB traffic from app containers
resource "aws_vpc_security_group_ingress_rule" "mongo_from_app" {
  security_group_id            = aws_security_group.mongo.id
  description                  = "Allow MongoDB access from API containers"
  from_port                    = 27017
  to_port                      = 27017
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.app.id
}

# Allow MongoDB containers to communicate with each other (for replica sets in future)
# resource "aws_vpc_security_group_ingress_rule" "mongo_from_mongo" {
#   security_group_id            = aws_security_group.mongo.id
#   description                  = "Allow MongoDB containers to communicate"
#   from_port                    = 27017
#   to_port                      = 27017
#   ip_protocol                  = "tcp"
#   referenced_security_group_id = aws_security_group.mongo.id
# }

# Allow all outbound
resource "aws_vpc_security_group_egress_rule" "mongo_egress" {
  security_group_id = aws_security_group.mongo.id
  description       = "Allow all outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# =========================================================================
# IAM ROLES FOR ECS
# =========================================================================

# ECS Task Execution Role - Used by ECS to pull images and write logs
resource "aws_iam_role" "ecs_execution_role" {
  name = "${var.project_name}-ecs-exec-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
        # there is attribute called "Resource" but it is not used here, can attach the arn of the resource
      }
    ]
  })

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-exec-role" }
  )
}

resource "aws_iam_role_policy_attachment" "ecs_execution_policy" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Additional policy for ECR access and CloudWatch logs
resource "aws_iam_role_policy" "ecs_execution_additional" {
  name = "${var.project_name}-ecs-exec-additional"
  role = aws_iam_role.ecs_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:CreateLogGroup"
        ]
        Resource = "*"
      }
    ]
  })
}

# ECS Task Role - Used by the running container
resource "aws_iam_role" "ecs_task_role" {
  name = "${var.project_name}-ecs-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-task-role" }
  )
}

# ECS Node Role - For EC2 instances in the ECS cluster
resource "aws_iam_role" "ecs_node_role" {
  name = "${var.project_name}-ecs-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-node-role" }
  )
}

resource "aws_iam_role_policy_attachment" "ecs_node_policy" {
  role       = aws_iam_role.ecs_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2ContainerServiceforEC2Role"
}


# No needed to attach AmazonSSMManagedInstanceCore policy for ECS optimized AMI as it already includes SSM agent.
# resource "aws_iam_role_policy_attachment" "ecs_node_ssm" {
#   role       = aws_iam_role.ecs_node_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
# }

resource "aws_iam_instance_profile" "ecs_node" {
  name = "${var.project_name}-ecs-node-profile"
  role = aws_iam_role.ecs_node_role.name

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-node-profile" }
  )
}


### what is the task of SSM?
# The SSM Agent task is a configuration for running the AWS Systems Manager (SSM) Agent 
# within a container. The SSM Agent allows me to manage and configure my instances 
# or containers using AWS Systems Manager. This task typically includes the necessary 
# settings to enable the agent to communicate with the Systems Manager service, such as 
# IAM permissions, environment variables, and network configurations.