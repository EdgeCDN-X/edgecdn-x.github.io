locals {
  civo_clusters = {
    "pmcdn-fra1" = {
      region       = "fra1"
      continent    = "EU"
      geo_default  = true
      network_name = "pmcdn-fra1"
      network_cidr = "192.168.100.0/24"
      cluster_name = "pmcdn-fra1"
      cluster_type = "k3s"
      k8s_version  = "1.36.7-k3s1"
      applications = []
      cni          = "flannel"
      pools = {
        default = {
          label      = "default"
          size       = "g4s.kube.large"
          node_count = 1
        }
      }
    }
    "pmcdn-jkt1" = {
      region       = "jkt1"
      continent    = "AS,OC"
      geo_default  = false
      network_name = "pmcdn-jkt1"
      network_cidr = "192.168.101.0/24"
      cluster_name = "pmcdn-jkt1"
      cluster_type = "k3s"
      k8s_version  = "1.36.7-k3s1"
      applications = []
      cni          = "flannel"
      pools = {
        default = {
          label      = "default"
          size       = "g4s.kube.large"
          node_count = 1
        }
      }
    }
    "pmcdn-nyc1" = {
      region       = "nyc1"
      continent    = "NA,SA"
      geo_default  = false
      network_name = "pmcdn-nyc1"
      network_cidr = "192.168.102.0/24"
      cluster_name = "pmcdn-nyc1"
      cluster_type = "k3s"
      k8s_version  = "1.36.7-k3s1"
      applications = []
      cni          = "flannel"
      pools = {
        default = {
          label      = "default"
          size       = "g4s.kube.large"
          node_count = 1
        }
      }
    }
  }
}


module "civo_k8s" {
  source   = "./modules/civo-k8s"
  for_each = local.civo_clusters

  region       = each.value.region
  network_name = each.value.network_name
  network_cidr = each.value.network_cidr
  cluster_name = each.value.cluster_name
  cluster_type = each.value.cluster_type
  k8s_version  = each.value.k8s_version
  applications = each.value.applications
  cni          = each.value.cni
  pools        = each.value.pools
}

locals {
  # Disable the gateway and apply before removing a cluster and its providers.
  gateway_clusters = {
    for name, cluster in local.civo_clusters : name => cluster
  }
  kubeconfigs = {
    for name, cluster in module.civo_k8s : name => yamldecode(cluster.kubeconfig)
  }
  kube_contexts = {
    for name, config in local.kubeconfigs : name => one([
      for context in config.contexts : context.context if context.name == config["current-context"]
    ])
  }
  kube_clusters = {
    for name, config in local.kubeconfigs : name => one([
      for cluster in config.clusters : cluster.cluster if cluster.name == local.kube_contexts[name].cluster
    ])
  }
  kube_users = {
    for name, config in local.kubeconfigs : name => one([
      for user in config.users : user.user if user.name == local.kube_contexts[name].user
    ])
  }
}

provider "helm" {
  alias    = "cluster"
  for_each = local.civo_clusters

  kubernetes = {
    host                   = local.kube_clusters[each.key].server
    cluster_ca_certificate = base64decode(local.kube_clusters[each.key]["certificate-authority-data"])
    client_certificate     = try(base64decode(local.kube_users[each.key]["client-certificate-data"]), null)
    client_key             = try(base64decode(local.kube_users[each.key]["client-key-data"]), null)
    token                  = try(local.kube_users[each.key].token, null)
  }
}

provider "kubectl" {
  alias    = "cluster"
  for_each = local.civo_clusters

  host                   = local.kube_clusters[each.key].server
  cluster_ca_certificate = base64decode(local.kube_clusters[each.key]["certificate-authority-data"])
  client_certificate     = try(base64decode(local.kube_users[each.key]["client-certificate-data"]), null)
  client_key             = try(base64decode(local.kube_users[each.key]["client-key-data"]), null)
  token                  = try(local.kube_users[each.key].token, null)
  load_config_file       = false
}

provider "kubernetes" {
  alias    = "cluster"
  for_each = local.civo_clusters

  host                   = local.kube_clusters[each.key].server
  cluster_ca_certificate = base64decode(local.kube_clusters[each.key]["certificate-authority-data"])
  client_certificate     = try(base64decode(local.kube_users[each.key]["client-certificate-data"]), null)
  client_key             = try(base64decode(local.kube_users[each.key]["client-key-data"]), null)
  token                  = try(local.kube_users[each.key].token, null)
}

