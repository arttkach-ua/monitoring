# Quick Reference Guide

Common commands for managing the monitoring stack.

## Deployment

### Deploy/Update Stack
```bash
# Production
helm upgrade --install monitoring-stack ./helm \
  --namespace monitoring \
  --values helm/values.yaml \
  --values helm/values-production.yaml \
  --set grafana.adminPassword="YOUR_PASSWORD"

# Staging
helm upgrade --install monitoring-stack ./helm \
  --namespace monitoring \
  --values helm/values.yaml \
  --values helm/values-staging.yaml \
  --set grafana.adminPassword="YOUR_PASSWORD"

# Development
helm upgrade --install monitoring-stack ./helm \
  --namespace monitoring \
  --values helm/values.yaml \
  --values helm/values-development.yaml
```

### Using Deployment Scripts
```powershell
# Windows PowerShell
.\deploy.ps1 -Environment production -GrafanaPassword "SecurePass123"

# Linux/Mac Bash
./deploy.sh production SecurePass123
```

## Viewing Status

### Check All Resources
```bash
kubectl get all -n monitoring
```

### Check Pods
```bash
# List all pods
kubectl get pods -n monitoring

# Watch pods
kubectl get pods -n monitoring -w

# Describe specific pod
kubectl describe pod -n monitoring <pod-name>
```

### Check Services
```bash
kubectl get svc -n monitoring
```

### Check Ingress
```bash
kubectl get ingress -n monitoring
```

### Check Persistent Volumes
```bash
kubectl get pvc -n monitoring
kubectl get pv
```

## Viewing Logs

### Component Logs
```bash
# Grafana
kubectl logs -n monitoring -l app.kubernetes.io/name=grafana -f

# Prometheus
kubectl logs -n monitoring -l app=prometheus -f

# Loki
kubectl logs -n monitoring -l app.kubernetes.io/name=loki -f

# Promtail
kubectl logs -n monitoring -l app.kubernetes.io/name=promtail -f

# Follow specific pod logs
kubectl logs -n monitoring <pod-name> -f
```

### Previous Container Logs
```bash
kubectl logs -n monitoring <pod-name> --previous
```

## Port-Forwarding

### Access Services Locally
```bash
# Grafana on localhost:3000
kubectl port-forward -n monitoring svc/monitoring-stack-grafana 3000:80

# Prometheus on localhost:9090
kubectl port-forward -n monitoring svc/monitoring-stack-prometheus-server 9090:80

# Loki on localhost:3100
kubectl port-forward -n monitoring svc/monitoring-stack-loki-gateway 3100:80
```

## Helm Operations

### List Releases
```bash
helm list -n monitoring
```

### Get Release Values
```bash
helm get values monitoring-stack -n monitoring
```

### Get Release Manifest
```bash
helm get manifest monitoring-stack -n monitoring
```

### Rollback Release
```bash
# Rollback to previous version
helm rollback monitoring-stack -n monitoring

# Rollback to specific revision
helm rollback monitoring-stack <revision> -n monitoring
```

### Uninstall Release
```bash
helm uninstall monitoring-stack -n monitoring
```

## Troubleshooting

### Pod Not Starting
```bash
# Check events
kubectl get events -n monitoring --sort-by='.lastTimestamp'

# Describe pod
kubectl describe pod -n monitoring <pod-name>

# Check logs
kubectl logs -n monitoring <pod-name>
```

### Storage Issues
```bash
# Check PVC status
kubectl get pvc -n monitoring

# Describe PVC
kubectl describe pvc -n monitoring <pvc-name>

# Check available storage
kubectl get storageclass
```

### Restart Pod
```bash
# Delete pod (will be recreated)
kubectl delete pod -n monitoring <pod-name>

# Restart deployment
kubectl rollout restart deployment -n monitoring <deployment-name>
```

### Check Resource Usage
```bash
# Node resources
kubectl top nodes

# Pod resources
kubectl top pods -n monitoring

# Sort by CPU
kubectl top pods -n monitoring --sort-by=cpu

# Sort by memory
kubectl top pods -n monitoring --sort-by=memory
```

## Access Management

### Reset Grafana Password
```bash
kubectl exec -n monitoring deployment/monitoring-stack-grafana -- \
  grafana-cli admin reset-admin-password newpassword
```

### Get Grafana Admin Password (from secret)
```bash
kubectl get secret -n monitoring monitoring-stack-grafana \
  -o jsonpath="{.data.admin-password}" | base64 --decode ; echo
```

## Configuration Updates

### Update Values Without Redeploying
```bash
helm upgrade monitoring-stack ./helm \
  --namespace monitoring \
  --reuse-values \
  --set grafana.replicas=2
```

### Update with New Values File
```bash
helm upgrade monitoring-stack ./helm \
  --namespace monitoring \
  --values helm/values.yaml \
  --values helm/values-production.yaml
```

## Backup and Restore

### Backup Grafana Dashboards
```bash
kubectl exec -n monitoring deployment/monitoring-stack-grafana -- \
  tar czf - /var/lib/grafana > grafana-backup-$(date +%Y%m%d).tar.gz
```

### Export Prometheus Data
```bash
# Create snapshot
kubectl exec -n monitoring monitoring-stack-prometheus-server-0 -- \
  promtool tsdb snapshot /data

# Copy snapshot
kubectl cp monitoring/monitoring-stack-prometheus-server-0:/data/snapshots \
  ./prometheus-backup-$(date +%Y%m%d)
```

## Cleanup

### Delete Everything
```bash
# Uninstall Helm release
helm uninstall monitoring-stack -n monitoring

# Delete namespace and all resources
kubectl delete namespace monitoring
```

### Keep PVCs (for data retention)
```bash
# Uninstall Helm release
helm uninstall monitoring-stack -n monitoring

# Delete namespace without cascading delete
kubectl delete namespace monitoring --cascade=false
```

## GitHub Actions

### Trigger Manual Deployment
1. Go to repository → Actions
2. Select "Deploy Monitoring Stack to k3s"
3. Click "Run workflow"
4. Select environment
5. Click "Run workflow"

### View Workflow Logs
1. Go to repository → Actions
2. Click on the workflow run
3. Click on the job to view logs

## Kubernetes Context

### Switch Context
```bash
# List contexts
kubectl config get-contexts

# Switch to monitoring cluster
kubectl config use-context <context-name>

# Set namespace
kubectl config set-context --current --namespace=monitoring
```

## Useful Aliases

Add these to your shell profile for faster access:

```bash
# Bash/Zsh (~/.bashrc or ~/.zshrc)
alias k='kubectl'
alias kgp='kubectl get pods -n monitoring'
alias kgs='kubectl get svc -n monitoring'
alias kgi='kubectl get ingress -n monitoring'
alias kgpvc='kubectl get pvc -n monitoring'
alias klogs='kubectl logs -n monitoring'
alias kexec='kubectl exec -n monitoring -it'
```

```powershell
# PowerShell ($PROFILE)
function k { kubectl $args }
function kgp { kubectl get pods -n monitoring }
function kgs { kubectl get svc -n monitoring }
function kgi { kubectl get ingress -n monitoring }
function kgpvc { kubectl get pvc -n monitoring }
function klogs { kubectl logs -n monitoring $args }
```

## Monitoring Endpoints

After deployment, access:
- Grafana: http://grafana.monitoring.local
- Prometheus: http://prometheus.monitoring.local
- Loki: http://loki.monitoring.local

Or use `kubectl port-forward` for local access.

