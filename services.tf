################################################################################
# Secrets Manager - API runtime secrets (JSON). DATABASE_URL points
# database; the DEMO_* tokens are still read from the bmo-store secrets for now.
################################################################################

resource "random_password" "gateway_upstream_token" {
  length  = 64
  special = false
}

resource "random_password" "ingest_token" {
  length  = 64
  special = false
}

resource "aws_service_discovery_private_dns_namespace" "ecs" {
  name        = local.ecs_service_namespace_name
  description = "ECS Service Connect namespace for ${var.application}"
  vpc         = module.vpc.vpc_id

  tags = merge(var.common_tags, { name = local.ecs_service_namespace_name })
}

module "secrets_manager_api" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//secrets-manager?ref=v1.0.0"

  name                    = local.secrets_manager_api_name
  description             = "Runtime secrets for ${local.ecs_service_name_api}"
  recovery_window_in_days = var.recovery_window_in_days

  tags = merge(var.common_tags, { name = local.secrets_manager_api_name })
}

/* resource "aws_secretsmanager_secret_version" "api" {
  secret_id = module.secrets_manager_api.secret_id
  secret_string = jsonencode({
    # Same connection options as bmo-store's DATABASE_URL
    DATABASE_URL = "postgresql://${aws_db_instance.rds.username}:${random_password.rds_master.result}@${aws_db_instance.rds.address}:${aws_db_instance.rds.port}/${aws_db_instance.rds.db_name}?schema=public&sslmode=require&uselibpqcompat=true"
  })
} */

################################################################################
# API Service (ai-store-api)
################################################################################

module "ecs_service_api" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//service?ref=v1.0.0"

  name        = local.ecs_service_name_api
  family      = local.ecs_service_name_api
  cluster_arn = module.ecs_cluster.arn

  cpu    = var.api_task_cpu
  memory = var.api_task_memory
  runtime_platform = {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64" # images are built on x86 GitHub runners
  }

  desired_count          = var.api_desired_count
  force_new_deployment   = true
  enable_autoscaling     = false
  enable_execute_command = false # bmo-store-api-task has no ssmmessages permissions

  service_connect_configuration = {
    namespace = aws_service_discovery_private_dns_namespace.ecs.arn
    enabled   = true
  }

  # Reuse the existing bmo-store-api IAM roles instead of creating new ones
  create_task_exec_iam_role = false
  task_exec_iam_role_arn    = var.api_task_exec_iam_role_arn
  create_tasks_iam_role     = false
  tasks_iam_role_arn        = var.api_tasks_iam_role_arn

  container_definitions = {
    (local.container_name_api) = {
      essential = true
      #image     = "${module.ecr_api_be.repository_url}:${var.api_image_tag}"
      image = "326730685162.dkr.ecr.us-east-1.amazonaws.com/brainridge-store-api:fidelity-1689a31694890d6b84a81774185a4cd79c786ef1"

      port_mappings = [
        {
          containerPort = var.api_container_port
          hostPort      = var.api_container_port
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          "name" : "AUTH_MODE",
          "value" : "shared-token"
        },
        {
          "name" : "DEMO_USER_IS_ADMIN",
          "value" : "true"
        },
        {
          "name" : "WEB_BASE_URL",
          "value" : "https://${module.cloudfront.cloudfront_distribution_domain_name}"
        },
        {
          "name" : "NODE_ENV",
          "value" : "production"
        },
        {
          "name" : "CONTENT_BUCKET",
          "value" : "bmo-store-content-326730685162-us-east-1"
        },
        {
          "name" : "CORS_ORIGINS",
          "value" : "https://${module.cloudfront.cloudfront_distribution_domain_name}"
        },
        {
          "name" : "EVIDENCE_BUCKET",
          "value" : "bmo-store-content-326730685162-us-east-1"
        },
        {
          "name" : "LOG_LEVEL",
          "value" : "info"
        },
        {
          "name" : "ADMIN_EMAILS",
          "value" : "sarabjeet.singh@brainridgeconsulting.com"
        }
      ]

      secrets = [
        {
          "name" : "DATABASE_URL",
          "valueFrom" : aws_secretsmanager_secret.database_url.arn
        },
        {
          "name" : "DEMO_ACCESS_TOKEN",
          "valueFrom" : "arn:aws:secretsmanager:us-east-1:326730685162:secret:bmo-store/DEMO_ACCESS_TOKEN-oTKk0z"
        },
        {
          "name" : "DEMO_REVIEWER_ACCESS_TOKEN",
          "valueFrom" : "arn:aws:secretsmanager:us-east-1:326730685162:secret:bmo-store/DEMO_REVIEWER_ACCESS_TOKEN-jJC0Gk"
        }
      ]

      stop_timeout             = 30
      start_timeout            = null # not set on bmo-store-api
      readonly_root_filesystem = false
      user                     = null # use the image's USER

      cloudwatch_log_group_name              = local.cloudwatch_log_group_name_api
      cloudwatch_log_group_retention_in_days = var.cloudwatch_log_group_retention_in_days
      log_configuration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = local.cloudwatch_log_group_name_api
          awslogs-region        = var.region
          awslogs-stream-prefix = local.container_name_api
        }
      }
    }
  }

  load_balancer = {
    service = {
      target_group_arn = module.alb.target_groups["api"].arn
      container_name   = local.container_name_api
      container_port   = var.api_container_port
    }
  }
  health_check_grace_period_seconds = 60

  subnet_ids = module.vpc.private_subnets

  security_group_name = "${local.ecs_service_name_api}-sg"
  security_group_rules = {
    ingress_vpc = {
      type        = "ingress"
      from_port   = var.api_container_port
      to_port     = var.api_container_port
      protocol    = "tcp"
      description = "API port from the ALB within the VPC"
      cidr_blocks = [local.vpc_cidr]
    }
    egress_all = {
      type        = "egress"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  tags = merge(var.common_tags, { name = local.ecs_service_name_api })

  # Target group must be attached to the ALB listener before the service registers tasks
  depends_on = [module.alb]
}

resource "aws_iam_role_policy" "api_observability" {
  count = var.observability_enabled ? 1 : 0

  name = "${var.application}-api-observability"
  role = element(split("/", var.api_task_exec_iam_role_arn), length(split("/", var.api_task_exec_iam_role_arn)) - 1)

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      {
        Effect = "Allow"
        Action = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = [
          "arn:aws:secretsmanager:us-east-1:326730685162:secret:fidelity-store/otel-collector-FHt8SI"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = "arn:aws:ecr:${var.region}:${data.aws_caller_identity.current.account_id}:repository/brainridge-store-collector"
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:${local.cloudwatch_log_group_name_collector}:*"
      }
    ])
  })
}

