
variable "network_name" {
  description = "The ID of the Civo network to use"
  type        = string
}

variable "network_cidr" {
  description = "The CIDR of the Civo network to use"
  type        = string
}

variable "region" {
  description = "The Civo region to create resources in"
  type        = string
  default     = "FRA1"
}

variable "cluster_name" {
  description = "The name of the Civo Kubernetes cluster"
  type        = string
}

variable "cluster_type" {
  description = "The type of Civo Kubernetes cluster (k3s or k8s)"
  type        = string
  default     = "k3s"
}

variable "k8s_version" {
  description = "The version of Kubernetes to use for the Civo Kubernetes cluster"
  type        = string
  default     = "1.30.5-k3s1"
}

variable "applications" {
  description = "A list of applications to install on the Civo Kubernetes cluster"
  type        = list(string)
  default     = []
}

variable "cni" {
  description = "The CNI to use for the Civo Kubernetes cluster"
  type        = string
  default     = "flannel"
}

variable "pools" {
  description = "The node pools for the Civo Kubernetes cluster"
  type = map(object({
    label               = string
    size                = string
    node_count          = number
    public_ip_node_pool = optional(bool, false)
    labels              = optional(map(string), {})
    taints = optional(list(object({
      key    = string
      value  = string
      effect = string
    })), [])
  }))
}
