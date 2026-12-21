# Overview

![EdgeCDN-X logo](assets/logo.png)

EdgeCDN-X is an open-core platform for Kubernetes-native DNS and distributed content delivery. Use EdgeCDN-X DNS independently, or use it as the routing layer for a CDN.

## Open core

The open-source core includes the [EdgeCDN-X controller and CRDs](https://github.com/EdgeCDN-X/edgecdnx-controller), the [CoreDNS plugin](https://github.com/EdgeCDN-X/edgecdnx-plugin), and the [healthchecker](https://github.com/EdgeCDN-X/healthchecker). Kubernetes resources describe projects, zones, records, locations, and health checks. The controller also supports synchronizing resources to downstream clusters.

The CoreDNS plugin supports simple records, weighted and round-robin routing, failover, geolocation, and prefix-based routing. It uses location selectors and health information to select destinations.

## Complete platform

The closed-source end-to-end solution adds a UI and API, distributed caching, analytics, and monitoring. The caching layer is built on [Apache APISIX](https://apisix.apache.org/).

APISIX caching supports HTTP(S) and S3-compatible origins, query-parameter filtering, service-wide cache purge generations, and signed URLs with optional prefix sessions. The [APISIX plugins project](https://github.com/EdgeCDN-X/apisix-plugins) documents the S3 gateway, query filter, and secure-urls plugins.

Visit the [website](https://edgecdnx.com), [portal](https://portal.edgecdnx.com), or [demo portal](https://portal.demo.edgecdnx.com). For deployment questions, [contact us](contact.md).

## Get started

- [Getting started and architecture](getting-started.md)
- [Deploy standalone DNS locally with kind](standalone-dns-deployment.md)
- [Define projects](user-guide/defining-projects.md), [zones and records](user-guide/defining-zones-and-records.md), and [locations](user-guide/defining-locations.md)
- [Configure ExternalDNS](user-guide/configuring-external-dns.md), or try the [public two-cluster kind test](https://github.com/EdgeCDN-X/edgecdnx-external-dns-webhook/blob/main/e2e/README.md)