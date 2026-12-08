################################################################################
# Single ECS cluster
################################################################################

module "ecs_cluster" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//cluster?ref=v1.0.0"

  cluster_name = local.ecs_cluster_name

  # Capacity provider strategy for the shared cluster
  fargate_capacity_providers = {
    FARGATE = {
      default_capacity_provider_strategy = {
        weight = var.fargate_weight
        base   = var.fargate_base
      }
    }
    FARGATE_SPOT = {
      default_capacity_provider_strategy = {
        weight = var.fargate_spot_weight
      }
    }
  }

  tags = merge(var.common_tags, { name = local.ecs_cluster_name })
}