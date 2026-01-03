# =========================================================================
# COMPUTE MODULE - MAIN.TF
# =========================================================================
# This module manages ECS infrastructure:
# - ECS-optimized EC2 instances via Auto Scaling Group
# - Launch Template for ECS nodes


# ECS-Optimized AMI
data "aws_ami" "ecs_optimized" {    ## here used 'data' because it fetches existing information without creating new resources
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["amzn2-ami-ecs-hvm-*-x86_64-ebs"]
  }
}

# =========================================================================
# ECS EC2 LAUNCH TEMPLATE
# =========================================================================

resource "aws_launch_template" "ecs_nodes" {
  name_prefix   = "${var.project_name}-ecs-lt-"
  image_id      = coalesce(var.ecs_ami_id, data.aws_ami.ecs_optimized.id) #coalesce takes any number of arguments and returns the first one that isn't null or an empty string.
  instance_type = var.ecs_instance_type

  iam_instance_profile {
    name = var.ecs_instance_profile_name
  }

  key_name = var.key_name

  vpc_security_group_ids = [var.app_sg_id]

  # User data to register instance with ECS cluster
  user_data = base64encode(<<-EOF
              #!/bin/bash
              echo ECS_CLUSTER=${var.ecs_cluster_name} >> /etc/ecs/ecs.config
              EOF
  # The SSM Agent task is a configuration for running the AWS Systems Manager (SSM) Agent 
  # within a container. The SSM Agent allows me to manage and configure your instances 
  # or containers using AWS Systems Manager. This task typically includes the necessary 
  # settings to enable the agent to communicate with the Systems Manager service, such as 
  # IAM permissions, environment variables, and network configurations.
  )

  monitoring {
    enabled = var.enable_detailed_monitoring
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = var.ecs_volume_size
      volume_type           = "gp3"
      delete_on_termination = true
      encrypted             = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(
      var.tags,
      { 
        Name = "${var.project_name}-ecs-node"
        AmazonECSManaged = "true"
      }
    )
  }

  tag_specifications {
    resource_type = "volume"
    tags = merge(
      var.tags,
      { Name = "${var.project_name}-ecs-node-volume" }
    )
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    var.tags,
    { Name = "${var.project_name}-ecs-launch-template" }
  )
}

# =========================================================================
# AUTO SCALING GROUP FOR ECS
# =========================================================================

resource "aws_autoscaling_group" "ecs_asg" {
  name_prefix         = "${var.project_name}-ecs-asg-"
  vpc_zone_identifier = var.private_subnet_ids
  desired_capacity    = var.ecs_desired_capacity
  max_size            = var.ecs_max_size
  min_size            = var.ecs_min_size

  launch_template {
    id      = aws_launch_template.ecs_nodes.id
    version = "$Latest"
  }

  # Protect instances from scale-in when running tasks
  protect_from_scale_in = var.protect_from_scale_in

  health_check_type         = "EC2"
  health_check_grace_period = var.health_check_grace_period

  # Instance refresh for rolling updates
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-ecs-node"
    propagate_at_launch = true
  }

  tag {
    key                 = "AmazonECSManaged"
    value               = "true"
    propagate_at_launch = true
  }

  dynamic "tag" {
    for_each = var.tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes        = [desired_capacity]
  }
}

# =========================================================================
