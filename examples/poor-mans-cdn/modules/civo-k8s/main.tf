terraform {
  required_providers {
    civo = {
      source  = "civo/civo"
      version = "1.5.0"
    }
  }
}

resource "civo_network" "k8s_net" {
  label   = var.network_name
  cidr_v4 = var.network_cidr
}

resource "civo_firewall" "k8s_fw" {
  name       = var.network_name
  network_id = civo_network.k8s_net.id
}

resource "civo_kubernetes_cluster" "k8s" {
  firewall_id        = civo_firewall.k8s_fw.id
  network_id         = civo_network.k8s_net.id
  name               = var.cluster_name
  write_kubeconfig   = true
  cluster_type       = var.cluster_type
  kubernetes_version = var.k8s_version
  applications       = join(",", var.applications)
  cni                = var.cni

  dynamic "pools" {
    for_each = var.pools
    content {
      label               = pools.key
      size                = pools.value.size
      node_count          = pools.value.node_count
      public_ip_node_pool = pools.value.public_ip_node_pool
      labels              = pools.value.labels

      dynamic "taint" {
        for_each = pools.value.taints
        content {
          key    = taint.value.key
          value  = taint.value.value
          effect = taint.value.effect
        }
      }
    }
  }
}


output "kubeconfig" {
  value = civo_kubernetes_cluster.k8s.kubeconfig
}

output "cluster" {
  value = civo_kubernetes_cluster.k8s
}

output "network" {
  value = civo_network.k8s_net.id
}
