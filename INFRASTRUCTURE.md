# Terraform ECS Infrastructure - Technical Documentation

## Overview
Production-ready modular Terraform configuration for AWS ECS infrastructure running a containerized School Management API with MongoDB database using an **EC2-only capacity provider strategy** for cost optimization and consistent performance.

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    AWS Region: ap-southeast-1 (configurable)                │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │                       VPC: 10.0.0.0/16                                 │ │
│  │                                                                        │ │
│  │  ┌─────────────────────────┐    ┌─────────────────────────┐            │ │
│  │  │    Public Subnet A      │    │    Public Subnet B      │            │ │
│  │  │    10.0.0.0/24 (AZ-A)   │    │    10.0.1.0/24 (AZ-B)   │            │ │
│  │  │                         │    │                         │            │ │
│  │  │     ┌───────────┐       │    │     ┌───────────┐       │            │ │
│  │  │     │    NAT    │       │    │     │    ALB    │       │            │ │
│  │  │     │  Gateway  │       │    │     │ (Port 80) │       │            │ │
│  │  │     └───────────┘       │    │     └───────────┘       │            │ │
│  │  └─────────────────────────┘    └─────────────────────────┘            │ │
│  │             │                             │                            │ │
│  │             │ NAT                         │ HTTP                       │ │
│  │             ↓                             ↓                            │ │
│  │  ┌─────────────────────────┐    ┌─────────────────────────┐            │ │
│  │  │   Private Subnet A      │    │   Private Subnet B      │            │ │
│  │  │   10.0.10.0/24 (AZ-A)   │    │   10.0.11.0/24 (AZ-B)   │            │ │
│  │  │                         │    │                         │          │ │
│  │  │   ┌──────────────────┐  │    │   ┌──────────────────┐  │          │ │
│  │  │   │  ECS CLUSTER     │  │    │   │  ECS CLUSTER     │  │          │ │
│  │  │   │  (EC2 Backend)   │  │    │   │  (EC2 Backend)   │  │          │ │
│  │  │   │                  │  │    │   │                  │  │          │ │
│  │  │   │ ┌──────────────┐ │  │    │   │ ┌──────────────┐ │  │          │ │
│  │  │   │ │  API Service │ │  │    │   │ │  API Service │ │  │          │ │
│  │  │   │ │  (API:3000)  │ │  │    │   │ │  (API:3000)  │ │  │          │ │
│  │  │   │ └──────────────┘ │  │    │   │ └──────────────┘ │  │          │ │
│  │  │   │                  │  │    │   │                  │  │          │ │
│  │  │   │ ┌──────────────┐ │  │    │   │                  │  │          │ │
│  │  │   │ │Mongo Service │ │  │    │   │                  │  │          │ │
│  │  │   │ │(MongoDB:27017)││  │    │   │                  │  │          │ │
│  │  │   │ └──────────────┘ │  │    │   │                  │  │          │ │
│  │  │   └──────────────────┘  │    │   └──────────────────┘  │          │ │
│  │  └─────────────────────────┘    └─────────────────────────┘          │ │
│  │                                                                        │ 
│  │  ┌───────────────────────────────────────────────────────────────────┐ │
│  │  │         Service Discovery: RVK-school-tf-ecs.local                │ │
│  │  │         MongoDB DNS: mongodb.RVK-school-tf-ecs.local:27017        │ │
│  │  └───────────────────────────────────────────────────────────────────┘ │
│  └─────────────────────────────────────────────────────────────────-──────┘ │
│                                                                             │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │              Internet Gateway (IGW)                                  │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
```

## ECS Architecture Details

This infrastructure uses an **EC2-only capacity provider strategy** with self-managed instances:

| Capacity Provider | Configuration | Benefit |
|-------------------|--------------|---------|
| **EC2 (ASG)** | t3.small instances, Auto Scaling Group | Cost-effective, consistent performance, full control |

### Services Architecture

#### API Service
- **Container**: Node.js School Management API
- **CPU**: 256 units (0.25 vCPU)
- **Memory**: 512 MB
- **Port**: 3000 (exposed via ALB)
- **Network Mode**: `awsvpc` (dedicated ENI per task)
- **Desired Count**: 1 (configurable)
- **Health Check**: HTTP GET on `/`

#### MongoDB Service
- **Container**: MongoDB database
- **CPU**: 256 units (0.25 vCPU)
- **Memory**: 400 MB
- **Port**: 27017 (internal only)
- **Network Mode**: `awsvpc`
- **Desired Count**: 1 (single instance)
- **Service Discovery**: `mongodb.RVK-school-tf-ecs.local`
- **Health Check**: mongosh ping command

### Service Communication
- **API → MongoDB**: Via AWS Cloud Map service discovery
- **Internet → API**: Via Application Load Balancer (HTTP:80)
- **MongoDB**: Not exposed externally, internal service discovery only

## Module Structure

### 1. **Networking Module** (`modules/networking/`)
Manages VPC and network infrastructure:
- VPC (10.0.0.0/16)
- Public Subnets (2 AZs): 10.0.0.0/24, 10.0.1.0/24
- Private Subnets (2 AZs): 10.0.10.0/24, 10.0.11.0/24
- Internet Gateway (IGW)
- NAT Gateway for private subnet outbound access
- Route Tables (Public & Private)
- Route Associations

**Key Resources:**
- VPC with DNS hostnames and DNS support enabled
- Internet Gateway for public subnet internet access
- Elastic IP and NAT Gateway for private subnet outbound
- 2 Public subnets (multi-AZ) with auto-assign public IP
- 2 Private subnets (multi-AZ) for ECS tasks
- Public route table (routes to IGW)
- Private route table (routes to NAT Gateway)

**Files:**
- `main.tf` - VPC, subnets, IGW, NAT, route tables
- `variables.tf` - CIDR blocks, AZ configuration
- `outputs.tf` - VPC ID, subnet IDs

### 2. **Security Module** (`modules/security/`)
Manages all security-related resources:

**Security Groups:**
- **ALB Security Group**: 
  - Inbound: HTTP (port 80) from anywhere (0.0.0.0/0)
  - Outbound: All traffic allowed
  - Lifecycle: create_before_destroy enabled
  
- **App Security Group**: 
  - Inbound: HTTP (port 3000) from ALB security group only
  - Outbound: All traffic allowed
  - Used by API ECS tasks
  
- **MongoDB Security Group**:
  - Inbound: MongoDB (port 27017) from App security group only
  - Outbound: All traffic allowed
  - Used by MongoDB ECS tasks

**IAM Roles:**
- **ECS Execution Role**: 
  - Allows ECS tasks to pull ECR images
  - Write logs to CloudWatch Logs
  - Retrieve secrets from Secrets Manager
  - Policy: AmazonECSTaskExecutionRolePolicy + custom ECR/CloudWatch
  
- **ECS Task Role**: 
  - Used by running containers for application-level AWS API calls
  - Currently minimal permissions (can be extended)
  
- **ECS Node Role**: 
  - Used by EC2 instances in the ECS cluster
  - Policy: AmazonEC2ContainerServiceforEC2Role
  - Includes SSM agent capabilities (built into ECS-optimized AMI)

**Files:**
- `main.tf` - 268 lines: Security groups, IAM roles, policies
- `variables.tf` - Port configurations
- `outputs.tf` - Security group IDs, IAM role ARNs, instance profile

### 3. **Load Balancer Module** (`modules/load_balancer/`)
Manages Application Load Balancer infrastructure:

**Resources:**
- **Application Load Balancer**:
  - Internet-facing (in public subnets)
  - HTTP/2 enabled
  - Cross-zone load balancing enabled
  - Optional deletion protection
  
- **Target Group**:
  - Target type: `ip` (required for ECS awsvpc network mode)
  - Port: 3000 (API application port)
  - Protocol: HTTP
  - Health check: Configurable path, interval, thresholds
  - Deregistration delay: Configurable (default 300s)
  
- **Listener**:
  - Port: 80 (HTTP)
  - Default action: Forward to target group

**Files:**
- `main.tf` - ALB, target group, listener configuration
- `variables.tf` - Health check settings, port configuration
- `outputs.tf` - ALB DNS name, ARN, target group ARN

### 4. **Compute Module** (`modules/compute/`)
Manages EC2 capacity provider for ECS:

**Resources:**
- **ECS-Optimized AMI**: 
  - Data source: Latest Amazon ECS-optimized Amazon Linux 2 AMI
  - Includes Docker and ECS agent pre-installed
  
- **Launch Template**:
  - Instance type: t3.small (configurable)
  - Security group: App security group
  - IAM instance profile: ECS node role
  - User data: Registers instance with ECS cluster
  - EBS volume: 30GB GP3, encrypted
  - Detailed monitoring: Optional
  - Key pair: For SSH access
  
- **Auto Scaling Group**:
  - Subnets: Private subnets (multi-AZ)
  - Capacity: 1-2 instances (configurable)
  - Health check: EC2 type
  - Instance refresh: Rolling updates with 50% min healthy
  - Scale-in protection: Configurable
  - Tags: Includes `AmazonECSManaged=true`

**Files:**
- `main.tf` - Launch template, ASG configuration
- `variables.tf` - Instance type, capacity, volume size
- `outputs.tf` - ASG name, ARN, launch template ID

### 5. **ECS Module** (`modules/ecs/`)
Core container orchestration configuration:

**Resources:**
- **ECS Cluster**:
  - Container Insights: Configurable
  - Capacity provider: EC2-only strategy
  
- **Capacity Provider**:
  - Type: EC2 Auto Scaling Group
  - Managed scaling: Enabled
  - Target capacity: 100% (configurable)
  - Managed termination protection: Configurable
  - Scaling step sizes: Min 1, Max 10000
  
- **Service Discovery**:
  - Private DNS namespace: `{project-name}.local`
  - MongoDB service: `mongodb.{project-name}.local`
  - DNS record type: A records
  - Routing policy: MULTIVALUE
  - TTL: 10 seconds
  
- **API Task Definition**:
  - Family: `{project-name}-api-task`
  - Network mode: awsvpc
  - Requires compatibilities: EC2
  - CPU: 512 units (0.5 vCPU)
  - Memory: 1024 MB
  - Container: Node.js API (256 CPU, 512 MB)
  - Port: 3000
  - Environment: MONGO_URI via service discovery
  - Health check: wget on localhost:3000
  - Logs: CloudWatch Logs with awslogs driver
  
- **MongoDB Task Definition**:
  - Family: `{project-name}-mongo-task`
  - Network mode: awsvpc
  - CPU: 256 units
  - Memory: 512 MB
  - Container: mongo:latest (256 CPU, 400 MB)
  - Port: 27017
  - Health check: mongosh ping command
  - Logs: CloudWatch Logs
  
- **API ECS Service**:
  - Desired count: 1 (configurable)
  - Load balancer integration: ALB target group
  - Service discovery: Not registered (external access via ALB)
  - Deployment: Circuit breaker enabled
  - Health check grace period: 180 seconds
  
- **MongoDB ECS Service**:
  - Desired count: 1
  - Service discovery: Registered with Cloud Map
  - No load balancer (internal only)
  - Deployment: Circuit breaker enabled
  
- **CloudWatch Log Group**:
  - Name: `/ecs/{project-name}`
  - Retention: Configurable days
  
- **CloudWatch Alarms**:
  - No running tasks alarm
  - High CPU utilization (>80%)
  - High memory utilization (>80%)

**Files:**
- `main.tf` - 434 lines: Cluster, services, tasks, monitoring
- `variables.tf` - Container images, resource limits, counts
- `outputs.tf` - Cluster info, service names, log group

### Root Configuration Files
- **main.tf**: Orchestrates all modules with proper dependencies
- **variables.tf**: 270 lines of root-level input variables with defaults
- **outputs.tf**: 78 lines of outputs including API URL, cluster info, networking

## Key Features

### 1. **Modular Design**
- Clean separation of concerns across 5 modules
- Reusable components with well-defined interfaces
- Easy to modify or extend individual modules
- Consistent tagging strategy across all resources

### 2. **High Availability**
- Multi-AZ deployment across 2 availability zones
- Auto Scaling Group distributes EC2 instances
- Load balancer distributes traffic across tasks
- NAT Gateway ensures private subnet connectivity

### 3. **Security Best Practices**
- Private subnets for all application workloads
- Security groups with least-privilege access
- IAM roles with minimal required permissions
- Encrypted EBS volumes
- No direct internet access for ECS tasks
- Service-to-service communication via security groups

### 4. **Observability**
- CloudWatch Logs integration for all containers
- Container Insights support (configurable)
- CloudWatch Alarms for critical metrics
- ALB access logs capability
- Detailed monitoring for EC2 instances (optional)

### 5. **Service Discovery**
- AWS Cloud Map for internal service communication
- Private DNS namespace for microservices
- Automatic DNS registration for MongoDB
- No hardcoded IP addresses

### 6. **Cost Optimization**
- EC2-only strategy for predictable costs
- Auto Scaling based on actual demand
- Efficient resource allocation (right-sized containers)
- GP3 volumes for better price/performance
- Configurable instance types and capacities

### 7. **Deployment Features**
- Circuit breaker for automated rollback
- Rolling updates with configurable thresholds
- Health checks at multiple levels (ALB, ECS, Container)
- Graceful task deregistration
- Force new deployment capability

## Deployment

### Prerequisites
```bash
# Install Terraform (>= 1.0)
terraform --version

