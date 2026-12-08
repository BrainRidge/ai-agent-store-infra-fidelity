data "aws_db_snapshot" "bmo_store" {
  db_snapshot_identifier = var.rds_snapshot_identifier
}

data "aws_secretsmanager_secret_version" "bmo_store_rds_credentials" {
  secret_id = "bmo-store/RDS_CREDENTIALS"
}

resource "aws_db_subnet_group" "application" {
  name        = local.rds_subnet_group_name
  description = "Private subnets for the ${var.application} database"
  subnet_ids  = module.vpc.database_subnets

  tags = merge(var.common_tags, { Name = local.rds_subnet_group_name })
}

resource "aws_security_group" "database" {
  name        = local.rds_security_group_name
  description = "PostgreSQL access from the ${var.application} API tasks"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description     = "PostgreSQL from API tasks"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [module.ecs_service_api.security_group_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = local.rds_security_group_name })
}

resource "aws_db_instance" "application" {
  identifier                 = local.rds_identifier
  snapshot_identifier        = data.aws_db_snapshot.bmo_store.db_snapshot_identifier
  instance_class             = var.rds_instance_class
  db_subnet_group_name       = aws_db_subnet_group.application.name
  vpc_security_group_ids     = [aws_security_group.database.id]
  publicly_accessible        = false
  multi_az                   = false
  storage_encrypted          = true
  auto_minor_version_upgrade = true
  apply_immediately          = true
  backup_retention_period    = 7
  deletion_protection        = true
  skip_final_snapshot        = false
  final_snapshot_identifier  = "${local.rds_identifier}-final"
  copy_tags_to_snapshot      = true

  tags = merge(var.common_tags, {
    Name   = local.rds_identifier
    Source = "bmo-store-db"
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_secretsmanager_secret" "database_url" {
  name        = "${var.application}-store/DATABASE_URL"
  description = "DATABASE_URL for the isolated ${var.application} database"

  tags = merge(var.common_tags, { Name = "${var.application}-store/DATABASE_URL" })
}

resource "aws_secretsmanager_secret_version" "database_url" {
  secret_id = aws_secretsmanager_secret.database_url.id

  secret_string = format(
    "postgresql://%s:%s@%s:%d/%s?schema=public&sslmode=require&uselibpqcompat=true",
    urlencode(jsondecode(data.aws_secretsmanager_secret_version.bmo_store_rds_credentials.secret_string)["username"]),
    urlencode(jsondecode(data.aws_secretsmanager_secret_version.bmo_store_rds_credentials.secret_string)["password"]),
    aws_db_instance.application.address,
    aws_db_instance.application.port,
    aws_db_instance.application.db_name
  )
}

resource "aws_iam_role_policy" "api_database_url" {
  name = "${var.application}-database-url"
  role = element(split("/", var.api_task_exec_iam_role_arn), length(split("/", var.api_task_exec_iam_role_arn)) - 1)

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = aws_secretsmanager_secret.database_url.arn
    }]
  })
}

resource "aws_ecs_task_definition" "api_migrations" {
  family                   = "${local.ecs_service_name_api}-migrations"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.api_task_cpu
  memory                   = var.api_task_memory
  execution_role_arn       = var.api_task_exec_iam_role_arn
  task_role_arn            = var.api_tasks_iam_role_arn

  container_definitions = jsonencode([{
    name      = "api-migrations"
    image     = "326730685162.dkr.ecr.us-east-1.amazonaws.com/brainridge-store-api:407etr-2e5c5a4d48f3890d03f7cfd7a4ad7e2e34c8ac1d"
    essential = true
    command   = ["sh", "-c", "cd apps/api && ../../node_modules/.bin/prisma migrate deploy"]
    secrets = [{
      name      = "DATABASE_URL"
      valueFrom = aws_secretsmanager_secret.database_url.arn
    }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = local.cloudwatch_log_group_name_api
        awslogs-region        = var.region
        awslogs-stream-prefix = "migrations"
      }
    }
  }])

  tags = merge(var.common_tags, { Name = "${local.ecs_service_name_api}-migrations" })
}

output "application_database_endpoint" {
  description = "Private endpoint of the isolated application database"
  value       = aws_db_instance.application.address
}