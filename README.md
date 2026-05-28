# Monitoring Stack Infrastructure

Infrastructure as Code for a complete monitoring and logging stack deployed on k3s using Helm.

## 🎯 Overview

This repository contains Helm charts and GitHub Actions workflows to deploy and manage a production-ready monitoring stack consisting of:

- **Prometheus** - Metrics collection, storage, and alerting
- **Loki** - Scalable log aggregation system
- **Grafana** - Visualization and dashboards
- **Promtail** - Log shipping agent

## 🚀 Quick Start

### Prerequisites

- k3s cluster (Ubuntu server at 192.168.88.200)
- kubectl configured with cluster access
- Helm 3.14+

### Deploy via GitHub Actions

1. Configure GitHub secrets:
   - `KUBECONFIG` - Base64-encoded kubeconfig file
   - `GRAFANA_ADMIN_PASSWORD` - Secure Grafana admin password

2. Push to main branch or manually trigger the workflow

### Manual Deployment

```bash
# Clone repository
git clone <repo-url>
cd monitoring

# Update Helm dependencies
cd helm
helm dependency update

# Deploy stack
helm upgrade --install monitoring-stack . \
  --namespace monitoring \
  --create-namespace \
  --values values.yaml \
  --values values-production.yaml \
  --set grafana.adminPassword="YOUR_PASSWORD"
```

## 📁 Repository Structure

```
monitoring/
├── .github/
│   └── workflows/
│       └── deploy.yml          # GitHub Actions deployment workflow
├── docs/
│   ├── task.md                 # Project task description
│   └── monitoring.md           # Complete documentation
├── helm/
│   ├── Chart.yaml              # Helm chart definition
│   ├── values.yaml             # Default configuration
│   ├── values-production.yaml  # Production overrides
│   ├── templates/              # Kubernetes resource templates
│   └── README.md               # Helm chart documentation
└── README.md                   # This file
```

## 📖 Documentation

- **[SETUP.md](SETUP.md)** - First-time setup instructions
- **[docs/monitoring.md](docs/monitoring.md)** - Complete documentation and troubleshooting
- **[COMMANDS.md](COMMANDS.md)** - Quick reference for common commands
- **[helm/README.md](helm/README.md)** - Helm chart documentation

## 🔐 Security

- Change default passwords before production deployment
- Configure GitHub secrets for sensitive data
- Enable TLS/SSL for ingress endpoints
- Implement network policies for access control

## 🌐 Access URLs

After deployment, access services at:
- Grafana: http://grafana.monitoring.local
- Prometheus: http://prometheus.monitoring.local
- Loki: http://loki.monitoring.local

(Add entries to `/etc/hosts` or configure DNS)

## 📊 Features

- ✅ Automated deployment via GitHub Actions
- ✅ Persistent storage for metrics and logs
- ✅ Pre-configured Grafana datasources
- ✅ Ingress routing with Traefik
- ✅ Multi-environment support (production/staging/dev)
- ✅ Auto-discovery of Kubernetes pods and services
- ✅ Configurable retention policies

## 🔄 Future Plans

- Add staging and development environments
- Implement TLS certificates (Let's Encrypt)
- Set up AlertManager notifications
- Add custom Grafana dashboards
- Implement automated backups
- Add Thanos for long-term storage

## 📝 License

This is an internal infrastructure project.

## 🤝 Contributing

This repository manages production infrastructure. All changes should be:
1. Tested in development environment
2. Reviewed before merging
3. Deployed via automated workflows