# Configure AWS credentials
aws configure
# OR use environment variables:
export AWS_ACCESS_KEY_ID="your-key"
export AWS_SECRET_ACCESS_KEY="your-secret"
export AWS_DEFAULT_REGION="ap-southeast-1"

# Verify AWS access
aws sts get-caller-identity

# Ensure Docker image is available in ECR
aws ecr describe-images \
  --repository-name rvk-school-management-api \
  --region ap-southeast-1

# Optional: SSH key for EC2 access
aws ec2 describe-key-pairs --key-name rvk-server
```

### Initial Deployment
```bash
# Navigate to project directory
cd /home/rivindu/Documents/GitHub/tf-ECS

# Initialize Terraform (download providers and modules)
terraform init

# Validate configuration
terraform validate

# Plan deployment (review all changes)
terraform plan

# Apply configuration (create infrastructure)
terraform apply

# Confirm with 'yes' when prompted
```

### Expected Deployment Time
- **Total**: ~5-7 minutes
- VPC and networking: ~2 minutes
- Security groups and IAM: ~30 seconds
- Load balancer: ~2 minutes
- ECS cluster and services: ~2-3 minutes

### Output Values
After successful deployment:
```bash
Outputs:

alb_arn = "arn:aws:elasticloadbalancing:ap-southeast-1:xxxxx:loadbalancer/app/..."
alb_dns_name = "RVK-school-tf-ecs-alb-ecs-xxxxx.ap-southeast-1.elb.amazonaws.com"
api_url = "http://RVK-school-tf-ecs-alb-ecs-xxxxx.ap-southeast-1.elb.amazonaws.com"
asg_arn = "arn:aws:autoscaling:ap-southeast-1:xxxxx:autoScalingGroup:..."
asg_name = "RVK-school-tf-ecs-ecs-asg-xxxxx"
cloudwatch_log_group = "/ecs/RVK-school-tf-ecs"
ecs_cluster_arn = "arn:aws:ecs:ap-southeast-1:xxxxx:cluster/RVK-school-tf-ecs-cluster"
ecs_cluster_name = "RVK-school-tf-ecs-cluster"
ecs_service_name = "RVK-school-tf-ecs-service"
ecs_task_definition_arn = "arn:aws:ecs:ap-southeast-1:xxxxx:task-definition/..."
private_subnet_ids = ["subnet-xxxxx", "subnet-yyyyy"]
public_subnet_ids = ["subnet-zzzzz", "subnet-aaaaa"]
target_group_arn = "arn:aws:elasticloadbalancing:ap-southeast-1:xxxxx:targetgroup/..."
vpc_id = "vpc-xxxxx"
```

## Usage

### Accessing the Application

```bash
# Get the ALB URL
terraform output api_url