################################################################################
# OpenTelemetry Collector Service
################################################################################

resource "aws_ecs_task_definition" "collector" {
  family                   = local.ecs_service_name_collector
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.collector_task_cpu
  memory                   = var.collector_task_memory
  execution_role_arn       = var.api_task_exec_iam_role_arn
  task_role_arn            = var.api_tasks_iam_role_arn

  container_definitions = jsonencode([{
    name      = "collector"
    image     = "326730685162.dkr.ecr.us-east-1.amazonaws.com/brainridge-store-collector:fidelity-1689a31694890d6b84a81774185a4cd79c786ef1"
    essential = true

    portMappings = [
      {
        name          = "collector"
        containerPort = var.collector_otlp_port
        hostPort      = var.collector_otlp_port
        protocol      = "tcp"
      },
      {
        containerPort = var.collector_health_port
        hostPort      = var.collector_health_port
        protocol      = "tcp"
      }
    ]

    secrets = [
      {
        name      = "OIDC_CLIENT_SECRET"
        valueFrom = "arn:aws:secretsmanager:us-east-1:326730685162:secret:fidelity-store/otel-collector-FHt8SI:OIDC_CLIENT_SECRET::"
      },
      {
        name      = "LANGSMITH_API_KEY"
        valueFrom = "arn:aws:secretsmanager:us-east-1:326730685162:secret:fidelity-store/otel-collector-FHt8SI:LANGSMITH_API_KEY::"
      }
    ]

    stopTimeout = 30

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = local.cloudwatch_log_group_name_collector
        awslogs-region        = var.region
        awslogs-stream-prefix = local.container_name_collector
      }
    }
  }])

  tags = merge(var.common_tags, { name = local.ecs_service_name_collector })

  depends_on = [aws_cloudwatch_log_group.collector]
}

resource "aws_cloudwatch_log_group" "collector" {
  name              = local.cloudwatch_log_group_name_collector
  retention_in_days = var.cloudwatch_log_group_retention_in_days

  tags = merge(var.common_tags, { name = local.cloudwatch_log_group_name_collector })
}

