# =============================================================
# ALB Ingress fronting the Kong proxy
#
# Both application and Qwen traffic enter through the same ALB.
# ALB forwards traffic to Kong.
# Kong handles application-level routing and authentication.
# =============================================================

resource "kubernetes_ingress_v1" "kong_proxy" {
  wait_for_load_balancer = true

  metadata {
    name      = "kong-proxy"
    namespace = kubernetes_namespace.kong.metadata[0].name

    annotations = merge(
      {
        "alb.ingress.kubernetes.io/scheme"           = "internet-facing"
        "alb.ingress.kubernetes.io/target-type"      = "ip"
        "alb.ingress.kubernetes.io/healthcheck-path" = "/"
        "alb.ingress.kubernetes.io/group.name"       = "shared-alb"

        # ExternalDNS creates records for both hostnames
        "external-dns.alpha.kubernetes.io/hostname" = join(",", [
          local.app_hostname,
          local.qwen_hostname
        ])
      },
      var.enable_tls ? {
        "alb.ingress.kubernetes.io/listen-ports" = jsonencode([
          { HTTP = 80 },
          { HTTPS = 443 }
        ])
        "alb.ingress.kubernetes.io/certificate-arn" = local.certificate_arn
        "alb.ingress.kubernetes.io/ssl-redirect"    = "443"
        } : {
        "alb.ingress.kubernetes.io/listen-ports" = jsonencode([
          { HTTP = 80 }
        ])
      }
    )
  }

  spec {
    ingress_class_name = "alb"

    # Application hostname
    rule {
      host = local.app_hostname

      http {
        path {
          path      = "/"
          path_type = "Prefix"

          backend {
            service {
              name = "kong-kong-proxy"

              port {
                number = 80
              }
            }
          }
        }
      }
    }

    # Qwen hostname
    rule {
      host = local.qwen_hostname

      http {
        path {
          path      = "/"
          path_type = "Prefix"

          backend {
            service {
              name = "kong-kong-proxy"

              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }

  depends_on = [
    helm_release.kong,
    aws_acm_certificate_validation.this
  ]
}