# Test the API
curl http://<alb-dns-name>/

# Test with verbose output
curl -v http://<alb-dns-name>/api/health
```

### ECS Cluster Management

```bash
# Set cluster name variable
CLUSTER_NAME=$(terraform output -raw ecs_cluster_name)
SERVICE_NAME=$(terraform output -raw ecs_service_name)

# List ECS clusters
aws ecs list-clusters

# Describe cluster
aws ecs describe-clusters --cluster $CLUSTER_NAME

# List services in cluster
aws ecs list-services --cluster $CLUSTER_NAME

# Describe service
aws ecs describe-services \
  --cluster $CLUSTER_NAME \
  --services $SERVICE_NAME

# View service events (last 10)
aws ecs describe-services \
  --cluster $CLUSTER_NAME \
  --services $SERVICE_NAME \
  --query 'services[0].events[0:10]'

# List running tasks
aws ecs list-tasks --cluster $CLUSTER_NAME

# List running tasks (API service only)
aws ecs list-tasks \
  --cluster $CLUSTER_NAME \
  --service-name $SERVICE_NAME

# Describe a specific task
aws ecs describe-tasks \
  --cluster $CLUSTER_NAME \
  --tasks <task-arn>

# Force new deployment (e.g., after updating image)
aws ecs update-service \
  --cluster $CLUSTER_NAME \
  --service $SERVICE_NAME \
  --force-new-deployment

