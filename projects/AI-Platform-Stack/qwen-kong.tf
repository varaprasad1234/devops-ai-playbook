# ==========================================================
# QWEN KONG BASIC AUTH PLUGIN
# ==========================================================

#resource "kubernetes_manifest" "qwen_basic_auth" {
#  manifest = {
#    apiVersion = "configuration.konghq.com/v1"
#    kind       = "KongPlugin"

#    metadata = {
#      name      = "qwen-basic-auth"
#      namespace = "qwen"
#    }

#    plugin = "basic-auth"

#    config = {
#      hide_credentials = true
#    }
#  }

#  depends_on = [
#    helm_release.kong
#  ]
#}

# ==========================================================
# QWEN KONG RATE LIMITING
# ==========================================================

#resource "kubernetes_manifest" "qwen_rate_limit" {
#  manifest = {
#    apiVersion = "configuration.konghq.com/v1"
#    kind       = "KongPlugin"

#    metadata = {
#      name      = "qwen-rate-limit"
#      namespace = "qwen"
#    }

#    plugin = "rate-limiting"

#    config = {
#      minute              = 30
#      hour                = 1000
#      policy              = "local"
#      limit_by            = "consumer"
#      fault_tolerant      = true
#      hide_client_headers = false
#    }
#  }

#  depends_on = [
#    helm_release.kong
#  ]
#}
