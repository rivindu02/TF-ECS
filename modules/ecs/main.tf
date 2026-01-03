# =========================================================================
# ECS MODULE - MAIN.TF
# =========================================================================
# This module manages AWS ECS resources:
# - ECS Cluster
# - Capacity Providers (Fargate + EC2)
# - Task Definitions
# - ECS Services

# =========================================================================
# ECS CLUSTER
# =========================================================================

resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = var.enable_container_insights ? "enabled" : "disabled"
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-cluster" }
  )
}

# =========================================================================
# CAPACITY PROVIDERS
# =========================================================================

resource "aws_ecs_capacity_provider" "asg_provider" {
  name = "${var.project_name}-asg-provider"

  auto_scaling_group_provider {
    auto_scaling_group_arn         = var.asg_arn
    managed_termination_protection = var.enable_managed_termination_protection ? "ENABLED" : "DISABLED"

    # Configures the managed scaling settings for the ECS service.
    # Managed scaling allows ECS to automatically adjust the desired count
    # of tasks in the service based on the scaling policies defined.
    # This helps optimize resource utilization and cost efficiency.
    # You can specify parameters such as the maximum and minimum scaling limits,
    # and the target capacity for scaling.
    managed_scaling {   
      status                    = "ENABLED"
      target_capacity           = var.target_capacity
      minimum_scaling_step_size = var.min_scaling_step_size 
      maximum_scaling_step_size = var.max_scaling_step_size
    }
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-capacity-provider" }
  )
}

resource "aws_ecs_cluster_capacity_providers" "hybrid" {
  cluster_name = aws_ecs_cluster.main.name

  # Only use self-managed EC2 capacity provider
  capacity_providers = [
    aws_ecs_capacity_provider.asg_provider.name
  ]

  default_capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.asg_provider.name
    weight            = 1
    base              = 1
  }
}

# =========================================================================
# SERVICE DISCOVERY NAMESPACE
# =========================================================================

# Creates a private DNS namespace within AWS Cloud Map for service discovery.
# This resource is used to define a logical grouping of services that can be
# discovered using DNS within a VPC. It is typically used in microservices
# architectures to enable service-to-service communication.
#
# Arguments:
# - name (Required): The name of the private DNS namespace.
# - description (Optional): A description for the namespace.
# - vpc (Required): The ID of the VPC to associate with the namespace.
#
# Attributes:
# - id: The unique identifier for the private DNS namespace.
# - arn: The Amazon Resource Name (ARN) of the private DNS namespace.
# - hosted_zone: The ID of the Route 53 hosted zone created for the namespace.
#
# Example Use Case:
# This resource is commonly used in ECS or EKS environments to enable
# service discovery for tasks or pods running within the same VPC.
resource "aws_service_discovery_private_dns_namespace" "main" {
  name        = "${var.project_name}.local"
  description = "Private DNS namespace for ECS service discovery"
  vpc         = var.vpc_id

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-service-discovery" }
  )
}


# =========================================================================
# MONGODB TASK DEFINITION
# =========================================================================

resource "aws_ecs_task_definition" "mongo_task" {
  family                   = "${var.project_name}-mongo-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = var.mongo_task_cpu
  memory                   = var.mongo_task_memory
  execution_role_arn       = var.ecs_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  container_definitions = jsonencode([
    {
      name      = var.mongo_container_name
      image     = var.mongo_container_image
      essential = true
      cpu       = var.mongo_container_cpu
      memory    = var.mongo_container_memory

      portMappings = [
        {
          containerPort = 27017
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs_logs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "mongo"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "mongosh --eval 'db.runCommand(\"ping\").ok' --quiet || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }

      mountPoints = []
    }
  ])

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-mongo-task-definition" }
  )
}


# =========================================================================
# API TASK DEFINITION
# =========================================================================

resource "aws_ecs_task_definition" "api_task" {
  family                   = "${var.project_name}-api-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]    #FARGATE,EC2,EXTERNAL
  cpu                      = var.task_cpu
  memory                   = var.task_memory
  execution_role_arn       = var.ecs_execution_role_arn
  task_role_arn            = var.ecs_task_role_arn

  container_definitions = jsonencode([
    {
      name      = var.api_container_name
      image     = var.api_container_image
      essential = true
      cpu       = var.api_container_cpu
      memory    = var.api_container_memory

      portMappings = [
        {
          containerPort = var.app_port
          protocol      = "tcp"
          hostPort      = var.app_port
        }
      ]

      environment = var.api_environment_variables

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs_logs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "api"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "wget --no-verbose --tries=1 --spider http://localhost:${var.app_port}/ || exit 1"]
        interval    = 30
        timeout     = 10
        retries     = 5
        startPeriod = 120
      }
    }
  ])

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-api-task-definition" }
  )
}

