variable "cdn_hostname" {
  description = "Hostname announced by the S3 gateways through ExternalDNS."
  type        = string
  default     = "pmcdn.tbotech.sk"
}

variable "edgecdnx_api_url" {
  description = "EdgeCDN-X API URL."
  type        = string
  default     = "https://api.edgecdnx.com"
}

variable "edgecdnx_project_id" {
  description = "EdgeCDN-X project ID owning the DNS zone."
  type        = string
}

variable "edgecdnx_api_key" {
  description = "EdgeCDN-X project-scoped API key with zone read/update permissions."
  type        = string
  sensitive   = true
}

locals {
  external_dns_namespace = "external-dns"
  edgecdnx_webhook_port  = 8080
}

resource "kubectl_manifest" "external_dns_namespace" {
  for_each = local.gateway_clusters
  provider = kubectl.cluster[each.key]

  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Namespace"
    metadata = {
      name = local.external_dns_namespace
    }
  })
}

resource "kubectl_manifest" "edgecdnx_api_key" {
  for_each = local.gateway_clusters
  provider = kubectl.cluster[each.key]

  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Secret"
    metadata = {
      name      = "edgecdnx-api-key"
      namespace = local.external_dns_namespace
    }
    type = "Opaque"
    data = {
      apiKey = base64encode(var.edgecdnx_api_key)
    }
  })

  depends_on = [kubectl_manifest.external_dns_namespace]
}

resource "helm_release" "external_dns" {
  for_each = local.gateway_clusters
  provider = helm.cluster[each.key]

  name       = "external-dns"
  namespace  = local.external_dns_namespace
  repository = "https://kubernetes-sigs.github.io/external-dns/"
  chart      = "external-dns"
  version    = "1.24.0"

  values = [yamlencode({
    sources  = ["service"]
    policy   = "sync"
    registry = "txt"
    # Each cluster publishes the same hostname, so owner id and prefix must be distinct.
    txtOwnerId = each.key
    txtPrefix  = "${each.key}-"
    interval   = "30s"

    provider = {
      name = "webhook"
      webhook = {
        image = {
          repository = "ghcr.io/edgecdn-x/edgecdnx-external-dns-webhook"
          tag        = "1.0.1"
        }
        env = [
          { name = "EDGECDNX_API_URL", value = var.edgecdnx_api_url },
          { name = "EDGECDNX_PROJECT_ID", value = var.edgecdnx_project_id },
          {
            name = "EDGECDNX_API_KEY"
            valueFrom = {
              secretKeyRef = {
                name = "edgecdnx-api-key"
                key  = "apiKey"
              }
            }
          },
          # The chart probes the sidecar on 8080, so listen there instead of the default 8888.
          { name = "WEBHOOK_LISTEN_ADDRESS", value = "0.0.0.0:${local.edgecdnx_webhook_port}" },
        ]
      }
    }

    extraArgs = {
      "webhook-provider-url" = "http://localhost:${local.edgecdnx_webhook_port}"
      # Civo LBs expose both an IP and a hostname; without this ExternalDNS also
      # emits a CNAME, which the webhook rejects for geo routing (A/AAAA only).
      "resolve-service-load-balancer-hostname" = true
    }
  })]

  depends_on = [kubectl_manifest.edgecdnx_api_key]
}
