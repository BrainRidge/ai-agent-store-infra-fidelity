# AWS and Terraform Naming Convention

This document defines the naming convention for resources deployed by this Terraform repository.

## General Rules

- Use lowercase names.
- Separate words with hyphens (`-`) for AWS resource names.
- Use underscores (`_`) for Terraform resource and variable identifiers.
- Use the application name in every resource name.
- Include environment and region short name for environment-scoped resources.
- Use a unique account or region suffix for globally unique AWS resources where required.
- Do not include secrets or passwords in names.
- Do not reuse names across applications or environments.

## Standard Variables

| Variable | Example | Purpose |
|---|---|---|
| `application` | `fidelity` | Application identifier |
| `env` | `dev`, `test`, `prod` | Deployment environment |
| `region` | `ca-central-1` | AWS region |
| `region_short_name` | `cc1` | Short region identifier |

Use these names in Terraform expressions:

```hcl
var.application
var.env
var.region
var.region_short_name
```

## Standard Name Structure

For regional resources:

```text
<application>-<resource>-<environment>-<region-short-name>
```

Examples:

```text
fidelity-vpc-dev-ue
fidelity-alb-dev-ue
fidelity-rds-sg-dev-ue
fidelity-cluster-dev-ue
```

For application resources that do not require environment separation:

```text
<application>-<resource>
```

Examples:

```text
fidelity-store-api
fidelity-store-web
fidelity-store/DATABASE_URL
```

For resources that require global uniqueness:

```text
<application>-<resource>-<account-id>-<region-short-name>
```

Example:

```text
fidelity-db-migrations-326730685162-ue
```

## Component Naming

| Component | Naming pattern | Example |
|---|---|---|
| VPC | `<application>-vpc-<env>-<region>` | `fidelity-vpc-dev-ue` |
| Public subnet | `<purpose>-subnet-<AZ>` | `pub-subnet-1a` |
| Private subnet | `<purpose>-subnet-<AZ>` | `ecs-subnet-1a` |
| Database subnet | `<purpose>-subnet-<AZ>` | `lb-subnet-1a` |
| ALB | `<application>-alb-<env>-<region>` | `fidelity-alb-dev-ue` |
| NLB | `<application>-nlb-<env>-<region>` | `fidelity-nlb-dev-ue` |
| CloudFront | `<application>-cloudfront-<env>-<region>` | `fidelity-cloudfront-dev-ue` |
| ECS cluster | `<application>-cluster-<env>-<region>` | `fidelity-cluster-dev-ue` |
| ECS API service | `<application>-store-api` | `fidelity-store-api` |
| ECS web service | `<application>-store-web` | `fidelity-store-web` |
| ECS container | `api` or `web` | `api` |
| RDS identifier | `db-<application>-rds-pg-<env>-<region>` | `db-fidelity-rds-pg-dev-ue` |
| RDS subnet group | `db-<application>-rds-subnet-group-<env>-<region>` | `db-fidelity-rds-subnet-group-dev-ue` |
| RDS security group | `<application>-rds-sg-<env>-<region>` | `fidelity-rds-sg-dev-ue` |
| CloudWatch API logs | `/ecs/<application>-store-api` | `/ecs/fidelity-store-api` |
| CloudWatch web logs | `/ecs/<application>-store-web` | `/ecs/fidelity-store-web` |
| Secrets Manager | `<application>-store/<secret>` | `fidelity-store/DATABASE_URL` |
| S3 migration bucket | `<application>-db-migrations-<account-id>-<region>` | `fidelity-db-migrations-326730685162-ue` |
| ECR API repository | `<application>-ecr-repo-api-be-<env>-<region>` | `fidelity-ecr-repo-api-be-dev-ue` |
| ECR web repository | `<application>-ecr-repo-fe-<env>-<region>` | `fidelity-ecr-repo-fe-dev-ue` |

## Terraform Resource Names

Terraform resource names use lowercase snake_case.

```hcl
resource "aws_db_instance" "application" {}
resource "aws_secretsmanager_secret" "database_url" {}
resource "aws_s3_bucket" "db_migrations" {}
module "ecs_service_api" {}
```

Use a resource name that describes the Terraform responsibility, not the AWS-generated name.

## Tags

Apply `var.common_tags` to taggable resources and add a resource-specific `name` or `Name` tag.

```hcl
tags = merge(var.common_tags, {
  name = local.alb_name
})
```

Required tags:

| Tag | Description |
|---|---|
| `managed_by_terraform` | Identifies Terraform-managed resources |
| `application_name` | Application identifier |
| `location` | Human-readable location description |
| `notification_contact` | Resource owner or notification contact |
| `terraform_module_version` | Infrastructure convention or module version |
| `Name` or `name` | AWS or module resource name |

Use lowercase tag keys unless the AWS service or existing module requires `Name` or a specific key.

## Region Short Names

| Region | Short name |
|---|---|
| `us-east-1` | `ue` |
| `us-east-2` | `ue2` |
| `us-west-1` | `uw1` |
| `us-west-2` | `uw2` |
| `ca-central-1` | `cc1` |
| `eu-west-1` | `ew1` |
| `ap-southeast-1` | `ase1` |

Define an entry here before deploying to a new region. The short name must remain stable after resources are created.

## Environment Names

Use short, stable environment values:

| Environment | Value |
|---|---|
| Development | `dev` |
| Test | `test` |
| Staging | `stg` |
| Production | `prod` |

Do not use display names such as `Development` or `Production Environment` in resource names.

## Database Names

- PostgreSQL database name: `fidelity_store`
- RDS identifier: starts with `db-`
- Secrets Manager secret: `<application>-store/DATABASE_URL`
- Migration bucket: `<application>-db-migrations-<account-id>-<region-short-name>`
- Migration S3 keys:
  - `migration.sql`
  - `prisma-migrations.sql`

For another application or environment, use the existing variables instead of duplicating literals.

## IAM Names

IAM role names should preserve the role purpose:

```text
bmo-store-api-execution
bmo-store-api-task
bmo-store-web-execution
bmo-store-web-task
```

Inline IAM policy names use Terraform resource names or stable purpose names:

```text
fidelity-store-api-logs-dev-ue
fidelity-database-url
fidelity-api-migrations-s3
```

## New Account or Region Checklist

1. Set `application`.
2. Set `env`.
3. Set `region` and `region_short_name`.
4. Update account-specific IAM role ARNs.
5. Update account-specific ECR image references.
6. Update Secrets Manager ARNs and names.
7. Create migration and ledger files for a fresh database.
8. Run Terraform format and validation.
9. Review the generated plan before apply.

## Name Stability

Changing an AWS resource name or Terraform `identifier` can destroy or replace the resource.

Review these fields carefully before apply:

- `aws_db_instance.identifier`
- `aws_s3_bucket.bucket`
- ECS cluster or service names
- Load balancer names
- IAM role names
- Secrets Manager names
- RDS subnet group names

## Recommended Formatting

Use lowercase literals and stable hyphenated names:

```hcl
name = "${var.application}-<resource>-${var.env}-${var.region_short_name}"
```

Avoid:

- Repeated hardcoded account IDs
- Repeated hardcoded regions
- Repeated hardcoded application names
- Spaces or underscores in AWS physical names
- Mutable generated names as long-term identifiers
- Mixing environment names in the middle of the name structure
