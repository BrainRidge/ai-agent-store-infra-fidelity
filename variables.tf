variable "common_tags" {
  type = map(any)
  default = {
    managed_by_terraform     = "true"
    application_name         = "fidelity"
    terraform_module_version = "1.14.8"
    notification_contact     = "sarabjeet.singh@brainridgeconsulting.com"
    location                 = "Northern Virginia"
  }
}

variable "region" {
  description = "Defining the region for the resources to get deployed"
  type        = string
  default     = "us-east-1"
}

variable "region_short_name" {
  description = "Defining the region short name for naming convention"
  type        = string
  default     = "ue"
}

variable "env" {
  description = "Defining the env to differentiate the values"
  type        = string
  default     = "dev"
}


variable "application" {
  description = "Describing the website for application"
  type        = string
  default     = "fidelity"
}

################################################################################
# ECR
################################################################################

variable "ecr_create" {
  description = "Whether to create the ECR repositories"
  type        = bool
  default     = true
}

variable "create_lifecycle_policy" {
  description = "Determines whether a lifecycle policy will be created"
  type        = bool
  default     = true
}

variable "ecr_lifecycle_rule_priority" {
  description = "Priority of the ECR lifecycle policy rule"
  type        = number
  default     = 1
}

variable "ecr_lifecycle_rule_description" {
  description = "Description of the ECR lifecycle policy rule"
  type        = string
  default     = "Keep last 100 images"
}

variable "ecr_lifecycle_tag_prefix_list" {
  description = "List of image tag prefixes to apply the lifecycle rule to"
  type        = list(string)
  default     = ["v"]
}

variable "ecr_lifecycle_count_number" {
  description = "Maximum number of images to keep per ECR repository"
  type        = number
  default     = 100
}

variable "ecr_image_tag_mutability" {
  description = "Tag mutability for the ECR repositories. Must be MUTABLE so the app pipeline can move the `latest` tag"
  type        = string
  default     = "MUTABLE"
}

variable "repository_force_delete" {
  description = "If `true`, will delete the repository even if it contains images. Defaults to `false`"
  type        = bool
  default     = true
}

################################################################################
# VPC
################################################################################

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.166.0.0/24"
}

variable "rds_snapshot_identifier" {
  description = "Pinned automated snapshot of bmo-store-db to restore for the isolated application database"
  type        = string
  default     = "rds:bmo-store-db-2026-12-08-05-30"
}

variable "rds_instance_class" {
  description = "Instance class for the isolated application database"
  type        = string
  default     = "db.t4g.micro"
}

variable "private_subnet_names" {
  description = "Explicit values to use in the Name tag on private subnets. If empty, Name tags are generated"
  type        = list(string)
  default     = ["ecs-subnet-1a", "ecs-subnet-1b"]
}

variable "public_subnet_names" {
  description = "Explicit values to use in the Name tag on public subnets. If empty, Name tags are generated"
  type        = list(string)
  default     = ["pub-subnet-1a", "pub-subnet-1b"]
}

variable "database_subnet_names" {
  description = "Explicit values to use in the Name tag on database subnets. If empty, Name tags are generated"
  type        = list(string)
  default     = ["lb-subnet-1a", "lb-subnet-1b"]
}

variable "create_database_subnet_group" {
  description = "Controls if database subnet group should be created (n.b. database_subnets must also be set)"
  type        = bool
  default     = false
}

variable "manage_default_network_acl" {
  description = "Should be true to adopt and manage Default Network ACL"
  type        = bool
  default     = false
}

variable "manage_default_route_table" {
  description = "Should be true to manage default route table"
  type        = bool
  default     = false
}

# variable "ecs_be_create_security_group" {
#   description = "Determines if a security group is created. Defaults to `false`"
#   type        = bool
#   default     = false
# }


# variable "ecs_fe_create_security_group" {
#   description = "Determines if a security group is created. Defaults to `false`"
#   type        = bool
#   default     = false
# }

variable "manage_default_security_group" {
  description = "Should be true to adopt and manage default security group"
  type        = bool
  default     = false
}

variable "enable_dns_hostnames" {
  description = "Should be true to enable DNS hostnames in the VPC"
  type        = bool
  default     = true
}

variable "enable_dns_support" {
  description = "Should be true to enable DNS support in the VPC"
  type        = bool
  default     = true
}

variable "enable_nat_gateway" {
  description = "Should be true if you want to provision NAT Gateways for each of your private networks"
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Should be true if you want to provision a single shared NAT Gateway across all of your private networks"
  type        = bool
  default     = true
}

variable "enable_dhcp_options" {
  description = "Should be true if you want to specify a DHCP options set with a custom domain name, DNS servers, NTP servers, netbios servers, and/or netbios server type"
  type        = bool
  default     = true
}

variable "dhcp_options_domain_name" {
  description = "Specifies DNS name for DHCP options set (requires enable_dhcp_options set to true)"
  type        = string
  default     = "ec2.internal"
}

