# Fidelity Agent Infrastructure

Terraform infrastructure for the Fidelity AI agent store on AWS.

## Architecture

- VPC with private, public, and database subnets
- Internal Application Load Balancer
- CloudFront distribution with a VPC origin
- ECS Fargate API and web services
- PostgreSQL 16 RDS database
- Secrets Manager for `DATABASE_URL`
- S3 bucket for database migration SQL
- CloudWatch log groups for ECS services

The API and web services use existing BMO ECS IAM execution and task roles.

## Deployment

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

The AWS provider region is `us-east-1`.

## Database

A new PostgreSQL database named `fidelity_store` is created by `aws_db_instance.application`. The database password is generated with `random_password` and stored as the Secrets Manager value for `fidelity-store/DATABASE_URL`.

The migration SQL files are stored in the `fidelity-db-migrations-*` S3 bucket:

- `migration.sql`: squashed application schema
- `prisma-migrations.sql`: Prisma `_prisma_migrations` ledger

For a fresh database, apply `migration.sql`, then apply `prisma-migrations.sql`. This records the represented migrations so Prisma does not try to replay them.

## Operations

Force ECS API redeployment after changing secrets or database configuration:

```bash
aws ecs update-service --cluster fidelity-cluster-dev-ue --service fidelity-store-api --force-new-deployment --region us-east-1
```

View API logs:

```bash
aws logs tail /ecs/fidelity-store-api --follow --region us-east-1
```

## Troubleshooting and Resolutions

### 1. ALB contained malformed Terraform text

**Issue:** `alb.tf` contained the invalid line `cfgt v c vcewsd xx`, causing Terraform initialization to fail with `Invalid block definition`.

**Resolution:** Removed the malformed text from the `module "alb"` block and ran `terraform fmt` and `terraform validate`.

### 2. AWS provider region was not configured

**Issue:** Terraform could not plan because the AWS provider had no explicit region.

**Resolution:** Added an AWS provider block using `var.region` and confirmed the region defaults to `us-east-1`.

### 3. ECS execution role could not create CloudWatch log streams

**Issue:** The reused web execution role did not allow `logs:CreateLogStream` or `logs:PutLogEvents` for the Fidelity log group.

**Resolution:** Added scoped inline IAM permissions for the Fidelity API and web log groups and retained the existing reused execution roles.

### 4. CloudFront security-group import used a stale rule ID

**Issue:** `cloudfront.tf` attempted to import security-group rule `sgr-03bb9a5039133d09d`, which no longer existed.

**Resolution:** Removed the stale `import` block and resource for that old rule. The ALB ingress rule uses the discovered CloudFront VPC-origin security group.

### 5. `DATABASE_URL` secret had no value

**Issue:** Terraform created `fidelity-store/DATABASE_URL` but only the secret container existed, because no secret-version resource was configured.

**Resolution:** Added `aws_secretsmanager_secret_version.database_url` to build the PostgreSQL URL from RDS endpoint, username, password, and database name.

### 6. RDS was restored instead of created fresh

**Issue:** `aws_db_instance.application` used `snapshot_identifier`, so Terraform restored the old database instead of creating a new Fidelity database.

**Resolution:** Removed the snapshot data source and `snapshot_identifier`. The database now uses the PostgreSQL 16 engine and a generated master password.

### 7. RDS deletion and Terraform replacement were blocked

**Issue:** The existing RDS instance had `deletion_protection = true` and Terraform had `prevent_destroy = true`, preventing replacement.

**Resolution:** Disabled Terraform `prevent_destroy`, set RDS `deletion_protection = false`, and allowed the old instance to be replaced with a fresh database.

### 8. ECS migration runner caused Terraform apply failures

**Issue:** A `terraform_data` `local-exec` provisioner launched ECS tasks from Terraform apply and relied on brittle task ARN and exit-code polling behavior.

**Resolution:** Removed the apply-time ECS runner. Migration remains an explicit ECS task operation, and the migration task definition is managed by Terraform.

### 9. Migration task could not parse the Prisma database URL

**Issue:** `psql` received Prisma/libpq query parameters and interpreted part of the database name incorrectly.

**Resolution:** The migration command removes everything after `?` before passing the URL to `psql`:

```text
PSQL_URL=$(printf '%s' "$DATABASE_URL" | cut -d '?' -f 1)
```

### 10. Prisma reported a self-signed certificate chain

**Issue:** The API container used database TLS parameters that the Node `pg`/Prisma runtime did not accept consistently.

**Resolution:** The active `DATABASE_URL` uses:

```text
?schema=public&sslmode=require&uselibpqcompat=true
```

This is compatible with the API runtime and keeps `psql` isolated from Prisma-only parameters.

### 11. ECS API continued using stale tasks

**Issue:** The API service could retain existing task instances after the Secrets Manager value changed.

**Resolution:** Set `force_new_deployment = true` on the API ECS service and manually force a deployment when needed.

### 12. Prisma reported 61 missing migrations

**Issue:** The fresh database had the squashed schema but no Prisma `_prisma_migrations` ledger, so Prisma believed the old 61 migrations were pending. It also failed queries for the missing ledger table.

**Resolution:** Added `prisma-migrations.sql`, which:

- Creates `_prisma_migrations` if missing
- Inserts all 61 migration names represented by `migration.sql`
- Uses idempotent `ON CONFLICT ("id") DO NOTHING`

The ledger SQL was executed successfully by the dedicated `fidelity-prisma-ledger:2` ECS task with exit code `0`. The API service was then redeployed to start against the completed database state.
