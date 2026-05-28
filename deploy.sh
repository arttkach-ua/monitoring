#!/bin/bash

# Monitoring Stack Deployment Script
# This script deploys the monitoring stack to a k3s cluster

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="monitoring"
RELEASE_NAME="monitoring-stack"
CHART_PATH="./helm"

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check prerequisites
check_prerequisites() {
    print_info "Checking prerequisites..."

    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl not found. Please install kubectl."
        exit 1
    fi

    if ! command -v helm &> /dev/null; then
        print_error "helm not found. Please install Helm 3."
        exit 1
    fi

    # Check kubectl connection
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster. Check your kubeconfig."
        exit 1
    fi

    print_info "Prerequisites check passed ✓"
}

# Function to add Helm repositories
add_helm_repos() {
    print_info "Adding Helm repositories..."
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts || true
    helm repo add grafana https://grafana.github.io/helm-charts || true
    helm repo update
    print_info "Helm repositories updated ✓"
}

# Function to update dependencies
update_dependencies() {
    print_info "Updating Helm dependencies..."
    cd "$CHART_PATH"
    helm dependency update
    cd - > /dev/null
    print_info "Dependencies updated ✓"
}

# Function to create namespace
create_namespace() {
    print_info "Creating namespace '$NAMESPACE'..."
    kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
    print_info "Namespace ready ✓"
}

# Function to deploy stack
deploy_stack() {
    local environment=${1:-production}
    local password=${2:-admin}

    print_info "Deploying monitoring stack..."
    print_warning "Environment: $environment"

    local helm_cmd="helm upgrade --install $RELEASE_NAME $CHART_PATH \
        --namespace $NAMESPACE \
        --create-namespace \
        --values $CHART_PATH/values.yaml \
        --set grafana.adminPassword=$password \
        --timeout 10m \
        --wait"

    # Add environment-specific values if file exists
    if [ -f "$CHART_PATH/values-$environment.yaml" ]; then
        helm_cmd="$helm_cmd --values $CHART_PATH/values-$environment.yaml"
        print_info "Using environment config: values-$environment.yaml"
    fi

    eval $helm_cmd

    print_info "Deployment completed ✓"
}

# Function to verify deployment
verify_deployment() {
    print_info "Verifying deployment..."

    echo ""
    echo "=== Pods ==="
    kubectl get pods -n "$NAMESPACE"

    echo ""
    echo "=== Services ==="
    kubectl get svc -n "$NAMESPACE"

    echo ""
    echo "=== Ingress ==="
    kubectl get ingress -n "$NAMESPACE"

    echo ""
    echo "=== Persistent Volumes ==="
    kubectl get pvc -n "$NAMESPACE"
}

# Function to show access information
show_access_info() {
    print_info "Access Information:"
    echo ""
    echo "Add these entries to your /etc/hosts file:"
    echo "192.168.88.200  grafana.monitoring.local"
    echo "192.168.88.200  prometheus.monitoring.local"
    echo "192.168.88.200  loki.monitoring.local"
    echo ""
    echo "Then access:"
    echo "  Grafana:    http://grafana.monitoring.local"
    echo "  Prometheus: http://prometheus.monitoring.local"
    echo "  Loki:       http://loki.monitoring.local"
    echo ""
    echo "Or use port-forward:"
    echo "  kubectl port-forward -n monitoring svc/monitoring-stack-grafana 3000:80"
    echo "  kubectl port-forward -n monitoring svc/monitoring-stack-prometheus-server 9090:80"
    echo "  kubectl port-forward -n monitoring svc/monitoring-stack-loki-gateway 3100:80"
}

# Main deployment function
main() {
    local environment=${1:-production}
    local password=${2}

    print_info "Starting deployment of monitoring stack..."
    print_info "=========================================="

    # Check if password is provided
    if [ -z "$password" ]; then
        print_warning "No password provided. Using default 'admin' password."
        print_warning "This is NOT recommended for production!"
        read -p "Continue? (y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_error "Deployment cancelled."
            exit 1
        fi
        password="admin"
    fi

    check_prerequisites
    add_helm_repos
    update_dependencies
    create_namespace
    deploy_stack "$environment" "$password"
    verify_deployment
    show_access_info

    print_info "=========================================="
    print_info "Deployment completed successfully! 🎉"
}

# Show usage
usage() {
    echo "Usage: $0 [environment] [grafana-password]"
    echo ""
    echo "Arguments:"
    echo "  environment       Environment to deploy (default: production)"
    echo "  grafana-password  Grafana admin password (default: admin)"
    echo ""
    echo "Examples:"
    echo "  $0 production MySecurePassword123"
    echo "  $0 staging"
    echo ""
}

# Parse command line arguments
if [ "$1" == "-h" ] || [ "$1" == "--help" ]; then
    usage
    exit 0
fi

# Run main function
main "$1" "$2"