variable "dhcp_options_domain_name_servers" {
  description = "Specify a list of DNS server addresses for DHCP options set, default to AWS provided (requires enable_dhcp_options set to true)"
  type        = list(string)
  default     = ["AmazonProvidedDNS"]
}

variable "vpc_flow_log_iam_role_use_name_prefix" {
  description = "Determines whether the IAM role name (`vpc_flow_log_iam_role_name_name`) is used as a prefix"
  type        = bool
  default     = false
}

variable "create_flow_log_cloudwatch_log_group" {
  description = "Whether to create CloudWatch log group for VPC Flow Logs"
  type        = bool
  default     = true
}

variable "create_flow_log_cloudwatch_iam_role" {
  description = "Whether to create IAM role for VPC Flow Logs"
  type        = bool
  default     = true
}

variable "flow_log_max_aggregation_interval" {
  description = "The maximum interval of time during which a flow of packets is captured and aggregated into a flow log record. Valid Values: `60` seconds or `600` seconds"
  type        = number
  default     = 60
}

################################################################################
# ECS Cluster Capacity Providers
################################################################################

variable "fargate_weight" {
  description = "Capacity provider strategy weight for FARGATE on the FE cluster"
  type        = number
  default     = 50
}

variable "fargate_base" {
  description = "Minimum number of tasks to run on FARGATE before using FARGATE_SPOT on the FE cluster"
  type        = number
  default     = 20
}

variable "fargate_spot_weight" {
  description = "Capacity provider strategy weight for FARGATE_SPOT on the FE cluster"
  type        = number
  default     = 50
}

################################################################################
# RDS PostgreSQL (single instance, POC)
################################################################################

# variable "rds_clone_source_db_instance" {
#   description = "RDS instance whose latest automated snapshot seeds the 407etr database"
#   type        = string
#   default     = "bmo-store-db"
# }

# variable "rds_engine_version" {
#   description = "PostgreSQL engine version. Major version only so minor upgrades apply automatically"
#   type        = string
#   default     = "16"
# }

# variable "rds_parameter_group_family" {
#   description = "DB parameter group family; must match the engine major version"
#   type        = string
#   default     = "postgres16"
# }

# variable "rds_instance_class" {
#   description = "Instance class for the RDS instance"
#   type        = string
#   default     = "db.t4g.micro"
# }

# variable "rds_allocated_storage" {
#   description = "Allocated storage in GiB (20 is the minimum for gp3)"
#   type        = number
#   default     = 20
# }

# variable "rds_max_allocated_storage" {
#   description = "Upper limit in GiB for storage autoscaling. 0 disables autoscaling"
#   type        = number
#   default     = 0
# }

# variable "rds_storage_type" {
#   description = "Storage type for the RDS instance"
#   type        = string
#   default     = "gp3"
# }

# variable "rds_port" {
#   description = "Port the RDS instance listens on"
#   type        = number
#   default     = 5432
# }

# variable "rds_backup_retention_period" {
#   description = "Days to retain automated backups. 0 disables backups"
#   type        = number
#   default     = 1
# }

# variable "rds_backup_window" {
#   description = "Daily UTC window for automated backups. Must not overlap the maintenance window"
#   type        = string
#   default     = "03:00-04:00"
# }

# variable "rds_maintenance_window" {
#   description = "Weekly UTC window for maintenance"
#   type        = string
#   default     = "sun:05:00-sun:06:00"
# }

# variable "rds_performance_insights_enabled" {
#   description = "Whether Performance Insights is enabled"
#   type        = bool
#   default     = false
# }

# variable "rds_deletion_protection" {
#   description = "Whether deletion protection is enabled on the RDS instance"
#   type        = bool
#   default     = false
# }

# variable "rds_skip_final_snapshot" {
#   description = "If `true`, no final snapshot is taken when the instance is deleted"
#   type        = bool
#   default     = true
# }

# variable "rds_apply_immediately" {
#   description = "Whether modifications are applied immediately instead of during the maintenance window"
#   type        = bool
#   default     = true
# }

################################################################################
# ECS Services
################################################################################

# variable "enable_execute_command" {
#   description = "Enable ECS Exec on the services for debugging"
#   type        = bool
#   default     = true
# }

variable "cloudwatch_log_group_retention_in_days" {
  description = "Retention in days for the service CloudWatch log groups"
  type        = number
  default     = 14
}

variable "recovery_window_in_days" {
  description = "Days Secrets Manager waits before deleting a secret. 0 deletes immediately"
  type        = number
  default     = 0
}

# variable "web_base_url" {
#   description = "Override for the public web URL used as WEB_BASE_URL and CORS_ORIGINS on the API. Empty uses the CloudFront domain"
#   type        = string
#   default     = ""
# }

