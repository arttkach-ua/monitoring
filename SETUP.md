# Setup Instructions

This guide will help you set up the monitoring stack for the first time.

## Step 1: Prepare Your k3s Cluster

### On Your Ubuntu Server (192.168.88.200)

1. **Install k3s** (if not already installed):
   ```bash
   curl -sfL https://get.k3s.io | sh -
   ```

2. **Get the kubeconfig**:
   ```bash
   sudo cat /etc/rancher/k3s/k3s.yaml
   ```

3. **Update the server address** in the kubeconfig:
   - Change `server: https://127.0.0.1:6443`
   - To: `server: https://195.206.233.23:6443` (your external IP)

4. **Encode the kubeconfig** for GitHub Secrets:
   ```bash
   cat /etc/rancher/k3s/k3s.yaml | base64 -w 0
   ```
   Copy this base64 string for later.

## Step 2: Configure GitHub Secrets

Go to your GitHub repository: **Settings → Secrets and variables → Actions**

### Add Repository Secrets:

1. **KUBECONFIG**
   - Value: The base64-encoded kubeconfig from Step 1.4
   - This allows GitHub Actions to connect to your k3s cluster

2. **GRAFANA_ADMIN_PASSWORD**
   - Value: A strong password for Grafana admin user
   - Generate one with: `openssl rand -base64 32`
   - Or use a password manager

### Verify Secrets

Make sure both secrets are added:
- ✅ KUBECONFIG
- ✅ GRAFANA_ADMIN_PASSWORD

## Step 3: Deploy the Stack

### Option A: Automated Deployment (Recommended)

Simply push this code to your GitHub repository:

```bash
git add .
git commit -m "Initial monitoring stack setup"
git push origin main
```

The GitHub Actions workflow will automatically:
1. Connect to your k3s cluster
2. Add Helm repositories
3. Update dependencies
4. Deploy all components
5. Verify the deployment

Monitor the deployment in **Actions** tab on GitHub.

### Option B: Manual Deployment

If you prefer to deploy manually from your local machine:

1. **Set up kubectl** on your local machine:
   ```bash
   # Copy the kubeconfig from your server
   scp user@192.168.88.200:/etc/rancher/k3s/k3s.yaml ~/.kube/config
   
   # Update the server address
   # Edit ~/.kube/config and change 127.0.0.1 to 192.168.88.200
   ```

2. **Run the deployment script**:
   
   On Windows (PowerShell):
   ```powershell
   .\deploy.ps1 -Environment production -GrafanaPassword "YOUR_SECURE_PASSWORD"
   ```
   
   On Linux/Mac (Bash):
   ```bash
   chmod +x deploy.sh
   ./deploy.sh production YOUR_SECURE_PASSWORD
   ```

## Step 4: Configure DNS/Hosts

To access the monitoring services, add these entries to your hosts file:

### Windows
Edit `C:\Windows\System32\drivers\etc\hosts`:
```
192.168.88.200  grafana.monitoring.local
192.168.88.200  prometheus.monitoring.local
192.168.88.200  loki.monitoring.local
```

### Linux/Mac
Edit `/etc/hosts`:
```
192.168.88.200  grafana.monitoring.local
192.168.88.200  prometheus.monitoring.local
192.168.88.200  loki.monitoring.local
```

## Step 5: Access Your Monitoring Stack

### Grafana
- URL: http://grafana.monitoring.local
- Username: `admin`
- Password: (the one you set in GitHub Secrets)

### Prometheus
- URL: http://prometheus.monitoring.local

### Loki
- URL: http://loki.monitoring.local

## Step 6: Verify Everything Works

1. **Check pod status**:
   ```bash
   kubectl get pods -n monitoring
   ```
   All pods should be in `Running` state.

2. **Check services**:
   ```bash
   kubectl get svc -n monitoring
   ```

3. **Check ingress**:
   ```bash
   kubectl get ingress -n monitoring
   ```

4. **Access Grafana** and verify:
   - Both Prometheus and Loki datasources are connected
   - You can see metrics in Explore
   - You can see logs in Explore

## Troubleshooting

### Can't connect to cluster from GitHub Actions

- Verify the KUBECONFIG secret is correctly base64 encoded
- Ensure the server address in kubeconfig uses the external IP (195.206.233.23)
- Check firewall rules on your server allow connection to port 6443

### Pods not starting

```bash
# Check pod details
kubectl describe pod -n monitoring <pod-name>

# Check logs
kubectl logs -n monitoring <pod-name>
```

### Ingress not working

```bash
# Check Traefik is running (k3s default ingress)
kubectl get pods -n kube-system -l app.kubernetes.io/name=traefik

# Verify ingress resources
kubectl get ingress -n monitoring
```

### Storage issues

```bash
# Check PVCs
kubectl get pvc -n monitoring

# k3s uses local-path provisioner by default
kubectl get storageclass
```

## Next Steps

1. **Customize dashboards** in Grafana for your applications
2. **Set up alerts** in Prometheus for critical metrics
3. **Configure log labels** for better log filtering in Loki
4. **Add custom applications** to monitoring (see docs/monitoring.md)
5. **Set up TLS/SSL** for production security
6. **Configure backup** for Grafana dashboards and Prometheus data

## Additional Resources

- [Complete Documentation](docs/monitoring.md)
- [Helm Chart README](helm/README.md)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Loki Documentation](https://grafana.com/docs/loki/latest/)
- [Grafana Documentation](https://grafana.com/docs/grafana/latest/)
- [k3s Documentation](https://docs.k3s.io/)

## Security Checklist

Before going to production, ensure:

- [ ] Changed default Grafana admin password
- [ ] KUBECONFIG secret is properly secured
- [ ] Firewall rules are configured
- [ ] TLS/SSL certificates are configured
- [ ] Network policies are in place
- [ ] Regular backups are scheduled
- [ ] Access logs are monitored

