resource "random_password" "rds_master" {
  length  = 32
  special = false
}

resource "aws_s3_bucket" "db_migrations" {
  bucket = "${var.application}-db-migrations-${data.aws_caller_identity.current.account_id}-${var.region_short_name}"

  tags = merge(var.common_tags, { Name = "${var.application}-db-migrations" })
}

resource "aws_s3_object" "migration_sql" {
  bucket       = aws_s3_bucket.db_migrations.id
  key          = "migration.sql"
  source       = "${path.module}/migration.sql"
  content_type = "application/sql"
  etag         = filemd5("${path.module}/migration.sql")

  tags = merge(var.common_tags, { Name = "database migration SQL" })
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
  engine                     = "postgres"
  engine_version             = "16"
  instance_class             = var.rds_instance_class
  allocated_storage          = 20
  max_allocated_storage      = 100
  storage_type               = "gp3"
  db_name                    = "fidelity_store"
  username                   = "storeadmin"
  password                   = random_password.rds_master.result
  db_subnet_group_name       = aws_db_subnet_group.application.name
  vpc_security_group_ids     = [aws_security_group.database.id]
  publicly_accessible        = false
  multi_az                   = false
  storage_encrypted          = true
  auto_minor_version_upgrade = true
  apply_immediately          = true
  backup_retention_period    = 7
  deletion_protection        = false
  skip_final_snapshot        = false
  final_snapshot_identifier  = "${local.rds_identifier}-final"
  copy_tags_to_snapshot      = true

  tags = merge(var.common_tags, {
    Name = local.rds_identifier
  })

}

resource "aws_secretsmanager_secret" "database_url" {
  name        = "${var.application}-store/DATABASE_URL"
  description = "DATABASE_URL for the isolated ${var.application} database"

  tags = merge(var.common_tags, { Name = "${var.application}-store/DATABASE_URL" })
}

resource "aws_secretsmanager_secret_version" "database_url" {
  secret_id = aws_secretsmanager_secret.database_url.id

  secret_string = format(
    "postgresql://%s:%s@%s:%d/%s?sslmode=require&sslaccept=accept_invalid_certs&schema=public",
    urlencode(aws_db_instance.application.username),
    urlencode(random_password.rds_master.result),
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

resource "aws_iam_role_policy" "api_migrations_s3" {
  name = "${var.application}-api-migrations-s3"
  role = element(split("/", var.api_tasks_iam_role_arn), length(split("/", var.api_tasks_iam_role_arn)) - 1)

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject"]
      Resource = "${aws_s3_bucket.db_migrations.arn}/migration.sql"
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
    name       = "api-migrations"
    image      = "public.ecr.aws/docker/library/postgres:16-alpine"
    essential  = true
    entryPoint = ["/bin/sh", "-c"]
    command = [
      "apk add --no-cache aws-cli && aws s3 cp s3://${aws_s3_bucket.db_migrations.id}/migration.sql /tmp/migration.sql && PSQL_URL=$(printf '%s' \"$DATABASE_URL\" | sed 's/[?&]sslaccept=accept_invalid_certs//; s/[?&]schema=public//') && psql \"$PSQL_URL\" -v ON_ERROR_STOP=1 -f /tmp/migration.sql"
    ]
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

  depends_on = [
    aws_secretsmanager_secret_version.database_url,
    aws_s3_object.migration_sql,
    aws_iam_role_policy.api_migrations_s3
  ]
}

resource "terraform_data" "run_api_migrations" {
  triggers_replace = [
    aws_db_instance.application.id,
    aws_s3_object.migration_sql.etag,
    aws_secretsmanager_secret_version.database_url.version_id
  ]

  provisioner "local-exec" {
    command = <<-EOT
      TASK_RESULT=$(aws ecs run-task --region ${var.region} --cluster ${local.ecs_cluster_name} --task-definition ${aws_ecs_task_definition.api_migrations.arn} --launch-type FARGATE --network-configuration "awsvpcConfiguration={subnets=[${join(",", module.vpc.private_subnets)}],securityGroups=[${module.ecs_service_api.security_group_id}],assignPublicIp=DISABLED}" --query 'tasks[0].taskArn' --output text)
      if [ -z "$TASK_RESULT" ] || [ "$TASK_RESULT" = "None" ]; then
        aws ecs run-task --region ${var.region} --cluster ${local.ecs_cluster_name} --task-definition ${aws_ecs_task_definition.api_migrations.arn} --launch-type FARGATE --network-configuration "awsvpcConfiguration={subnets=[${join(",", module.vpc.private_subnets)}],securityGroups=[${module.ecs_service_api.security_group_id}],assignPublicIp=DISABLED}"
        exit 1
      fi
      aws ecs wait tasks-stopped --region ${var.region} --cluster ${local.ecs_cluster_name} --tasks "$TASK_RESULT"
      EXIT_CODE=$(aws ecs describe-tasks --region ${var.region} --cluster ${local.ecs_cluster_name} --tasks "$TASK_RESULT" --query 'tasks[0].containers[0].exitCode' --output text)
      if [ "$EXIT_CODE" != "0" ]; then
        aws ecs describe-tasks --region ${var.region} --cluster ${local.ecs_cluster_name} --tasks "$TASK_RESULT" --query '{container:tasks[0].containers[0].reason,task:tasks[0].stopReason}' --output text
        exit 1
      fi
    EOT
  }

  depends_on = [aws_ecs_task_definition.api_migrations]
}

output "application_database_endpoint" {
  description = "Private endpoint of the isolated application database"
  value       = aws_db_instance.application.address
}
