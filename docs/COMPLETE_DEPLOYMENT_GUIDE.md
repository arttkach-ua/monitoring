# Complete Deployment Guide: Monitoring Stack on k3s

A **complete step-by-step guide** to deploy the monitoring stack from scratch, including router configuration, GitHub setup, Ubuntu server setup, and Java project integration.

---

## 📋 Prerequisites

- **Router**: Mikrotik with access to admin panel
- **Ubuntu Server**: Running k3s at `192.168.88.200` (local), `195.206.233.23` (external)
- **GitHub**: Repository with push access
- **Local Machine**: Windows/Linux/Mac with terminal access

---

## 🔴 STEP 1: Configure Mikrotik Router (NAT & Firewall)

### 1.1 Access Mikrotik Admin Panel

```
URL: http://192.168.88.1 (or your router's IP)
Login: admin / password
```

Or via SSH:
```bash
ssh admin@192.168.88.1
```

### 1.2 Configure NAT Rules

**Via Terminal (Copy & Paste):**

```bash
ssh admin@192.168.88.1

# Add NAT rules for k3s and Ingress
/ip firewall nat add chain=dstnat protocol=tcp dst-port=6443 \
  in-interface=ether1 to-addresses=192.168.88.200 to-ports=6443 action=dst-nat comment="k3s-API"

/ip firewall nat add chain=dstnat protocol=tcp dst-port=80 \
  in-interface=ether1 to-addresses=192.168.88.200 to-ports=80 action=dst-nat comment="HTTP"

/ip firewall nat add chain=dstnat protocol=tcp dst-port=443 \
  in-interface=ether1 to-addresses=192.168.88.200 to-ports=443 action=dst-nat comment="HTTPS"

# Verify
/ip firewall nat print
```

### 1.3 Configure Firewall Rules

```bash
ssh admin@192.168.88.1

# Allow forward traffic
/ip firewall filter add chain=forward protocol=tcp dst-port=6443 \
  dst-address=192.168.88.200 action=accept comment="k3s-API-forward"

/ip firewall filter add chain=forward connection-state=established,related \
  action=accept comment="established-forward"

/ip firewall filter add chain=forward protocol=tcp dst-port=80 \
  dst-address=192.168.88.200 action=accept comment="HTTP-forward"

/ip firewall filter add chain=forward protocol=tcp dst-port=443 \
  dst-address=192.168.88.200 action=accept comment="HTTPS-forward"

# Verify
/ip firewall filter print
```

### 1.4 Verify Connection

```bash
# From your local machine
ping 195.206.233.23

# Expected: Replies from 195.206.233.23 ✅
```

---

## 🟢 STEP 2: Merge PR and Push to GitHub

### 2.1 Create Feature Branch

```bash
cd E:\Java-projects\monitoring

git checkout -b feature/monitoring-stack-setup
git status  # Verify all files are there

git add .

git commit -m "feat: Add complete monitoring stack with Helm charts and GitHub Actions"

git push origin feature/monitoring-stack-setup
```

### 2.2 Merge PR on GitHub

1. Go to GitHub repository
2. Click **"Compare & pull request"**
3. Click **"Create pull request"**
4. Click **"Merge pull request"** → **"Confirm merge"**

✅ Code is now on main branch!

---

## 🔵 STEP 3: Configure Ubuntu Server (k3s)

### 3.1 SSH into Ubuntu Server

```bash
ssh user@192.168.88.200
```

### 3.2 Get and Encode Kubeconfig

**This is CRITICAL for GitHub Secrets:**

```bash
# On Ubuntu server
sudo cat /etc/rancher/k3s/k3s.yaml | base64 -w 0

# Copy the entire output - this is your KUBECONFIG secret!
```

### 3.3 Update Server Address in Kubeconfig

```bash
# On Ubuntu server
sudo nano /etc/rancher/k3s/k3s.yaml

# Find line: server: https://127.0.0.1:6443
# Change to: server: https://195.206.233.23:6443

# Save: Ctrl+X → Y → Enter
```

---

## 🟡 STEP 4: Configure GitHub Secrets

### 4.1 Generate Grafana Password

```bash
openssl rand -base64 32

# Copy the output password
```

### 4.2 Add KUBECONFIG Secret

On GitHub:
1. **Settings → Secrets and variables → Actions**
2. **New repository secret**
3. **Name**: `KUBECONFIG`
4. **Value**: Paste the base64 string from Step 3.2
5. **Add secret** ✅

### 4.3 Add GRAFANA_ADMIN_PASSWORD Secret

1. **New repository secret** again
2. **Name**: `GRAFANA_ADMIN_PASSWORD`
3. **Value**: Paste the password from Step 4.1
4. **Add secret** ✅

---

## 🟣 STEP 5: Deploy the Monitoring Stack

### 5.1 Deploy on Ubuntu Server