# Update desired count
aws ecs update-service \
  --cluster $CLUSTER_NAME \
  --service $SERVICE_NAME \
  --desired-count 2

# Stop a specific task (for testing)
aws ecs stop-task \
  --cluster $CLUSTER_NAME \
  --task <task-arn>
```

### Viewing Logs

```bash
# Get log group name
LOG_GROUP=$(terraform output -raw cloudwatch_log_group)

# List log streams
aws logs describe-log-streams \
  --log-group-name $LOG_GROUP \
  --order-by LastEventTime \
  --descending \
  --max-items 10

# Tail logs (requires AWS CLI v2)
aws logs tail $LOG_GROUP --follow

# Tail logs for specific stream prefix
aws logs tail $LOG_GROUP --follow --filter-pattern "api"

# Get specific log stream events
aws logs get-log-events \
  --log-group-name $LOG_GROUP \
  --log-stream-name <stream-name> \
  --limit 100

# Filter logs by pattern
aws logs filter-log-events \
  --log-group-name $LOG_GROUP \
  --filter-pattern "ERROR" \
  --start-time $(date -u -d '1 hour ago' +%s)000
```

### EC2 Instance Management

```bash
# List ECS container instances
aws ecs list-container-instances --cluster $CLUSTER_NAME

# Get EC2 instance IDs from ASG
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names $(terraform output -raw asg_name) \
  --query 'AutoScalingGroups[0].Instances[*].InstanceId'