resource "kubectl_manifest" "nginx_s3_credentials" {
  for_each = local.gateway_clusters
  provider = kubectl.cluster[each.key]

  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Secret"
    metadata = {
      name      = "nginx-s3-credentials"
      namespace = "default"
    }
    type = "Opaque"
    data = {
      access-key = base64encode(digitalocean_spaces_key.read_only.access_key)
      secret-key = base64encode(digitalocean_spaces_key.read_only.secret_key)
    }
  })
}

locals {
  # Included inside "location @s3" by the gateway image; surfaces cache HIT/MISS to clients.
  nginx_s3_location_conf = "add_header X-Cache-Status $upstream_cache_status always;\n"
}

resource "kubectl_manifest" "nginx_s3_gateway_config" {
  for_each = local.gateway_clusters
  provider = kubectl.cluster[each.key]

  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "ConfigMap"
    metadata = {
      name      = "nginx-s3-gateway-config"
      namespace = "default"
    }
    data = {
      "s3_location.conf.template" = local.nginx_s3_location_conf
    }
  })
}

resource "helm_release" "nginx_s3" {
  for_each = local.gateway_clusters
  provider = helm.cluster[each.key]

  name       = "nginx-s3"
  namespace  = "default"
  repository = "https://raw.githubusercontent.com/olopost/chartrepo/master"
  chart      = "nginx-s3"
  version    = "0.2.1"

  postrender = {
    binary_path = "${path.module}/scripts/nginx-s3-postrender.sh"
  }

  values = [yamlencode({
    service = {
      type = "LoadBalancer"
      port = 80
    }
    podAnnotations = {
      "spaces-key-id"           = sha256(digitalocean_spaces_key.read_only.id)
      "gateway-config-checksum" = sha256(local.nginx_s3_location_conf)
    }
    nginx = {
      s3 = {
        bucketName = digitalocean_spaces_bucket.hello_world.name
        accessKey  = null
        secretKey  = null
        region     = digitalocean_spaces_bucket.hello_world.region
        awsregion  = digitalocean_spaces_bucket.hello_world.region
        style      = "virtual"
        server = {
          host = "${digitalocean_spaces_bucket.hello_world.region}.digitaloceanspaces.com"
        }
      }
      extraEnvs = [
        {
          name = "AWS_ACCESS_KEY_ID"
          valueFrom = {
            secretKeyRef = {
              name = "nginx-s3-credentials"
              key  = "access-key"
            }
          }
        },
        {
          name = "AWS_SECRET_ACCESS_KEY"
          valueFrom = {
            secretKeyRef = {
              name = "nginx-s3-credentials"
              key  = "secret-key"
            }
          }
        }
      ]
    }
  })]

  depends_on = [
    kubectl_manifest.nginx_s3_credentials,
    kubectl_manifest.nginx_s3_gateway_config,
  ]
}

# The chart has no service.annotations value, so ExternalDNS routing
# annotations are managed separately via server-side apply.
resource "kubernetes_annotations" "nginx_s3_dns" {
  for_each = local.gateway_clusters
  provider = kubernetes.cluster[each.key]

  api_version = "v1"
  kind        = "Service"
  metadata {
    name      = helm_release.nginx_s3[each.key].name
    namespace = helm_release.nginx_s3[each.key].namespace
  }

  annotations = merge(
    {
      "external-dns.kubernetes.io/hostname"                         = var.cdn_hostname
      "external-dns.kubernetes.io/ttl"                              = "60"
      "external-dns.kubernetes.io/set-identifier"                   = each.key
      "external-dns.kubernetes.io/webhook-edgecdnx-routing"         = "geo"
      "external-dns.kubernetes.io/webhook-edgecdnx-continents"      = each.value.continent
      "external-dns.kubernetes.io/webhook-edgecdnx-health-endpoint" = "/health"
      "external-dns.kubernetes.io/webhook-edgecdnx-health-protocol" = "http"
      "external-dns.kubernetes.io/webhook-edgecdnx-health-port"     = "80"
    },
    each.value.geo_default ? {
      "external-dns.kubernetes.io/webhook-edgecdnx-geo-default" = "true"
    } : {}
  )
}

resource "local_file" "kubeconfig" {
  for_each = local.gateway_clusters
  filename = "${path.module}/kubeconfigs/${each.key}.yaml"
  content  = module.civo_k8s[each.key].kubeconfig
}