# =========================================================================
# CLOUDWATCH LOG GROUP
# =========================================================================

resource "aws_cloudwatch_log_group" "ecs_logs" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = var.log_retention_days

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-logs" }
  )
}

# =========================================================================
# MONGODB SERVICE
# =========================================================================

resource "aws_ecs_service" "mongo_service" {
  name            = "${var.project_name}-mongo-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.mongo_task.arn
  desired_count   = var.mongo_desired_count

  # Use EC2 capacity provider only
  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.asg_provider.name
    weight            = 1
    base              = 0
  }

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.mongo_security_group_id]
    assign_public_ip = false
  }

  service_registries {
    registry_arn = aws_service_discovery_service.mongo.arn
  }

  deployment_maximum_percent         = 100
  deployment_minimum_healthy_percent = 0

  deployment_circuit_breaker {
    enable   = true
    rollback = false
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-mongo-service" }
  )

  depends_on = [aws_ecs_cluster_capacity_providers.hybrid]
}

# =========================================================================
# API SERVICE
# =========================================================================

resource "aws_ecs_service" "api_service" {
  name            = "${var.project_name}-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.api_task.arn
  desired_count   = var.desired_count

  # Use EC2 capacity provider only
  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.asg_provider.name
    weight            = 1
    base              = 1
  }

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.app_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = var.api_container_name
    container_port   = var.app_port
  }

  deployment_maximum_percent         = var.deployment_maximum_percent
  deployment_minimum_healthy_percent = var.deployment_minimum_healthy_percent

  deployment_circuit_breaker {
    enable   = true
    rollback = false
  }

  # Ensure service health is monitored
  health_check_grace_period_seconds = 180

  # Ensure new deployments can be triggered
  force_new_deployment = false

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-service" }
  )

  depends_on = [
    aws_ecs_cluster_capacity_providers.hybrid,
    aws_ecs_service.mongo_service
  ]
}

# =========================================================================
# SERVICE DISCOVERY FOR MONGODB
# =========================================================================

resource "aws_service_discovery_service" "mongo" {
  name = "mongodb"

  dns_config {
    namespace_id = aws_service_discovery_private_dns_namespace.main.id

    dns_records {
      ttl  = 10
      type = "A"
    }

    routing_policy = "MULTIVALUE"
  }

  health_check_custom_config {
    failure_threshold = 1
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-mongo-discovery" }
  )
}

# =========================================================================
# CLOUDWATCH ALARMS FOR SERVICE MONITORING
# =========================================================================

# Alarm for when no tasks are running
resource "aws_cloudwatch_metric_alarm" "ecs_service_no_running_tasks" {
  alarm_name          = "${var.project_name}-no-running-tasks"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "RunningTaskCount"
  namespace           = "ECS/ContainerInsights"
  period              = "60"
  statistic           = "Average"
  threshold           = "1"
  alarm_description   = "Alert when no ECS tasks are running"
  treat_missing_data  = "breaching"

  dimensions = {
    ServiceName = aws_ecs_service.api_service.name
    ClusterName = aws_ecs_cluster.main.name
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-no-tasks-alarm" }
  )
}

# Alarm for high CPU usage
resource "aws_cloudwatch_metric_alarm" "ecs_service_cpu_high" {
  alarm_name          = "${var.project_name}-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = "300"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "Alert when ECS service CPU is high"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ServiceName = aws_ecs_service.api_service.name
    ClusterName = aws_ecs_cluster.main.name
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-cpu-alarm" }
  )
}

# Alarm for high memory usage
resource "aws_cloudwatch_metric_alarm" "ecs_service_memory_high" {
  alarm_name          = "${var.project_name}-high-memory"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = "300"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "Alert when ECS service memory is high"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ServiceName = aws_ecs_service.api_service.name
    ClusterName = aws_ecs_cluster.main.name
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-memory-alarm" }
  )
}