# Connect to EC2 instance via SSM (no SSH key needed)
aws ssm start-session --target <instance-id>

# SSH into EC2 instance (if key is configured)
# First, get the private IP
aws ec2 describe-instances \
  --instance-ids <instance-id> \
  --query 'Reservations[0].Instances[0].PrivateIpAddress'

# View Docker containers on EC2 instance (via SSM)
aws ssm start-session --target <instance-id>
# Then run: docker ps

# Scale ASG manually
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name $(terraform output -raw asg_name) \
  --desired-capacity 2
```

### Load Balancer Management

```bash
# Get target group ARN
TG_ARN=$(terraform output -raw target_group_arn)

# Check target health
aws elbv2 describe-target-health --target-group-arn $TG_ARN

# Describe load balancer
aws elbv2 describe-load-balancers \
  --load-balancer-arns $(terraform output -raw alb_arn)

# Get ALB metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApplicationELB \
  --metric-name TargetResponseTime \
  --dimensions Name=LoadBalancer,Value=<alb-name> \
  --start-time $(date -u -d '1 hour ago' --iso-8601=seconds) \
  --end-time $(date -u --iso-8601=seconds) \
  --period 300 \
  --statistics Average
```

### Monitoring and Debugging

```bash
# View CloudWatch alarms
aws cloudwatch describe-alarms \
  --alarm-name-prefix "RVK-school-tf-ecs"

# Get ECS metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=$SERVICE_NAME Name=ClusterName,Value=$CLUSTER_NAME \
  --start-time $(date -u -d '1 hour ago' --iso-8601=seconds) \
  --end-time $(date -u --iso-8601=seconds) \
  --period 300 \
  --statistics Average,Maximum

# Check service discovery
aws servicediscovery list-services \
  --filters Name=NAMESPACE_ID,Values=<namespace-id>

