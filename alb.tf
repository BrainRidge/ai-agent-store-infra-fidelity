################################################################################
# Internal ALB (origin for CloudFront via VPC origin, target of the NLB)
#   /api/* -> scotia-ai-store-api (4000)
#   /*     -> scotia-ai-store-web (3000)
################################################################################

module "alb" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//alb?ref=v1.0.0"

  name               = local.alb_name
  load_balancer_type = "application"
  internal           = true
cfgt v c vcewsd xx 
  vpc_id       = module.vpc.vpc_id
  subnets      = module.vpc.database_subnets
  idle_timeout = var.alb_idle_timeout

  enable_deletion_protection = false

  # CloudFront VPC origin ENIs and the NLB both live inside the VPC
  create_security_group = true
  security_group_name   = local.sg_alb_name
  security_group_ingress_rules = {
    http_vpc = {
      from_port   = var.alb_listener_port
      to_port     = var.alb_listener_port
      ip_protocol = "tcp"
      description = "HTTP from within the VPC (CloudFront VPC origin, NLB)"
      cidr_ipv4   = local.vpc_cidr
    }
  }
  security_group_egress_rules = {
    vpc_all = {
      ip_protocol = "-1"
      description = "To ECS tasks within the VPC"
      cidr_ipv4   = local.vpc_cidr
    }
  }

  listeners = {
    http = {
      port     = var.alb_listener_port
      protocol = "HTTP"

      fixed_response = {
        content_type = "text/plain"
        message_body = "Not found"
        status_code  = "404"
      }

      # /api/* is defined below as aws_lb_listener_rule.api (needs a URL rewrite)
      rules = {
        web = {
          priority   = 100
          actions    = [{ type = "forward", target_group_key = "web" }]
          conditions = [{ path_pattern = { values = ["/*"] } }]
        }
      }
    }
  }

  # ECS registers task IPs itself, so no attachments are created here
  target_groups = {
    api = {
      name                 = local.alb_tg_name_api
      protocol             = "HTTP"
      port                 = var.api_container_port
      target_type          = "ip"
      deregistration_delay = var.alb_deregistration_delay

      health_check = {
        enabled             = true
        path                = var.api_health_check_path
        port                = "traffic-port"
        protocol            = "HTTP"
        matcher             = "200"
        interval            = 30
        timeout             = 5
        healthy_threshold   = 2
        unhealthy_threshold = 3
      }
    }

    web = {
      name                 = local.alb_tg_name_web
      protocol             = "HTTP"
      port                 = var.web_container_port
      target_type          = "ip"
      deregistration_delay = var.alb_deregistration_delay

      health_check = {
        enabled             = true
        path                = var.web_health_check_path
        port                = "traffic-port"
        protocol            = "HTTP"
        matcher             = "200"
        interval            = 30
        timeout             = 5
        healthy_threshold   = 2
        unhealthy_threshold = 3
      }
    }
  }

  tags = merge(var.common_tags, { name = local.alb_name })
}

################################################################################
# /api/* -> API, with /api stripped (the API serves /health/ready, not /api/health/ready).
# Kept outside the module: br-terraform-aws-modules//alb v1.0.0 has no `transform` support.
################################################################################

moved {
  from = module.alb.aws_lb_listener_rule.this["http/api"]
  to   = aws_lb_listener_rule.api
}

resource "aws_lb_listener_rule" "api" {
  listener_arn = module.alb.listeners["http"].arn
  priority     = 10

  action {
    type             = "forward"
    target_group_arn = module.alb.target_groups["api"].arn
  }

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }

  transform {
    type = "url-rewrite"

    url_rewrite_config {
      rewrite {
        regex   = "^/api/(.*)$"
        replace = "/$1"
      }
    }
  }

  tags = merge(var.common_tags, {
    name                    = local.alb_name
    "terraform-aws-modules" = "alb"
  })
}
