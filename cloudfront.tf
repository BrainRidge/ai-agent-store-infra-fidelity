################################################################################
# CloudFront -> internal ALB via VPC origin (no public load balancer needed)
################################################################################

module "cloudfront" {
  source = "git::ssh://git@github.com/BrainRidge/br-terraform-aws-modules.git//cloudfront?ref=v1.0.0"

  comment             = local.cloudfront_name
  enabled             = true
  is_ipv6_enabled     = true
  price_class         = var.cloudfront_price_class
  wait_for_deployment = false

  create_vpc_origin = true
  vpc_origin = {
    alb = {
      name                   = local.cloudfront_vpc_origin_name
      arn                    = module.alb.arn
      http_port              = var.alb_listener_port
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols = {
        items    = ["TLSv1.2"]
        quantity = 1
      }
    }
  }

  origin = {
    alb = {
      domain_name = module.alb.dns_name
      vpc_origin_config = {
        vpc_origin               = "alb"
        origin_read_timeout      = 30
        origin_keepalive_timeout = 5
      }
    }
  }

  # Dynamic app + API: no caching, forward everything except Host
  default_cache_behavior = {
    target_origin_id           = "alb"
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    use_forwarded_values       = false
    cache_policy_name          = "Managed-CachingDisabled"
    origin_request_policy_name = "Managed-AllViewerExceptHostHeader"
  }

  # Static assets: cache at the edge
  ordered_cache_behavior = [
    for path in ["/assets/*", "/content-assets/*"] : {
      path_pattern           = path
      target_origin_id       = "alb"
      viewer_protocol_policy = "redirect-to-https"
      allowed_methods        = ["GET", "HEAD"]
      cached_methods         = ["GET", "HEAD"]
      compress               = true
      use_forwarded_values   = false
      cache_policy_name      = "Managed-CachingOptimized"
    }
  ]

  viewer_certificate = {
    cloudfront_default_certificate = true
    minimum_protocol_version       = "TLSv1" # AWS forces this for the default *.cloudfront.net certificate
  }

  tags = merge(var.common_tags, { name = local.cloudfront_name })
}

################################################################################
# CloudFront VPC origin security group
# Created and owned by CloudFront when the VPC origin is created; only the rule is
# managed here. Temporary: allow all inbound TCP until it is narrowed down.
################################################################################

data "aws_security_group" "cloudfront_vpc_origin" {
  vpc_id = module.vpc.vpc_id

  filter {
    name   = "group-name"
    values = ["CloudFront-VPCOrigins-Service-SG"]
  }

  depends_on = [module.cloudfront]
}

# Rule was added from the console; adopt it rather than create a duplicate
import {
  to = aws_vpc_security_group_ingress_rule.cloudfront_vpc_origin_all
  id = "sgr-03bb9a5039133d09d"
}

resource "aws_vpc_security_group_ingress_rule" "cloudfront_vpc_origin_all" {
  security_group_id = data.aws_security_group.cloudfront_vpc_origin.id
  ip_protocol       = "tcp"
  from_port         = 0
  to_port           = 65535
  cidr_ipv4         = "0.0.0.0/0"
}

# The ALB security group must allow the CloudFront VPC origin SG itself: its traffic
# is not matched by the VPC CIDR rule, so without this every request times out (504).
# Lives here, not in module.alb, because the SG only exists once the VPC origin does.
resource "aws_vpc_security_group_ingress_rule" "alb_from_cloudfront" {
  security_group_id            = module.alb.security_group_id
  description                  = "HTTP from the CloudFront VPC origin"
  ip_protocol                  = "tcp"
  from_port                    = var.alb_listener_port
  to_port                      = var.alb_listener_port
  referenced_security_group_id = data.aws_security_group.cloudfront_vpc_origin.id

  tags = merge(var.common_tags, { name = "${local.sg_alb_name}-from-cloudfront" })
}

output "cloudfront_url" {
  description = "Public URL of the app"
  value       = "https://${module.cloudfront.cloudfront_distribution_domain_name}"
}
