# Monitoring Stack Documentation
This repository contains Infrastructure as Code (IaC) for deploying a complete monitoring and logging stack on a k3s Kubernetes cluster.
## Stack Components
- **Prometheus**: Metrics collection and alerting
- **Loki**: Log aggregation system
- **Grafana**: Visualization and dashboards
- **Promtail**: Log collector for Loki
## Architecture
The stack is deployed using Helm charts with the following architecture:
- All components run in the `monitoring` namespace
- Persistent storage using k3s local-path provisioner
- Ingress routing via Traefik (k3s default ingress controller)
- Automated deployment via GitHub Actions
## Prerequisites
### Infrastructure
- k3s cluster running on Ubuntu server
  - Local IP: `192.168.88.200`
  - External IP: `195.206.233.23`
- kubectl configured with cluster access
- Helm 3.14+ installed
### GitHub Repository Secrets
Configure the following secrets in your GitHub repository (Settings → Secrets and variables → Actions):
1. **KUBECONFIG**: Base64-encoded kubeconfig file for k3s cluster access
   ```bash
   # On your k3s server, encode the kubeconfig:
   cat /etc/rancher/k3s/k3s.yaml | base64 -w 0
   ```
   **Important**: Update the server address in k3s.yaml before encoding:
   ```yaml
   server: https://195.206.233.23:6443  # Change from https://127.0.0.1:6443
   ```
2. **GRAFANA_ADMIN_PASSWORD**: Secure password for Grafana admin user
   ```bash
   # Generate a strong password
   openssl rand -base64 32
   ```
## Installation
### Option 1: Automated Deployment (GitHub Actions)
1. **Push changes to main branch**:
   ```bash
   git add .
   git commit -m "Deploy monitoring stack"
   git push origin main
   ```
   The GitHub Actions workflow will automatically deploy the stack.
2. **Manual trigger**:
   - Go to Actions → Deploy Monitoring Stack to k3s
   - Click "Run workflow"
   - Select environment (production/staging/development)
   - Click "Run workflow"
### Option 2: Manual Deployment
1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd monitoring
   ```
2. **Set up kubectl context**:
   ```bash
   # Copy kubeconfig from k3s server
   scp user@192.168.88.200:/etc/rancher/k3s/k3s.yaml ~/.kube/k3s-config
   # Update server address in the config
   sed -i 's/127.0.0.1/192.168.88.200/g' ~/.kube/k3s-config
   # Set KUBECONFIG environment variable
   export KUBECONFIG=~/.kube/k3s-config
   ```
3. **Verify cluster access**:
   ```bash
   kubectl cluster-info
   kubectl get nodes
   ```
4. **Add Helm repositories**:
   ```bash
   helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
   helm repo add grafana https://grafana.github.io/helm-charts
   helm repo update
   ```
5. **Update Helm dependencies**:
   ```bash
   cd helm
   helm dependency update
   ```
6. **Create namespace**:
   ```bash
   kubectl create namespace monitoring
   ```
7. **Deploy the stack**:
   ```bash
   # For production
   helm upgrade --install monitoring-stack . \
     --namespace monitoring \
     --values values.yaml \
     --values values-production.yaml \
     --set grafana.adminPassword="YOUR_SECURE_PASSWORD" \
     --timeout 10m \
     --wait
   ```
## Accessing the Stack
### Using Ingress (Recommended)
Add the following entries to your `/etc/hosts` file (or DNS server):
```
192.168.88.200  grafana.monitoring.local
192.168.88.200  prometheus.monitoring.local
192.168.88.200  loki.monitoring.local
```
Then access:
- **Grafana**: http://grafana.monitoring.local
- **Prometheus**: http://prometheus.monitoring.local
- **Loki**: http://loki.monitoring.local
Default Grafana credentials:
- Username: `admin`
- Password: (the one you set during deployment)
### Using Port-Forward (Development/Testing)
```bash
# Grafana
kubectl port-forward -n monitoring svc/monitoring-stack-grafana 3000:80
# Prometheus
kubectl port-forward -n monitoring svc/monitoring-stack-prometheus-server 9090:80
# Loki
kubectl port-forward -n monitoring svc/monitoring-stack-loki-gateway 3100:80
```
Then access:
- Grafana: http://localhost:3000
- Prometheus: http://localhost:9090
- Loki: http://localhost:3100
## Configuration
### Storage
All components use persistent volumes with the k3s local-path storage class:
- **Prometheus**: 50Gi (metrics retention: 30 days in production)
- **Loki**: 50Gi (log retention: 90 days in production)
- **Grafana**: 10Gi (dashboards and configurations)
- **Alertmanager**: 10Gi (alert history)
### Data Retention
- **Prometheus metrics**: 30 days (production), 15 days (default)
- **Loki logs**: 90 days (production), 31 days (default)
### Grafana Datasources
Pre-configured datasources:
1. **Prometheus** (default): Metrics from all cluster components
2. **Loki**: Logs from all pods via Promtail
## Management Tasks
### Viewing Logs
```bash
# View all pods in monitoring namespace
kubectl get pods -n monitoring
# View logs for specific component
kubectl logs -n monitoring -l app.kubernetes.io/name=grafana -f
kubectl logs -n monitoring -l app=prometheus -f
kubectl logs -n monitoring -l app.kubernetes.io/name=loki -f
kubectl logs -n monitoring -l app.kubernetes.io/name=promtail -f
```
### Checking Status
```bash
# All resources in monitoring namespace
kubectl get all -n monitoring
# Persistent Volume Claims
kubectl get pvc -n monitoring
# Ingress routes
kubectl get ingress -n monitoring
# Top resource consumers
kubectl top pods -n monitoring
kubectl top nodes
```
### Updating the Stack
1. Modify configuration in `helm/values.yaml` or `helm/values-production.yaml`
2. Update dependencies (if Chart.yaml changed): `helm dependency update`
3. Apply changes: `helm upgrade monitoring-stack ./helm --namespace monitoring --values helm/values.yaml --values helm/values-production.yaml --reuse-values`
Or push changes to trigger GitHub Actions deployment.
## Troubleshooting
### Pods Not Starting
```bash
kubectl describe pod -n monitoring <pod-name>
kubectl logs -n monitoring <pod-name>
kubectl top nodes
```
### Storage Issues
```bash
kubectl get pvc -n monitoring
kubectl get pv
kubectl describe pvc -n monitoring <pvc-name>
```
### Ingress Not Working
```bash
kubectl get pods -n kube-system -l app.kubernetes.io/name=traefik
kubectl get ingress -n monitoring
kubectl describe ingress -n monitoring <ingress-name>
```
### Grafana Login Issues
```bash
# Reset admin password
kubectl exec -n monitoring deployment/monitoring-stack-grafana -- \
  grafana-cli admin reset-admin-password newpassword
```
## Security Considerations
1. Change default passwords immediately after deployment
2. Enable TLS for ingress endpoints in production
3. Restrict network access using NetworkPolicies
4. Regular updates of chart versions for security patches
5. Use secrets for sensitive configuration
6. Enable authentication for Prometheus and Loki if exposed externally
## Future Enhancements
- Add staging and development environments
- Implement TLS/SSL certificates (Let's Encrypt)
- Set up AlertManager notification channels
- Add pre-configured Grafana dashboards
- Implement backup automation
- Add Thanos for long-term Prometheus storage
## References
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Loki Documentation](https://grafana.com/docs/loki/latest/)
- [Grafana Documentation](https://grafana.com/docs/grafana/latest/)
- [k3s Documentation](https://docs.k3s.io/)
- [Helm Documentation](https://helm.sh/docs/)
