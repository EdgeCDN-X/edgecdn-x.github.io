---
title: "Build Your Own Private CDN for S3"
description: "Build a small multi-region CDN with NGINX S3 Gateway and EdgeCDN-X."
slug: build-your-own-private-cdn-for-s3
date: 2026-12-17
cover: media/private-s3-cdn-cover.png
---

Put a file in an S3 bucket in Frankfurt and you can serve it to someone in Jakarta. But every download still has to travel from Frankfurt. Uploading the file was easy; getting it closer to the people reading it is where this project starts.

A content delivery network (CDN) addresses this by caching files closer to readers and directing requests to those caches. We can build a simple version with NGINX S3 Gateway handling the files and EdgeCDN-X DNS choosing a regional gateway. Here, "private" means infrastructure we control, not access-restricted content.

![Architecture showing EdgeCDN-X DNS directing readers to NGINX S3 Gateway caches on Civo Kubernetes in Frankfurt, Jakarta, and New York, with cache misses fetched from a single DigitalOcean Spaces origin in Frankfurt.](media/private-s3-cdn-architecture.png)

## Put NGINX S3 Gateway near the readers

We provision three single-node Kubernetes clusters on Civo: one in Frankfurt, one in Jakarta, and one in New York. Each runs NGINX S3 Gateway behind a Kubernetes LoadBalancer Service. Civo's [current pricing lists free data transfer](https://www.civo.com/pricing#data-transfer), which makes it an appealing host for the caches. Origin storage and transfer costs still need to be accounted for separately.

For storage, this project uses DigitalOcean Spaces, which provides an S3-compatible interface. All three gateways are configured with the same bucket, region, and storage endpoint. A bucket-scoped, read-only key lets them retrieve objects; Kubernetes Secrets supply the credentials to the containers.

There is no bucket replication job. The gateways pull content when someone asks for it.

Imagine a reader requesting `/hello-world.html` through the Jakarta gateway. If the file is not cached, NGINX retrieves it from Spaces in Frankfurt, returns it to the reader, and keeps a cached copy. A subsequent request can be answered in Jakarta while that copy remains fresh.

Each location fills its cache independently. The cache lives on an `emptyDir` volume mounted at `/var/cache/nginx`, so replacing a Pod means filling it again.

The origin's cache headers tell NGINX how long a copy can remain fresh. Our example object sets `Cache-Control: max-age=86400`, allowing it to be cached for 24 hours. Updating the object in the bucket does not immediately invalidate copies already cached at the gateways.

Before trying the regional gateways, we need a baseline. We asked Globalping to fetch the object directly from Spaces using 50 probes around the world. The European probes averaged 68 ms; the 25 probes outside Europe averaged 523 ms.

The map tells the same story: green around Europe, with slower responses farther from Frankfurt. The file is only 14 bytes, so this test is about how long a request takes, not how much data the connection can carry.

![Globalping direct-origin test: European probes averaged 68 ms, while probes outside Europe averaged 523 ms.](media/globaping-digitalocean-direct.png)

## Give readers one address

At this point, there are three working gateways, but asking readers to choose one would rather defeat the purpose.

Instead, all three locations publish the same hostname. EdgeCDN-X DNS answers lookups according to a geographic policy: Europe goes to Frankfurt, Asia and Oceania to Jakarta, and the Americas to New York. Frankfurt is the default when no geographic match is found. This is continent-based routing, not a guarantee of the lowest-latency gateway for every reader.

The reader uses one URL. DNS supplies a regional gateway address, and the browser connects to that gateway directly.

