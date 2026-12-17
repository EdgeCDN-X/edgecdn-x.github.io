#!/usr/bin/env bash
# Helm post-renderer for the nginx-s3 chart, which has no volume support.
# Mounts an emptyDir for the proxy cache and the gateway config snippet.
set -euo pipefail

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/all.yaml"

cat > "$tmp/patch.yaml" <<'PATCH'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-s3
spec:
  template:
    spec:
      volumes:
        - name: cache
          emptyDir: {}
        - name: gateway-config
          configMap:
            name: nginx-s3-gateway-config
      containers:
        - name: nginx-s3
          volumeMounts:
            - name: cache
              mountPath: /var/cache/nginx
            - name: gateway-config
              # The entrypoint renders this template into conf.d/gateway/s3_location.conf.
              mountPath: /etc/nginx/templates/gateway/s3_location.conf.template
              subPath: s3_location.conf.template
PATCH

cat > "$tmp/kustomization.yaml" <<'KUSTOMIZATION'
resources:
  - all.yaml
patches:
  - path: patch.yaml
KUSTOMIZATION

kubectl kustomize "$tmp"