# Resolve service via DNS (from within VPC)
dig mongodb.RVK-school-tf-ecs.local
```

## Configuration Variables

### Essential Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `project_name` | string | `RVK-school-tf-ecs` | Project identifier for resource naming |
| `environment` | string | `prod` | Environment name (dev, staging, prod) |
| `aws_region` | string | `us-east-1` | AWS region for deployment |

### Networking Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `vpc_cidr` | string | `10.0.0.0/16` | VPC CIDR block |
| `public_subnet_a_cidr` | string | `10.0.0.0/24` | Public subnet A CIDR |
| `public_subnet_b_cidr` | string | `10.0.1.0/24` | Public subnet B CIDR |
| `private_subnet_a_cidr` | string | `10.0.10.0/24` | Private subnet A CIDR |
| `private_subnet_b_cidr` | string | `10.0.11.0/24` | Private subnet B CIDR |
| `availability_zone_a` | string | `us-east-1a` | First availability zone |
| `availability_zone_b` | string | `us-east-1b` | Second availability zone |

### Compute Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `ecs_instance_type` | string | `t3.small` | EC2 instance type for ECS nodes |
| `ecs_desired_capacity` | number | `1` | Desired number of EC2 instances |
| `ecs_min_size` | number | `1` | Minimum EC2 instances |
| `ecs_max_size` | number | `2` | Maximum EC2 instances |
| `ecs_volume_size` | number | `30` | EBS volume size in GB |
| `key_name` | string | `rvk-server` | SSH key pair name |

### ECS Service Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `task_cpu` | string | `512` | Total task CPU (0.5 vCPU) |
| `task_memory` | string | `1024` | Total task memory in MB |
| `api_container_cpu` | number | `256` | API container CPU units |
| `api_container_memory` | number | `512` | API container memory MB |
| `api_container_image` | string | `<ecr-url>/api:latest` | Docker image for API |
| `mongo_container_cpu` | number | `256` | MongoDB container CPU |
| `mongo_container_memory` | number | `400` | MongoDB container memory |
| `ecs_service_desired_count` | number | `1` | Desired number of API tasks |
| `mongo_desired_count` | number | `1` | Desired number of MongoDB tasks |

### Customization Example

Create `terraform.tfvars`:
```hcl
# Custom configuration
project_name = "my-app"
environment  = "production"
aws_region   = "us-west-2"

# Larger instances for production
ecs_instance_type    = "t3.medium"
ecs_desired_capacity = 2
ecs_min_size         = 2
ecs_max_size         = 4

# More resources per task
task_cpu             = "1024"  # 1 vCPU
task_memory          = "2048"  # 2 GB
api_container_memory = 1024

# Scale services
ecs_service_desired_count = 3

# Custom Docker image
api_container_image = "123456789.dkr.ecr.us-west-2.amazonaws.com/my-api:v2.0"
```

## Updating the Infrastructure

### Update Application Code

```bash
# 1. Build and push new Docker image
docker build -t my-api:v2.0 .
docker tag my-api:v2.0 <ecr-url>/my-api:v2.0
aws ecr get-login-password --region ap-southeast-1 | \
  docker login --username AWS --password-stdin <ecr-url>
docker push <ecr-url>/my-api:v2.0

# 2. Update Terraform variable (edit terraform.tfvars or variables.tf)
# api_container_image = "<ecr-url>/my-api:v2.0"

# 3. Apply changes
terraform apply -var='api_container_image=<ecr-url>/my-api:v2.0'

# ECS will automatically perform rolling update
```

### Scale Services

```bash
# Via Terraform
terraform apply -var='ecs_service_desired_count=3'

# Via AWS CLI (immediate)
aws ecs update-service \
  --cluster $(terraform output -raw ecs_cluster_name) \
  --service $(terraform output -raw ecs_service_name) \
  --desired-count 3
```

### Modify Infrastructure

```bash
# Make changes to .tf files
# Then apply
terraform plan
terraform apply
```

## Destroying Infrastructure

### Complete Teardown

```bash
# Destroy all resources
terraform destroy

# Or with auto-approve (careful!)
terraform destroy -auto-approve
```

### Partial Destroy

```bash
# Destroy specific resources
terraform destroy -target=module.ecs
terraform destroy -target=module.compute

