################################################################################
# ECR
################################################################################

module "ecr_api_be" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//ecr?ref=v1.0.0"

  create          = var.ecr_create
  repository_name = local.ecr_name_api_be

  repository_read_write_access_arns = [
    data.aws_caller_identity.current.arn
  ]
  create_lifecycle_policy = var.create_lifecycle_policy
  repository_lifecycle_policy = jsonencode({
    rules = [
      {
        rulePriority = var.ecr_lifecycle_rule_priority,
        description  = var.ecr_lifecycle_rule_description,
        selection = {
          tagStatus     = "tagged",
          tagPrefixList = var.ecr_lifecycle_tag_prefix_list,
          countType     = "imageCountMoreThan",
          countNumber   = var.ecr_lifecycle_count_number
        },
        action = {
          type = "expire"
        }
      }
    ]
  })

  repository_force_delete = var.repository_force_delete

  # MUTABLE so the app pipeline can move the `latest` tag to each new build.
  repository_image_tag_mutability = var.ecr_image_tag_mutability

  tags = merge(var.common_tags, { name = local.ecr_name_api_be })
}

################################################################################
# ECR Collector
################################################################################

/*module "ecr_collector" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//ecr?ref=v1.0.0"

  create          = var.ecr_create
  repository_name = "brainridge-store-collector"

  repository_read_write_access_arns = [
    data.aws_caller_identity.current.arn
  ]
  create_lifecycle_policy = var.create_lifecycle_policy
  repository_lifecycle_policy = jsonencode({
    rules = [{
      rulePriority = var.ecr_lifecycle_rule_priority
      description  = var.ecr_lifecycle_rule_description
      selection = {
        tagStatus     = "tagged"
        tagPrefixList = var.ecr_lifecycle_tag_prefix_list
        countType     = "imageCountMoreThan"
        countNumber   = var.ecr_lifecycle_count_number
      }
      action = {
        type = "expire"
      }
    }]
  })

  repository_force_delete         = var.repository_force_delete
  repository_image_tag_mutability = var.ecr_image_tag_mutability

  tags = merge(var.common_tags, { name = "brainridge-store-collector" })
}*/

module "ecr_fe" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//ecr?ref=v1.0.0"

  create          = var.ecr_create
  repository_name = local.ecr_name_fe

  repository_read_write_access_arns = [
    data.aws_caller_identity.current.arn
  ]
  create_lifecycle_policy = var.create_lifecycle_policy
  repository_lifecycle_policy = jsonencode({
    rules = [
      {
        rulePriority = var.ecr_lifecycle_rule_priority,
        description  = var.ecr_lifecycle_rule_description,
        selection = {
          tagStatus     = "tagged",
          tagPrefixList = var.ecr_lifecycle_tag_prefix_list,
          countType     = "imageCountMoreThan",
          countNumber   = var.ecr_lifecycle_count_number
        },
        action = {
          type = "expire"
        }
      }
    ]
  })

  repository_force_delete = var.repository_force_delete

  # MUTABLE so the app pipeline can move the `latest` tag to each new build.
  repository_image_tag_mutability = var.ecr_image_tag_mutability

  tags = merge(var.common_tags, { name = local.ecr_name_fe })
}