module "ecs_service_collector" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//service?ref=v1.0.0"

  name        = local.ecs_service_name_collector
  family      = local.ecs_service_name_collector
  cluster_arn = module.ecs_cluster.arn

  cpu    = var.collector_task_cpu
  memory = var.collector_task_memory
  runtime_platform = {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  desired_count          = var.observability_enabled ? var.collector_desired_count : 0
  create_task_definition = false
  task_definition_arn    = aws_ecs_task_definition.collector.arn
  force_new_deployment   = true
  enable_autoscaling     = false
  enable_execute_command = false

  create_task_exec_iam_role = false
  task_exec_iam_role_arn    = var.api_task_exec_iam_role_arn
  create_tasks_iam_role     = false
  tasks_iam_role_arn        = var.api_tasks_iam_role_arn

  subnet_ids = module.vpc.private_subnets

  security_group_name = "${local.ecs_service_name_collector}-sg"
  security_group_rules = {
    api_ingress = {
      type                     = "ingress"
      from_port                = var.collector_otlp_port
      to_port                  = var.collector_otlp_port
      protocol                 = "tcp"
      description              = "OTLP HTTP traffic from the API"
      source_security_group_id = module.ecs_service_api.security_group_id
    }
    health_ingress = {
      type                     = "ingress"
      from_port                = var.collector_health_port
      to_port                  = var.collector_health_port
      protocol                 = "tcp"
      description              = "Collector health from the API"
      source_security_group_id = module.ecs_service_api.security_group_id
    }
    egress_all = {
      type        = "egress"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  service_connect_configuration = {
    namespace = aws_service_discovery_private_dns_namespace.ecs.arn
    service = {
      client_alias = {
        port     = 4318
        dns_name = "collector"
      }
      port_name      = local.container_name_collector
      discovery_name = "collector"
    }
  }

  tags = merge(var.common_tags, { name = local.ecs_service_name_collector })

  depends_on = [
    aws_iam_role_policy.api_observability,
    module.ecs_service_api
  ]
}

################################################################################
# Web Service (ai-store-web)
################################################################################

module "ecs_service_web" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//service?ref=v1.0.0"

  name        = local.ecs_service_name_web
  family      = local.ecs_service_name_web
  cluster_arn = module.ecs_cluster.arn

  cpu    = var.web_task_cpu
  memory = var.web_task_memory
  runtime_platform = {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  desired_count          = var.web_desired_count
  enable_autoscaling     = false
  enable_execute_command = false # bmo-store-web-task has no ssmmessages permissions

  # Reuse the existing bmo-store-web IAM roles instead of creating new ones
  create_task_exec_iam_role = false
  task_exec_iam_role_arn    = var.web_task_exec_iam_role_arn
  create_tasks_iam_role     = false
  tasks_iam_role_arn        = var.web_tasks_iam_role_arn

  container_definitions = {
    (local.container_name_web) = {
      essential = true
      #image     = "${module.ecr_fe.repository_url}:${var.web_image_tag}"
      image = "326730685162.dkr.ecr.us-east-1.amazonaws.com/brainridge-store-web:fidelity-1689a31694890d6b84a81774185a4cd79c786ef1"

      port_mappings = [
        {
          containerPort = var.web_container_port
          hostPort      = var.web_container_port
          protocol      = "tcp"
        }
      ]

      stop_timeout             = 30
      start_timeout            = null # not set on bmo-store-web
      readonly_root_filesystem = false
      user                     = null # use the image's USER

      cloudwatch_log_group_name              = local.cloudwatch_log_group_name_web
      cloudwatch_log_group_retention_in_days = var.cloudwatch_log_group_retention_in_days
      log_configuration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = local.cloudwatch_log_group_name_web
          awslogs-region        = var.region
          awslogs-stream-prefix = local.container_name_web
        }
      }
    }
  }

  load_balancer = {
    service = {
      target_group_arn = module.alb.target_groups["web"].arn
      container_name   = local.container_name_web
      container_port   = var.web_container_port
    }
  }
  health_check_grace_period_seconds = 60

  subnet_ids = module.vpc.private_subnets

  security_group_name = "${local.ecs_service_name_web}-sg"
  security_group_rules = {
    ingress_vpc = {
      type        = "ingress"
      from_port   = var.web_container_port
      to_port     = var.web_container_port
      protocol    = "tcp"
      description = "Web port from the ALB within the VPC"
      cidr_blocks = [local.vpc_cidr]
    }
    egress_all = {
      type        = "egress"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  tags = merge(var.common_tags, { name = local.ecs_service_name_web })

  # Target group must be attached to the ALB listener before the service registers tasks
  depends_on = [module.alb]
}
