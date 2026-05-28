# Monitoring Stack Deployment Script for PowerShell
# This script deploys the monitoring stack to a k3s cluster

param(
    [string]$Environment = "production",
    [string]$GrafanaPassword = "",
    [switch]$Help
)

# Configuration
$NAMESPACE = "monitoring"
$RELEASE_NAME = "monitoring-stack"
$CHART_PATH = ".\helm"

# Function to print colored output
function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Green
}

function Write-Warning-Custom {
    param([string]$Message)
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Write-Error-Custom {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Function to show usage
function Show-Usage {
    Write-Host "Usage: .\deploy.ps1 [-Environment <env>] [-GrafanaPassword <password>]"
    Write-Host ""
    Write-Host "Parameters:"
    Write-Host "  -Environment        Environment to deploy (default: production)"
    Write-Host "  -GrafanaPassword    Grafana admin password (default: admin)"
    Write-Host "  -Help               Show this help message"
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  .\deploy.ps1 -Environment production -GrafanaPassword MySecurePassword123"
    Write-Host "  .\deploy.ps1 -Environment staging"
    Write-Host ""
}

# Show help if requested
if ($Help) {
    Show-Usage
    exit 0
}

# Function to check prerequisites
function Test-Prerequisites {
    Write-Info "Checking prerequisites..."

    # Check kubectl
    if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        Write-Error-Custom "kubectl not found. Please install kubectl."
        exit 1
    }

    # Check helm
    if (-not (Get-Command helm -ErrorAction SilentlyContinue)) {
        Write-Error-Custom "helm not found. Please install Helm 3."
        exit 1
    }

    # Check kubectl connection
    try {
        kubectl cluster-info 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Cannot connect to cluster"
        }
    }
    catch {
        Write-Error-Custom "Cannot connect to Kubernetes cluster. Check your kubeconfig."
        exit 1
    }

    Write-Info "Prerequisites check passed ✓"
}

# Function to add Helm repositories
function Add-HelmRepos {
    Write-Info "Adding Helm repositories..."
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts 2>&1 | Out-Null
    helm repo add grafana https://grafana.github.io/helm-charts 2>&1 | Out-Null
    helm repo update | Out-Null
    Write-Info "Helm repositories updated ✓"
}

# Function to update dependencies
function Update-Dependencies {
    Write-Info "Updating Helm dependencies..."
    Push-Location $CHART_PATH
    helm dependency update
    Pop-Location
    Write-Info "Dependencies updated ✓"
}

# Function to create namespace
function New-Namespace {
    Write-Info "Creating namespace '$NAMESPACE'..."
    kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
    Write-Info "Namespace ready ✓"
}

# Function to deploy stack
function Deploy-Stack {
    param(
        [string]$Env,
        [string]$Password
    )

    Write-Info "Deploying monitoring stack..."
    Write-Warning-Custom "Environment: $Env"

    $helmArgs = @(
        "upgrade", "--install", $RELEASE_NAME, $CHART_PATH,
        "--namespace", $NAMESPACE,
        "--create-namespace",
        "--values", "$CHART_PATH\values.yaml",
        "--set", "grafana.adminPassword=$Password",
        "--timeout", "10m",
        "--wait"
    )

    # Add environment-specific values if file exists
    $envValuesFile = "$CHART_PATH\values-$Env.yaml"
    if (Test-Path $envValuesFile) {
        $helmArgs += "--values", $envValuesFile
        Write-Info "Using environment config: values-$Env.yaml"
    }

    & helm $helmArgs

    if ($LASTEXITCODE -ne 0) {
        Write-Error-Custom "Deployment failed!"
        exit 1
    }

    Write-Info "Deployment completed ✓"
}

# Function to verify deployment
function Test-Deployment {
    Write-Info "Verifying deployment..."

    Write-Host ""
    Write-Host "=== Pods ===" -ForegroundColor Cyan
    kubectl get pods -n $NAMESPACE

    Write-Host ""
    Write-Host "=== Services ===" -ForegroundColor Cyan
    kubectl get svc -n $NAMESPACE

    Write-Host ""
    Write-Host "=== Ingress ===" -ForegroundColor Cyan
    kubectl get ingress -n $NAMESPACE

    Write-Host ""
    Write-Host "=== Persistent Volumes ===" -ForegroundColor Cyan
    kubectl get pvc -n $NAMESPACE
}

# Function to show access information
function Show-AccessInfo {
    Write-Info "Access Information:"
    Write-Host ""
    Write-Host "Add these entries to your hosts file (C:\Windows\System32\drivers\etc\hosts):" -ForegroundColor Yellow
    Write-Host "192.168.88.200  grafana.monitoring.local"
    Write-Host "192.168.88.200  prometheus.monitoring.local"
    Write-Host "192.168.88.200  loki.monitoring.local"
    Write-Host ""
    Write-Host "Then access:" -ForegroundColor Cyan
    Write-Host "  Grafana:    http://grafana.monitoring.local"
    Write-Host "  Prometheus: http://prometheus.monitoring.local"
    Write-Host "  Loki:       http://loki.monitoring.local"
    Write-Host ""
    Write-Host "Or use port-forward:" -ForegroundColor Cyan
    Write-Host "  kubectl port-forward -n monitoring svc/monitoring-stack-grafana 3000:80"
    Write-Host "  kubectl port-forward -n monitoring svc/monitoring-stack-prometheus-server 9090:80"
    Write-Host "  kubectl port-forward -n monitoring svc/monitoring-stack-loki-gateway 3100:80"
}

# Main deployment function
function Main {
    param(
        [string]$Env,
        [string]$Password
    )

    Write-Info "Starting deployment of monitoring stack..."
    Write-Info "=========================================="

    # Check if password is provided
    if ([string]::IsNullOrEmpty($Password)) {
        Write-Warning-Custom "No password provided. Using default 'admin' password."
        Write-Warning-Custom "This is NOT recommended for production!"
        $response = Read-Host "Continue? (y/n)"
        if ($response -ne 'y' -and $response -ne 'Y') {
            Write-Error-Custom "Deployment cancelled."
            exit 1
        }
        $Password = "admin"
    }

    Test-Prerequisites
    Add-HelmRepos
    Update-Dependencies
    New-Namespace
    Deploy-Stack -Env $Env -Password $Password
    Test-Deployment
    Show-AccessInfo

    Write-Info "=========================================="
    Write-Info "Deployment completed successfully! 🎉"
}

# Run main function
try {
    Main -Env $Environment -Password $GrafanaPassword
}
catch {
    Write-Error-Custom "Deployment failed: $_"
    exit 1
}

