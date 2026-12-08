################################################################################
# Secrets Manager - API runtime secrets (JSON). DATABASE_URL points at the scotia
# database; the DEMO_* tokens are still read from the bmo-store secrets for now.
################################################################################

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
# API Service (scotia-ai-store-api)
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

  # Reuse the existing bmo-store-api IAM roles instead of creating new ones
  create_task_exec_iam_role = false
  task_exec_iam_role_arn    = var.api_task_exec_iam_role_arn
  create_tasks_iam_role     = false
  tasks_iam_role_arn        = var.api_tasks_iam_role_arn

  container_definitions = {
    (local.container_name_api) = {
      essential = true
      #image     = "${module.ecr_api_be.repository_url}:${var.api_image_tag}"
      image = "326730685162.dkr.ecr.us-east-1.amazonaws.com/brainridge-store-api:fidelity-0e0377e5d66f033a02f239fd3ee970ad12b3e7a4"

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

      # Scotia's own log group (write access granted to the bmo execution role below)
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

################################################################################
# Web Service (scotia-ai-store-web)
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
      image = "326730685162.dkr.ecr.us-east-1.amazonaws.com/brainridge-store-web:fidelity-0e0377e5d66f033a02f239fd3ee970ad12b3e7a4"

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

      # Scotia's own log group (write access granted to the bmo execution role below)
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

################################################################################
# Temporary: the bmo-store execution roles only allow bmo's log groups and secrets.
# Grant them the scotia log groups and the scotia API secret. Remove once scotia has its own roles.
################################################################################

/* resource "aws_iam_role_policy" "bmo_exec_scotia_logs" {
  for_each = {
    api = { role_arn = var.api_task_exec_iam_role_arn, log_group = local.cloudwatch_log_group_name_api }
    web = { role_arn = var.web_task_exec_iam_role_arn, log_group = local.cloudwatch_log_group_name_web }
  }

  name = "${var.application}-store-${each.key}-logs-${var.env}-${var.region_short_name}"
  role = element(split("/", each.value.role_arn), length(split("/", each.value.role_arn)) - 1)

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:${each.value.log_group}:*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "bmo_exec_scotia_secret" {
  name = "${var.application}-store-api-secret-${var.env}-${var.region_short_name}"
  role = element(split("/", var.api_task_exec_iam_role_arn), length(split("/", var.api_task_exec_iam_role_arn)) - 1)

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
        Resource = module.secrets_manager_api.secret_arn
      }
    ]
  })
} */
