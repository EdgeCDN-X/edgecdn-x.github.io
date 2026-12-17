variable "spaces_bucket_name" {
  description = "Globally unique name for the DigitalOcean Space."
  type        = string
}

variable "spaces_region" {
  description = "DigitalOcean region for the Space."
  type        = string
  default     = "fra1"
}

resource "digitalocean_spaces_bucket" "hello_world" {
  name   = var.spaces_bucket_name
  region = var.spaces_region
  acl    = "private"
}

resource "digitalocean_spaces_bucket_object" "hello_world" {
  region        = digitalocean_spaces_bucket.hello_world.region
  bucket        = digitalocean_spaces_bucket.hello_world.name
  key           = "hello-world.html"
  content       = "Hello, world!\n"
  content_type  = "text/html"
  cache_control = "max-age=86400"
  acl           = "public-read"
}

resource "digitalocean_spaces_key" "read_only" {
  name = "${var.spaces_bucket_name}-read-only"

  grant {
    bucket     = digitalocean_spaces_bucket.hello_world.name
    permission = "read"
  }
}

