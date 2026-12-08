################################################################################
# VPC Module
################################################################################

module "vpc" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//vpc?ref=v1.0.0"

  name = local.vpc_name
  cidr = local.vpc_cidr

  azs              = local.azs
  private_subnets  = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 3, k)]
  public_subnets   = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 3, k + 3)]
  database_subnets = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 3, k + 6)]

  private_subnet_names  = var.private_subnet_names
  public_subnet_names   = var.public_subnet_names
  database_subnet_names = var.database_subnet_names


  create_database_subnet_group  = var.create_database_subnet_group
  manage_default_network_acl    = var.manage_default_network_acl
  manage_default_route_table    = var.manage_default_route_table
  manage_default_security_group = var.manage_default_security_group

  enable_dns_hostnames = var.enable_dns_hostnames
  enable_dns_support   = var.enable_dns_support

  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway

  enable_dhcp_options              = var.enable_dhcp_options
  dhcp_options_domain_name         = var.dhcp_options_domain_name
  dhcp_options_domain_name_servers = var.dhcp_options_domain_name_servers

  # VPC Flow Logs (Cloudwatch log group and IAM role will be created)
  vpc_flow_log_iam_role_name            = local.vpc_flow_log_iam_role_name
  vpc_flow_log_iam_role_use_name_prefix = var.vpc_flow_log_iam_role_use_name_prefix
  enable_flow_log                       = true
  create_flow_log_cloudwatch_log_group  = var.create_flow_log_cloudwatch_log_group
  create_flow_log_cloudwatch_iam_role   = var.create_flow_log_cloudwatch_iam_role
  flow_log_max_aggregation_interval     = var.flow_log_max_aggregation_interval

  tags = merge(var.common_tags, { name = local.vpc_name })
}

################################################################################
# VPC Endpoint
################################################################################

module "vpc_endpoints" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//vpc-endpoint?ref=v1.0.0"

  vpc_id = module.vpc.vpc_id

  create_security_group      = true
  security_group_name_prefix = "${local.vpce_security_group_name}-vpc-endpoints-"
  security_group_description = "VPC endpoint security group"
  security_group_rules = {
    ingress_vpc_cidr = {
      type        = "ingress"
      from_port   = 0
      to_port     = 65535
      protocol    = "-1"
      description = "Opening port for VPC CIDR"
      cidr_blocks = [local.vpc_cidr]
    }
    egress_all = {
      type        = "egress"
      from_port   = 0
      to_port     = 65535
      protocol    = "-1"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  endpoints = {

    ecr_api = {
      service             = "ecr.api"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = local.vpce_ecr_api }
    },
    ecr_dkr = {
      service             = "ecr.dkr"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = local.vpce_ecr_dkr }
    },
    logs = {
      service             = "logs"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = local.vpce_logs }
    },
    ssm = {
      service             = "ssm"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = local.vpce_ssm }
    },
    # Session Manager requires these additional interface endpoints in addition to `ssm`
    # if instances do not have reliable outbound internet access (NAT/IGW).
    ssmmessages = {
      service             = "ssmmessages"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = "${var.application}-${var.env}-ssmmessages-${var.region_short_name}" }
    },
    ec2messages = {
      service             = "ec2messages"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = "${var.application}-${var.env}-ec2messages-${var.region_short_name}" }
    },
    secretsmanager = {
      service             = "secretsmanager"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = local.vpce_secretsmanager }
    },
    # Bedrock endpoints (Interface)
    # - bedrock-runtime: required for InvokeModel/InvokeModelWithResponseStream
    # - bedrock: optional control plane APIs
    bedrock_runtime = {
      service             = "bedrock-runtime"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = "${var.application}-${var.env}-bedrock-runtime-${var.region_short_name}" }
    },
    bedrock = {
      service             = "bedrock"
      private_dns_enabled = true
      subnet_ids          = module.vpc.private_subnets
      policy              = data.aws_iam_policy_document.generic_endpoint_policy.json
      tags                = { Name = "${var.application}-${var.env}-bedrock-${var.region_short_name}" }
    },
    s3 = {
      service         = "s3"
      service_type    = "Gateway"
      route_table_ids = module.vpc.private_route_table_ids
      policy          = data.aws_iam_policy_document.s3_endpoint_policy.json
      tags            = { Name = local.s3_vpce }
    },
  }

}