# variable "admin_emails" {
#   description = "Comma-separated admin emails passed to the API as ADMIN_EMAILS"
#   type        = string
#   default     = "varun.goel@brainridgeconsulting.com"
# }

# API (407etr-ai-store-api)

# variable "api_image_tag" {
#   description = "Image tag deployed for the API service"
#   type        = string
#   default     = "latest"
# }

variable "api_task_exec_iam_role_arn" {
  description = "Existing IAM role used as the API task execution role"
  type        = string
  default     = "arn:aws:iam::326730685162:role/bmo-store-api-execution"
}

variable "api_tasks_iam_role_arn" {
  description = "Existing IAM role used as the API task role"
  type        = string
  default     = "arn:aws:iam::326730685162:role/bmo-store-api-task"
}

variable "api_container_port" {
  description = "Port the API container listens on"
  type        = number
  default     = 4000
}

variable "api_task_cpu" {
  description = "CPU units for the API task"
  type        = number
  default     = 1024
}

variable "api_task_memory" {
  description = "Memory (MiB) for the API task"
  type        = number
  default     = 2048
}

variable "api_desired_count" {
  description = "Number of API tasks to run"
  type        = number
  default     = 1
}

variable "observability_enabled" {
  description = "Whether to deploy the OpenTelemetry Collector and API gateway settings"
  type        = bool
  default     = true
}

variable "collector_desired_count" {
  description = "Number of Collector tasks to run"
  type        = number
  default     = 1
}

variable "collector_task_cpu" {
  description = "CPU units for the Collector task"
  type        = number
  default     = 512
}

variable "collector_task_memory" {
  description = "Memory (MiB) for the Collector task"
  type        = number
  default     = 1024
}

variable "collector_otlp_port" {
  description = "OTLP HTTP port exposed by the Collector"
  type        = number
  default     = 4318
}

variable "collector_health_port" {
  description = "Health endpoint port exposed by the Collector"
  type        = number
  default     = 13133
}

variable "collector_image_uri" {
  description = "Full ECR image URI for the OpenTelemetry Collector"
  type        = string
  default     = "326730685162.dkr.ecr.us-east-1.amazonaws.com/brainridge-store-collector:latest"
}

variable "langsmith_api_key" {
  description = "LangSmith API key; leave empty to disable the LangSmith Collector pipeline"
  type        = string
  sensitive   = true
  default     = ""
}

variable "langsmith_endpoint" {
  description = "LangSmith API endpoint: https://api.smith.langchain.com for LangSmith's cloud, https://<host>/api/v1 for a self-hosted one"
  type        = string
  default     = "https://api.smith.langchain.com"
}

variable "langsmith_project" {
  description = "LangSmith project for usage telemetry"
  type        = string
  default     = "agent-store-e2e-20261125"
}

variable "telemetry_postgres" {
  description = "Whether the Collector should send usage traces to the API for PostgreSQL storage"
  type        = bool
  default     = false
}

# Web (407etr-ai-store-web)

# variable "web_image_tag" {
#   description = "Image tag deployed for the web service"
#   type        = string
#   default     = "latest"
# }

variable "web_task_exec_iam_role_arn" {
  description = "Existing IAM role used as the web task execution role"
  type        = string
  default     = "arn:aws:iam::326730685162:role/bmo-store-web-execution"
}

variable "web_tasks_iam_role_arn" {
  description = "Existing IAM role used as the web task role"
  type        = string
  default     = "arn:aws:iam::326730685162:role/bmo-store-web-task"
}

variable "web_container_port" {
  description = "Port the web container listens on"
  type        = number
  default     = 3000
}

variable "web_task_cpu" {
  description = "CPU units for the web task"
  type        = number
  default     = 256
}

variable "web_task_memory" {
  description = "Memory (MiB) for the web task"
  type        = number
  default     = 512
}

variable "web_desired_count" {
  description = "Number of web tasks to run"
  type        = number
  default     = 1
}

variable "api_health_check_path" {
  description = "ALB health check path for the API target group"
  type        = string
  default     = "/health/ready"
}

variable "web_health_check_path" {
  description = "ALB health check path for the web target group"
  type        = string
  default     = "/"
}

################################################################################
# ALB / NLB / CloudFront
################################################################################

variable "alb_listener_port" {
  description = "HTTP listener port on the internal ALB"
  type        = number
  default     = 80
}

variable "alb_idle_timeout" {
  description = "ALB idle timeout in seconds"
  type        = number
  default     = 60
}

variable "alb_deregistration_delay" {
  description = "Seconds the ALB waits before deregistering a draining target"
  type        = number
  default     = 30
}

variable "nlb_port" {
  description = "TCP listener port on the internal NLB"
  type        = number
  default     = 80
}

variable "cloudfront_price_class" {
  description = "CloudFront price class. PriceClass_100 (NA/EU edges) is the cheapest"
  type        = string
  default     = "PriceClass_100"
}