# Note: Dependencies may prevent partial destruction
```

### Pre-Destruction Checklist

1. **Backup Important Data**:
   ```bash
   # If you have persistent data in MongoDB
   # Backup before destroying
   ```

2. **Stop Tasks Gracefully**:
   ```bash
   aws ecs update-service \
     --cluster $(terraform output -raw ecs_cluster_name) \
     --service $(terraform output -raw ecs_service_name) \
     --desired-count 0
   ```

3. **Review Resources**:
   ```bash
   terraform plan -destroy
   ```

### Common Destroy Issues

**Issue**: Security groups cannot be deleted (dependency violation)
```bash
# Solution: Wait 1-2 minutes and retry
terraform destroy
```

**Issue**: Load balancer takes time to delete
```bash
# This is normal - ALB deletion takes ~3-5 minutes
# Terraform will wait automatically
```

## Troubleshooting

### Tasks Not Starting

**Symptoms**: ECS service shows 0 running tasks

**Checks**:
```bash
# 1. Check service events
aws ecs describe-services \
  --cluster $(terraform output -raw ecs_cluster_name) \
  --services $(terraform output -raw ecs_service_name) \
  --query 'services[0].events[0:5]'

# 2. Check task stopped reason
aws ecs list-tasks \
  --cluster $(terraform output -raw ecs_cluster_name) \
  --desired-status STOPPED \
  --max-items 5

# 3. Check CloudWatch logs
aws logs tail $(terraform output -raw cloudwatch_log_group) --since 10m
```

**Common Causes**:
- Image pull errors (ECR permissions, wrong image name)
- Insufficient EC2 capacity
- Container health check failures
- Port conflicts
- Security group blocking traffic

### 502 Bad Gateway from ALB

**Symptoms**: ALB returns 502 errors

**Checks**:
```bash
# 1. Check target health
aws elbv2 describe-target-health \
  --target-group-arn $(terraform output -raw target_group_arn)

# 2. Check if tasks are registered
aws ecs describe-services \
  --cluster $(terraform output -raw ecs_cluster_name) \
  --services $(terraform output -raw ecs_service_name) \
  --query 'services[0].loadBalancers'
```

**Solutions**:
- Wait 2-3 minutes for tasks to become healthy
- Verify application listens on port 3000
- Check security group allows ALB → App traffic
- Verify health check path exists

### Container Health Check Failures

**Symptoms**: Tasks keep restarting

**Checks**:
```bash
# View task details
aws ecs describe-tasks \
  --cluster $(terraform output -raw ecs_cluster_name) \
  --tasks $(aws ecs list-tasks --cluster $(terraform output -raw ecs_cluster_name) --query 'taskArns[0]' --output text)

# Check container logs
aws logs tail $(terraform output -raw cloudwatch_log_group) --follow
```

**Solutions**:
- Increase `startPeriod` in health check (currently 120s for API)
- Verify application starts within grace period
- Check application logs for startup errors
- Verify health check command is correct

### Cannot Pull ECR Images

**Symptoms**: Tasks fail with "CannotPullContainerError"

**Checks**:
```bash
# 1. Verify image exists
aws ecr describe-images \
  --repository-name rvk-school-management-api \
  --region ap-southeast-1

# 2. Check IAM execution role permissions
aws iam get-role-policy \
  --role-name RVK-school-tf-ecs-ecs-exec-role \
  --policy-name RVK-school-tf-ecs-ecs-exec-additional

# 3. Check NAT Gateway (for private subnets)
aws ec2 describe-nat-gateways \
  --filter "Name=vpc-id,Values=$(terraform output -raw vpc_id)"
```

**Solutions**:
- Verify ECR image URI is correct in variables
- Ensure NAT Gateway is running (costs money!)
- Check execution role has ECR permissions
- Verify region matches in image URI

### High Costs

**Symptoms**: Unexpected AWS bill

**Check Costs**:
```bash
# View current resources
terraform state list

# Check running instances
aws ec2 describe-instances \
  --filters "Name=tag:Project,Values=RVK-school-tf-ecs" \
  --query 'Reservations[*].Instances[*].[InstanceId,InstanceType,State.Name]'

# Check NAT Gateway usage
aws ec2 describe-nat-gateways \
  --filter "Name=tag:Project,Values=RVK-school-tf-ecs"
```

**Cost Factors**:
- **NAT Gateway**: ~$32/month + data transfer (~$0.045/GB)
- **EC2 Instances**: t3.small = ~$15/month each
- **ALB**: ~$16/month + LCU charges
- **Data Transfer**: Varies by usage
- **CloudWatch Logs**: Varies by log volume

**Cost Reduction**:
```bash
# Reduce to single AZ (development only)
# Edit terraform.tfvars:
ecs_desired_capacity = 1
ecs_min_size = 1