To wire this up, each cluster runs [ExternalDNS with the EdgeCDN-X webhook](https://github.com/EdgeCDN-X/edgecdnx-external-dns-webhook). ExternalDNS watches the gateway Service; annotations specify the shared hostname, geographic routing, assigned continents, and an HTTP health check at `/health`. The webhook publishes that configuration through the EdgeCDN-X API.

Each cluster gets its own ExternalDNS ownership identifier and TXT prefix, allowing the three clusters to manage their records under one hostname. The Frankfurt Service shows how the routing policy is attached to the gateway:

```console
$ kubectl get svc nginx-s3 -o yaml
apiVersion: v1
kind: Service
metadata:
  annotations:
    external-dns.kubernetes.io/hostname: pmcdn.tbotech.sk
    external-dns.kubernetes.io/set-identifier: pmcdn-fra1
    external-dns.kubernetes.io/ttl: "60"
    external-dns.kubernetes.io/webhook-edgecdnx-continents: EU
    external-dns.kubernetes.io/webhook-edgecdnx-geo-default: "true"
    external-dns.kubernetes.io/webhook-edgecdnx-health-endpoint: /health
    external-dns.kubernetes.io/webhook-edgecdnx-health-port: "80"
    external-dns.kubernetes.io/webhook-edgecdnx-health-protocol: http
    external-dns.kubernetes.io/webhook-edgecdnx-routing: geo
# Remaining Service fields omitted.
```

Once ExternalDNS has published the configuration, all three gateways appear as locations in the EdgeCDN-X dashboard. We can check that Frankfurt, Jakarta, and New York are registered and reporting healthy:

![EdgeCDN-X dashboard showing the Frankfurt, Jakarta, and New York gateway locations, all marked healthy.](media/edgecdnx-locations.png)

Opening Jakarta's health view shows its assignments to Asia and Oceania, along with probe results for the gateway. The `/health` checks feed into DNS routing: an endpoint marked unhealthy is excluded from new answers for that address family. Previously returned answers can still remain in DNS caches until their TTL expires.

![Jakarta location details showing Asia and Oceania routing attributes and successful HTTP health checks from two probe sources.](media/healthchecks.png)


## Follow the second request

The interesting request is the one after the cache has warmed. The first reader in Jakarta may still wait for Frankfurt. The next reader can get the same file without that origin fetch. That is how one bucket becomes a regional delivery service without maintaining three copies yourself.

The deployment adds an `X-Cache-Status` response header to make that difference visible. Here is a request to the shared hostname after the object has been cached:

```console
$ curl http://pmcdn.tbotech.sk/hello-world.html -v
* Host pmcdn.tbotech.sk:80 was resolved.
* IPv6: (none)
* IPv4: 212.2.247.230
*   Trying 212.2.247.230:80...
* Connected to pmcdn.tbotech.sk (212.2.247.230) port 80
> GET /hello-world.html HTTP/1.1
> Host: pmcdn.tbotech.sk
> User-Agent: curl/8.7.1
> Accept: */*
> 
* Request completely sent off
< HTTP/1.1 200 OK
< Server: nginx
< Date: Thu, 17 Dec 2026 08:40:13 GMT
< Content-Type: text/html
< Content-Length: 14
< Connection: keep-alive
< last-modified: Thu, 17 Dec 2026 08:29:32 GMT
< x-rgw-object-type: Normal
< etag: "746308829575e17c3331bbcb00c0898b"
< cache-control: max-age=86400
< vary: Origin, Access-Control-Request-Headers, Access-Control-Request-Method
< strict-transport-security: max-age=15552000; includeSubDomains; preload
< X-Cache-Status: HIT
< Accept-Ranges: bytes
< 
Hello, world!
```

`X-Cache-Status: HIT` confirms that NGINX served a cached copy. The `cache-control: max-age=86400` header shows its freshness lifetime. The request no longer needs to fetch the object from Frankfurt.

## The view from outside Frankfurt

With the regional caches warmed, we ran another Globalping test, this time against the shared hostname. The map is noticeably greener, including the sampled locations in North America and Japan that previously had to reach the Frankfurt origin.

![Globalping test through EdgeCDN-X DNS and the regional gateways, showing greener response-time markers in the sampled locations.](media/globalping-pmcdn.png)

The second run requested 10 probes rather than 50, so these screenshots are not a like-for-like benchmark or evidence of a particular percentage improvement. They do show the regional setup working alongside the cache-hit response above. A matched set of probes would be the next step for quantifying the difference.

We still have one source bucket. What changed is where readers collect the files: NGINX S3 Gateway caches them in each region, and EdgeCDN-X DNS directs requests to those gateways. This HTTP-only experiment uses single-node locations and disposable caches, but it demonstrates the delivery path without replicating the bucket.

To build the routing side, follow the [EdgeCDN-X ExternalDNS guide](https://edgecdn-x.github.io/user-guide/configuring-external-dns/) and connect your gateway Services to the same hostname.