```bash
# SSH into Ubuntu
ssh user@192.168.88.200

# Clone the repository
git clone https://github.com/YOUR_USERNAME/monitoring.git
cd monitoring

# Add Helm repositories
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# Update dependencies
cd helm && helm dependency update && cd ..

# Deploy the stack
helm upgrade --install monitoring-stack ./helm \
  --namespace monitoring \
  --create-namespace \
  --values helm/values.yaml \
  --values helm/values-production.yaml \
  --set grafana.adminPassword="YOUR_PASSWORD_FROM_STEP_4_1" \
  --timeout 10m \
  --wait

# Verify deployment
kubectl get pods -n monitoring
```

Expected output: All pods should be in `Running` status ✅

---

## 🟠 STEP 6: Update Your Local Hosts File

### On Windows:

1. Open **Notepad as Administrator**
2. **File → Open**: `C:\Windows\System32\drivers\etc\hosts`
3. Add at the end:
```
192.168.88.200  grafana.monitoring.local
192.168.88.200  prometheus.monitoring.local
192.168.88.200  loki.monitoring.local
```
4. **Save** (Ctrl+S)

### On Linux/Mac:

```bash
sudo nano /etc/hosts

# Add:
192.168.88.200  grafana.monitoring.local
192.168.88.200  prometheus.monitoring.local
192.168.88.200  loki.monitoring.local

# Save: Ctrl+X → Y → Enter
```

---

## 🎮 STEP 7: Access Your Monitoring Stack

### 7.1 Open Grafana Dashboard

1. Open browser: **http://grafana.monitoring.local**
2. Login:
   - **Username**: `admin`
   - **Password**: The one from Step 4.1
3. ✅ You're in!

### 7.2 View Metrics in Prometheus

Open: **http://prometheus.monitoring.local**

Go to: **Status → Targets** to see metrics being scraped

### 7.3 View Logs in Loki

In Grafana:
1. Click **Explore**
2. Select **Loki** datasource
3. Query: `{namespace="monitoring"}`
4. You'll see all logs! 📝

---

## 📱 STEP 8: Integrate Your Java Application

### 8.1 Add Prometheus Metrics to Spring Boot

**In your `pom.xml`:**

```xml
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
```

**In `application.properties`:**

```properties
management.endpoints.web.exposure.include=health,prometheus
management.endpoint.prometheus.enabled=true
spring.application.name=my-java-app
```

### 8.2 Add Kubernetes Labels to Your Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-java-app
  namespace: default
spec:
  selector:
    matchLabels:
      app: my-java-app
  template:
    metadata:
      labels:
        app: my-java-app
        version: v1
        component: backend
    spec:
      containers:
      - name: java-app
        image: my-java-app:latest
        ports:
        - name: http
          containerPort: 8080
```

### 8.3 Deploy Your App

```bash
kubectl apply -f your-app-deployment.yaml

# Verify it's running
kubectl get pods -l app=my-java-app
```

### 8.4 Create Dashboard in Grafana

1. In Grafana: **Home → Dashboards → Create Dashboard**
2. Add Panel:
   - **Datasource**: Prometheus
   - **Query**: `jvm_memory_used_bytes{app="my-java-app"}`
   - **Title**: Java Memory Usage
3. Add another panel for logs:
   - **Datasource**: Loki
   - **Query**: `{app="my-java-app"}`
   - **Title**: Java Application Logs
4. **Save dashboard**

---

## ✅ Quick Verification Checklist

```bash
# Check all components are running
kubectl get pods -n monitoring

# Check services
kubectl get svc -n monitoring

# Check ingress
kubectl get ingress -n monitoring

# Check persistent volumes
kubectl get pvc -n monitoring

# Test Grafana access
curl -I http://grafana.monitoring.local

# Test Prometheus access
curl -I http://prometheus.monitoring.local
```

---

## 🎉 Done!

Congratulations! Your monitoring stack is **LIVE**! 🚀

✅ **Prometheus** → Collecting metrics
✅ **Loki** → Aggregating logs
✅ **Grafana** → Visualizing everything
✅ **Promtail** → Shipping pod logs

Now enjoy real-time monitoring, logging, and visualization! 📊

### Next Steps:
1. Create custom dashboards for your applications
2. Set up Prometheus alerts
3. Configure log retention policies
4. Integrate more applications

---

## 🐛 Troubleshooting

### Can't access Grafana?

```bash
# Check if pods are running
kubectl get pods -n monitoring

# Check service
kubectl get svc -n monitoring

# Use port-forward to test
kubectl port-forward -n monitoring svc/monitoring-stack-grafana 3000:80
# Then access: http://localhost:3000
```

### Pods not starting?

```bash
# Check pod details
kubectl describe pod -n monitoring <pod-name>

# Check logs
kubectl logs -n monitoring <pod-name>

# Check persistent volumes
kubectl get pvc -n monitoring
```

### GitHub Actions failing?

1. Check **Actions** tab in GitHub
2. Click on failed workflow
3. Check logs for errors
4. Common issues:
   - Wrong kubeconfig encoding
   - Firewall blocking connection
   - Wrong server address

---

**Happy Monitoring!** 🎉🚀