# Use smaller instances
ecs_instance_type = "t3.micro"

# Consider using a single NAT Gateway (both AZs route through one)
```

### Service Discovery Not Working

**Symptoms**: API cannot connect to MongoDB

**Checks**:
```bash
# 1. Check service discovery namespace
aws servicediscovery list-namespaces

# 2. Check MongoDB service registration
aws servicediscovery list-services

# 3. Verify DNS from within a task (via SSM to EC2)
aws ssm start-session --target <instance-id>
# Then: docker exec <container-id> nslookup mongodb.RVK-school-tf-ecs.local
```

**Solutions**:
- Verify MongoDB service is running
- Check security group allows API → MongoDB (port 27017)
- Verify MONGO_URI environment variable is correct
- Ensure both services are in same VPC

### Auto Scaling Not Working

**Symptoms**: EC2 instances not scaling up/down

**Checks**:
```bash
# Check capacity provider status
aws ecs describe-capacity-providers \
  --capacity-providers $(terraform output -raw asg_name)-provider

# Check ASG metrics
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names $(terraform output -raw asg_name)

# Check scaling activities
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name $(terraform output -raw asg_name) \
  --max-records 10
```

**Solutions**:
- Verify managed scaling is enabled
- Check target capacity settings
- Ensure tasks have been placed
- Review CloudWatch alarms

## Performance Optimization

### Container Resource Optimization

```hcl
# Production workload
task_cpu             = "1024"  # 1 vCPU
task_memory          = "2048"  # 2 GB
api_container_cpu    = 768
api_container_memory = 1536
```

### Instance Right-Sizing

```hcl
# Development
ecs_instance_type = "t3.micro"   # 2 vCPU, 1 GB RAM

# Production
ecs_instance_type = "t3.medium"  # 2 vCPU, 4 GB RAM
# OR
ecs_instance_type = "c6i.large"  # 2 vCPU, 4 GB RAM (compute optimized)
```

### Log Retention

```hcl
# In ECS module variables
log_retention_days = 7    # Development
log_retention_days = 30   # Production
log_retention_days = 90   # Compliance
```

## Security Considerations

### Network Security
- ✅ All application workloads in private subnets
- ✅ No public IP addresses on ECS tasks
- ✅ Security groups follow least-privilege
- ✅ Encrypted EBS volumes
- ⚠️ Consider adding VPC Flow Logs
- ⚠️ Consider adding ALB access logging

### IAM Security
- ✅ Separate execution and task roles
- ✅ Minimal permissions on all roles
- ⚠️ Consider using IAM policy boundaries
- ⚠️ Regularly audit IAM permissions

### Application Security
- ⚠️ Use HTTPS (add ACM certificate and HTTPS listener)
- ⚠️ Use AWS Secrets Manager for sensitive data
- ⚠️ Enable CloudTrail for audit logging
- ⚠️ Consider adding WAF for ALB

### Recommended Enhancements

```hcl
# Add HTTPS support
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS-1-2-2017-01"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main.arn
  }
}

# Redirect HTTP to HTTPS
resource "aws_lb_listener" "http_redirect" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}
```

## Maintenance

### Regular Tasks

**Weekly**:
- Review CloudWatch dashboards
- Check for security updates to ECS-optimized AMI
- Review CloudWatch Logs for errors

**Monthly**:
- Update container images
- Review and optimize costs
- Check for Terraform provider updates

**Quarterly**:
- Security audit
- Disaster recovery test
- Performance review

### Backup Strategy

**MongoDB Data**:
- Currently ephemeral (container storage)
- Consider adding EFS or EBS volumes
- Implement automated backups

**Infrastructure**:
- Terraform state: Use S3 backend with versioning
- Configuration: Git repository

## Support and Resources

### AWS Documentation
- [ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [ECS Best Practices](https://docs.aws.amazon.com/AmazonECS/latest/bestpracticesguide/)
- [VPC Documentation](https://docs.aws.amazon.com/vpc/)

### Terraform Documentation
- [AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [ECS Resources](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service)

### Project Information
- **Created**: 2024
- **Last Updated**: January 4, 2026
- **Terraform Version**: >= 1.0
- **AWS Provider Version**: ~> 5.0
- **Status**: ✅ Production Ready

---

**For main README and quick start guide, see [README.md](README.md)**
