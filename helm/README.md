# Monitoring Stack Helm Chart

This Helm chart deploys a complete monitoring and logging stack including Prometheus, Loki, Grafana, and Promtail.

## Prerequisites

- Kubernetes 1.20+
- Helm 3.14+
- kubectl configured to communicate with your cluster
- At least 120Gi of available storage

## Dependencies

This chart uses the following sub-charts:

- **prometheus** (v25.21.0) - Metrics collection and alerting
- **loki** (v6.6.2) - Log aggregation system
- **promtail** (v6.15.5) - Log shipping agent
- **grafana** (v7.3.9) - Visualization platform

## Installation

### Update Dependencies

Before installing, update the chart dependencies:

```bash
helm dependency update
```

### Install Chart

```bash
# Basic installation
helm install monitoring-stack . --namespace monitoring --create-namespace

# Production installation
helm install monitoring-stack . \
  --namespace monitoring \
  --create-namespace \
  --values values.yaml \
  --values values-production.yaml \
  --set grafana.adminPassword="YOUR_SECURE_PASSWORD"
```

## Configuration

### Key Configuration Files

- `Chart.yaml` - Chart metadata and dependencies
- `values.yaml` - Default configuration values
- `values-production.yaml` - Production environment overrides
- `templates/` - Kubernetes resource templates

### Important Values

| Parameter | Description | Default |
|-----------|-------------|---------|
| `global.environment` | Environment name | `production` |
| `prometheus.enabled` | Enable Prometheus | `true` |
| `prometheus.server.retention` | Metrics retention period | `15d` |
| `loki.enabled` | Enable Loki | `true` |
| `loki.loki.limits_config.retention_period` | Log retention period | `744h` |
| `grafana.enabled` | Enable Grafana | `true` |
| `grafana.adminPassword` | Grafana admin password | `admin` |
| `promtail.enabled` | Enable Promtail | `true` |

### Storage Configuration

All components use persistent volumes with `local-path` storage class by default:

- Prometheus: 50Gi
- Loki: 50Gi
- Grafana: 10Gi
- Alertmanager: 10Gi

To use a different storage class, override in your values file:

```yaml
prometheus:
  server:
    persistentVolume:
      storageClass: my-storage-class
```

## Upgrading

```bash
# Update dependencies
helm dependency update

# Upgrade release
helm upgrade monitoring-stack . \
  --namespace monitoring \
  --values values.yaml \
  --values values-production.yaml \
  --reuse-values
```

## Uninstalling

```bash
# Uninstall the release
helm uninstall monitoring-stack --namespace monitoring

# Delete the namespace (this will also delete PVCs)
kubectl delete namespace monitoring
```

## Accessing Services

### Via Ingress

Add entries to `/etc/hosts` or configure DNS:

```
<NODE_IP>  grafana.monitoring.local
<NODE_IP>  prometheus.monitoring.local
<NODE_IP>  loki.monitoring.local
```

### Via Port-Forward

```bash
# Grafana
kubectl port-forward -n monitoring svc/monitoring-stack-grafana 3000:80

# Prometheus
kubectl port-forward -n monitoring svc/monitoring-stack-prometheus-server 9090:80
```

## Troubleshooting

### View Helm Release Status

```bash
helm status monitoring-stack -n monitoring
```

### View Release Values

```bash
helm get values monitoring-stack -n monitoring
```

### Check Pod Status

```bash
kubectl get pods -n monitoring
```

### View Logs

```bash
kubectl logs -n monitoring -l app.kubernetes.io/name=grafana
```

## Documentation

For detailed documentation, see [docs/monitoring.md](../docs/monitoring.md)

