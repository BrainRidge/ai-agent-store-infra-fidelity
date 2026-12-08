################################################################################
# Internal NLB pointing to the ALB (TCP 80 -> ALB 80)
# Gives the ALB static private IPs / a PrivateLink-capable front door.
################################################################################

module "nlb" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//alb?ref=v1.0.0"

  name               = local.nlb_name
  load_balancer_type = "network"
  internal           = true

  vpc_id  = module.vpc.vpc_id
  subnets = module.vpc.database_subnets

  enable_deletion_protection = false

  create_security_group = true
  security_group_name   = local.sg_nlb_name
  security_group_ingress_rules = {
    tcp_vpc = {
      from_port   = var.nlb_port
      to_port     = var.nlb_port
      ip_protocol = "tcp"
      description = "TCP from within the VPC"
      cidr_ipv4   = local.vpc_cidr
    }
  }
  security_group_egress_rules = {
    vpc_all = {
      ip_protocol = "-1"
      description = "To the ALB within the VPC"
      cidr_ipv4   = local.vpc_cidr
    }
  }

  listeners = {
    tcp = {
      port     = var.nlb_port
      protocol = "TCP"
      forward = {
        target_group_key = "alb"
      }
    }
  }

  target_groups = {
    alb = {
      name        = local.nlb_tg_name
      protocol    = "TCP"
      port        = var.alb_listener_port
      target_type = "alb"

      # ALB-type targets only support HTTP/HTTPS health checks
      health_check = {
        enabled             = true
        path                = var.web_health_check_path
        port                = "traffic-port"
        protocol            = "HTTP"
        matcher             = "200-399"
        interval            = 30
        timeout             = 10
        healthy_threshold   = 3
        unhealthy_threshold = 3
      }
    }
  }

  # Register the ALB as the NLB target
  additional_target_group_attachments = {
    alb = {
      target_group_key = "alb"
      target_id        = module.alb.arn
      port             = var.alb_listener_port
      target_type      = "alb"
    }
  }

  tags = merge(var.common_tags, { name = local.nlb_name })

  # The ALB listener must exist before it can be registered as a target
  depends_on = [module.alb]
}
