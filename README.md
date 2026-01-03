# AWS ECS Terraform Infrastructure

> Production-ready, modular Terraform configuration for deploying containerized applications on AWS ECS with a hybrid Fargate + EC2 capacity provider strategy.

[![Terraform](https://img.shields.io/badge/Terraform-%235835CC.svg?style=flat&logo=terraform&logoColor=white)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-%23FF9900.svg?style=flat&logo=amazon-aws&logoColor=white)](https://aws.amazon.com/)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Features](#features)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Module Structure](#module-structure)
- [Configuration](#configuration)
- [Deployment](#deployment)
- [Outputs](#outputs)
- [Cost Optimization](#cost-optimization)
- [Security](#security)
- [Monitoring](#monitoring)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)

## 🎯 Overview

This infrastructure-as-code project provides a production-grade AWS ECS setup with:

- **Multi-AZ deployment** for high availability
- **Hybrid capacity providers** (Fargate, Fargate Spot, and EC2) for cost optimization
- **Application Load Balancer** for traffic distribution
- **Private networking** with NAT Gateway for secure deployments
- **Auto-scaling** for both containers and EC2 instances
- **Modular design** for easy customization and maintenance

### Use Cases

- Microservices architectures
- Containerized web applications
- API backends with database sidecars
- Development, staging, and production environments

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    AWS Region (ap-southeast-1)                  │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌────────────────── VPC (10.0.0.0/16) ──────────────────────┐ │
│  │                                                             │ │
│  │  ┌─────────────────┐        ┌─────────────────┐           │ │
│  │  │  Public Subnet  │        │  Public Subnet  │           │ │
│  │  │  AZ-A           │        │  AZ-B           │           │ │
│  │  │                 │        │                 │           │ │
│  │  │  ┌───────────┐  │        │  ┌───────────┐ │           │ │
│  │  │  │    NAT    │  │        │  │    ALB    │ │           │ │
│  │  │  │  Gateway  │  │        │  │ (Port 80) │ │           │ │
│  │  │  └───────────┘  │        │  └───────────┘ │           │ │
│  │  └─────────────────┘        └─────────────────┘           │ │
│  │          │                          │                      │ │
│  │          │ NAT                      │ HTTP                 │ │
│  │          ↓                          ↓                      │ │
│  │  ┌─────────────────┐        ┌─────────────────┐           │ │
│  │  │ Private Subnet  │        │ Private Subnet  │           │ │
│  │  │  AZ-A           │        │  AZ-B           │           │ │
│  │  │                 │        │                 │           │ │
│  │  │  ┌───────────┐  │        │  ┌───────────┐ │           │ │
│  │  │  │    ECS    │  │        │  │    ECS    │ │           │ │
│  │  │  │  Cluster  │  │        │  │  Cluster  │ │           │ │
│  │  │  │  (Tasks)  │  │        │  │  (Tasks)  │ │           │ │
│  │  │  └───────────┘  │        │  └───────────┘ │           │ │
│  │  └─────────────────┘        └─────────────────┘           │ │
│  └─────────────────────────────────────────────────────────┘ │
│                                                                │
│  ┌──────────────────────────────────────────────────────────┐ │
│  │              Internet Gateway (IGW)                      │ │
│  └──────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
```

### Component Breakdown

| Component | Description | High Availability |
|-----------|-------------|-------------------|
| **VPC** | Isolated network environment (10.0.0.0/16) | Multi-AZ |
| **Public Subnets** | Internet-facing resources (ALB, NAT) | 2 AZs |
| **Private Subnets** | ECS tasks in isolated network | 2 AZs |
| **Application Load Balancer** | Distributes traffic to ECS tasks | Multi-AZ |
| **ECS Cluster** | Container orchestration | Multi-AZ |
| **Auto Scaling Group** | EC2 capacity provider | Multi-AZ |
| **NAT Gateway** | Outbound internet for private subnets | Single AZ |

## ✨ Features

### Infrastructure Features

- ✅ **Modular Architecture**: Separated into networking, security, compute, ECS, and load balancer modules
- ✅ **High Availability**: Multi-AZ deployment across 2 availability zones
- ✅ **Security**: Private subnets for application, security groups with least privilege
- ✅ **Scalability**: Auto-scaling for both ECS services and EC2 instances
- ✅ **Cost Optimization**: Hybrid capacity with Fargate Spot support
- ✅ **Network Isolation**: VPC with public/private subnet separation
- ✅ **Load Balancing**: Application Load Balancer with health checks

### ECS Features

- **Hybrid Capacity Providers**:
  - `FARGATE`: Serverless baseline capacity
  - `FARGATE_SPOT`: Cost-optimized (up to 70% savings)
  - `EC2 (ASG)`: Self-managed instances for consistent workloads

- **Task Configuration**:
  - API Container: Node.js application (256 CPU, 512 MB)
  - MongoDB Container: Database sidecar (256 CPU, 400 MB)
  - Network Mode: `awsvpc` (each task gets its own ENI)

## 📦 Prerequisites

Before you begin, ensure you have the following installed:

- [Terraform](https://www.terraform.io/downloads) >= 1.0
- [AWS CLI](https://aws.amazon.com/cli/) configured with appropriate credentials
- AWS Account with permissions to create:
  - VPC, Subnets, Route Tables
  - Security Groups
  - IAM Roles and Policies
  - ECS Clusters, Services, and Task Definitions
  - Application Load Balancers
  - Auto Scaling Groups
  - EC2 Instances

### AWS Credentials

Configure your AWS credentials using one of these methods:

```bash
# Option 1: AWS CLI
aws configure

# Option 2: Environment variables
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="ap-southeast-1"

# Option 3: AWS Profile
export AWS_PROFILE="your-profile-name"
```

## 🚀 Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/tf-ECS.git
cd tf-ECS
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Review and Customize Variables

Edit `variables.tf` or create a `terraform.tfvars` file:

```hcl
# terraform.tfvars
aws_region   = "ap-southeast-1"
project_name = "my-app"
environment  = "prod"

# Networking
vpc_cidr               = "10.0.0.0/16"
public_subnet_a_cidr   = "10.0.0.0/24"
public_subnet_b_cidr   = "10.0.1.0/24"
private_subnet_a_cidr  = "10.0.10.0/24"
private_subnet_b_cidr  = "10.0.11.0/24"

# ECS Configuration
docker_image         = "your-dockerhub-username/your-image:tag"
app_port            = 3000
desired_count       = 2
min_capacity        = 1
max_capacity        = 10
```

### 4. Plan the Deployment

```bash
terraform plan
```

### 5. Deploy the Infrastructure

```bash
terraform apply
```

Type `yes` when prompted to confirm.

### 6. Access Your Application

After deployment, get the ALB DNS name:

```bash
terraform output alb_dns_name
```

Access your application at: `http://<alb-dns-name>`

## 📂 Module Structure

```
.
├── main.tf                    # Root module - orchestrates all modules
├── variables.tf               # Input variables
├── outputs.tf                 # Output values
├── modules/
│   ├── networking/            # VPC, Subnets, IGW, NAT, Route Tables
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── security/              # Security Groups, IAM Roles
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── load_balancer/         # ALB, Target Groups, Listeners
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── compute/               # Auto Scaling Group, Launch Template, Capacity Provider
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── ecs/                   # ECS Cluster, Service, Task Definition
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── postman_collection.json    # API testing collection
```

### Module Descriptions

#### 1. Networking Module

Manages all network infrastructure:
- VPC with configurable CIDR block
- Public subnets (2 AZs) for internet-facing resources
- Private subnets (2 AZs) for application workloads
- Internet Gateway for public subnet internet access
- NAT Gateway for private subnet outbound access
- Route tables and associations

#### 2. Security Module

Handles security and access control:
- **ALB Security Group**: HTTP (80) from internet
- **App Security Group**: Traffic from ALB, all outbound
- **ECS Execution Role**: Pull images, write logs
- **ECS Task Role**: Application-level permissions
- **ECS Node Role**: EC2 instance permissions

#### 3. Load Balancer Module

Application Load Balancer setup:
- Internet-facing ALB in public subnets
- Target group with health checks
- HTTP listener on port 80
- Health check configuration for ECS tasks

#### 4. Compute Module

EC2-based capacity provider:
- Auto Scaling Group with launch template
- ECS-optimized AMI
- Configurable instance type (default: t3.micro)
- Scaling policies based on ECS metrics
- Managed scaling for cost optimization

#### 5. ECS Module

Container orchestration:
- ECS Cluster with hybrid capacity providers
- Task definition with multi-container support
- ECS Service with deployment configuration
- Auto-scaling based on CPU/memory
- Integration with ALB target group

## ⚙️ Configuration

### Key Variables

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `aws_region` | AWS region for deployment | `us-east-1` | No |
| `project_name` | Project identifier | `RVK-school-tf-ecs` | No |
| `environment` | Environment name | `prod` | No |
| `vpc_cidr` | VPC CIDR block | `10.0.0.0/16` | No |
| `docker_image` | Docker image for ECS task | - | Yes |
| `app_port` | Application port | `3000` | No |
| `desired_count` | Desired number of tasks | `2` | No |
| `instance_type` | EC2 instance type | `t3.micro` | No |

### Environment-Specific Configuration

Create separate `.tfvars` files for each environment:

```bash
# Development
terraform apply -var-file="environments/dev.tfvars"

# Staging
terraform apply -var-file="environments/staging.tfvars"

# Production
terraform apply -var-file="environments/prod.tfvars"
```

## 🔄 Deployment

### Standard Deployment

```bash
# Initialize
terraform init

# Plan
terraform plan -out=tfplan

# Apply
terraform apply tfplan
```

### Update Application

To update just the Docker image:

```bash
# Update the docker_image variable
terraform apply -var="docker_image=your-repo/image:new-tag"
```

### Destroy Infrastructure

```bash
terraform destroy
```

⚠️ **Warning**: This will delete all resources. Ensure you have backups if needed.

## 📊 Outputs

After successful deployment, Terraform outputs:

| Output | Description |
|--------|-------------|
| `alb_dns_name` | Load Balancer URL to access your application |
| `ecs_cluster_name` | Name of the ECS cluster |
| `ecs_service_name` | Name of the ECS service |
| `vpc_id` | VPC ID |
| `private_subnet_ids` | IDs of private subnets |
| `public_subnet_ids` | IDs of public subnets |

View all outputs:

```bash
terraform output
```

Get specific output:

```bash
terraform output alb_dns_name
```

## 💰 Cost Optimization

### Capacity Provider Strategy

The infrastructure uses a hybrid approach:

1. **Fargate (Base: 20%)**
   - Serverless, no infrastructure management
   - Best for: Variable workloads, development
   - Cost: Pay per vCPU-hour and GB-hour

2. **Fargate Spot (Weight: 50%)**
   - Up to 70% cost savings vs standard Fargate
   - Best for: Fault-tolerant, stateless workloads
   - Risk: Tasks can be interrupted with 2-minute warning

3. **EC2 (Weight: 30%)**
   - Most cost-effective for sustained workloads
   - Best for: Predictable, long-running applications
   - Flexibility: Reserve instances for further savings

### Cost-Saving Tips

- Use **Fargate Spot** for non-critical workloads
- Implement **Auto Scaling** to match demand
- Use **Reserved Instances** for EC2 capacity provider
- Monitor with **AWS Cost Explorer**
- Clean up unused resources regularly
- Use **t3/t4g instances** for compute module

## 🔒 Security

### Network Security

- ✅ Private subnets for application workloads
- ✅ Security groups with least-privilege access
- ✅ No direct internet access for ECS tasks
- ✅ NAT Gateway for controlled outbound access

### IAM Security

- ✅ Separate execution and task roles
- ✅ Principle of least privilege
- ✅ No hardcoded credentials
- ✅ CloudWatch Logs integration

### Best Practices

1. **Enable VPC Flow Logs** for network monitoring
2. **Use AWS Secrets Manager** for sensitive data
3. **Enable CloudTrail** for audit logging
4. **Regular security scans** of container images
5. **Implement WAF** on ALB for web protection
6. **Use SSL/TLS certificates** for HTTPS

## 📈 Monitoring

### CloudWatch Integration

The infrastructure automatically integrates with CloudWatch:

- **ECS Container Insights**: Task and service metrics
- **ALB Metrics**: Request counts, latency, errors
- **Auto Scaling Metrics**: Scaling activities

### Useful CloudWatch Metrics

```bash
# View ECS service metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=<service-name> \
  --start-time 2026-01-04T00:00:00Z \
  --end-time 2026-01-04T23:59:59Z \
  --period 3600 \
  --statistics Average
```

### Viewing Logs

```bash
# Get log group name
terraform output ecs_cluster_name

# View logs
aws logs tail /ecs/<cluster-name> --follow
```

## 🔧 Troubleshooting

### Common Issues

#### Tasks Not Starting

```bash
# Check ECS service events
aws ecs describe-services \
  --cluster <cluster-name> \
  --services <service-name> \
  --query 'services[0].events[0:10]'
```

**Common causes**:
- Insufficient capacity
- Image pull errors
- IAM permission issues
- Security group restrictions

#### ALB Health Check Failures

```bash
# Check target group health
aws elbv2 describe-target-health \
  --target-group-arn <target-group-arn>
```

**Common causes**:
- Application not responding on correct port
- Health check path misconfigured
- Security group blocking ALB traffic

#### High Costs

**Check**:
- Number of running tasks
- Instance types and sizes
- NAT Gateway data transfer
- CloudWatch Logs retention

### Debug Commands

```bash
# List running tasks
aws ecs list-tasks --cluster <cluster-name>

# Describe task
aws ecs describe-tasks \
  --cluster <cluster-name> \
  --tasks <task-arn>

# View container logs
aws logs tail /ecs/<cluster-name>/<task-id> --follow
```

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- Follow [Terraform best practices](https://www.terraform.io/docs/cloud/guides/recommended-practices/index.html)
- Write clear commit messages
- Update documentation for new features
- Test changes in a non-production environment

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/tf-ECS/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/tf-ECS/discussions)

## 🙏 Acknowledgments

- AWS ECS Team for excellent documentation
- Terraform community for best practices
- Contributors and users of this project

---

**Made with ❤️ using Terraform and AWS**

*For detailed infrastructure documentation, see [INFRASTRUCTURE.md](INFRASTRUCTURE.md)*
