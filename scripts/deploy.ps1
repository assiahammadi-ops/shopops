$ErrorActionPreference = "Stop"

$Root = Split-Path $PSScriptRoot -Parent

$Release = "v1.6.3"

$Url = "https://github.com/aws-containers/retail-store-sample-app/releases/download/$Release/kubernetes.yaml"

$Manifest = "$Root\k8s\retail.yaml"

function Check-Result($Message) {
    if ($LASTEXITCODE -ne 0) {
        throw $Message
    }
}

Write-Host "Downloading Retail application..." -ForegroundColor Cyan

Invoke-WebRequest `
    -Uri $Url `
    -OutFile $Manifest

Write-Host "Connecting to Amazon EKS..." -ForegroundColor Cyan

aws eks update-kubeconfig `
    --region us-east-1 `
    --name eks-shopops

Check-Result "EKS connection failed"

Write-Host "Creating retail namespace..." -ForegroundColor Cyan

kubectl create namespace retail `
    --dry-run=client -o yaml |
    kubectl apply -f -

Check-Result "Namespace configuration failed"

Write-Host "Configuring storage..." -ForegroundColor Cyan

kubectl apply -f "$Root\k8s\gp3.yaml"

Check-Result "Storage configuration failed"

Write-Host "Deploying Retail microservices..." -ForegroundColor Cyan

kubectl apply -f $Manifest -n retail

Check-Result "Retail deployment failed"

Write-Host "Configuring AWS DynamoDB..." -ForegroundColor Cyan

kubectl apply -f "$Root\k8s\carts-aws.yaml"

Check-Result "DynamoDB configuration failed"

Write-Host "Restarting carts microservice..." -ForegroundColor Cyan

kubectl rollout restart deployment/carts -n retail

Check-Result "Carts restart failed"

kubectl rollout status deployment/carts `
    -n retail --timeout=300s

Check-Result "Carts rollout failed"

Write-Host "Configuring LoadBalancer..." -ForegroundColor Cyan

kubectl patch svc ui -n retail `
    --type merge `
    --patch-file "$Root\k8s\ui-service-patch.yaml"

Check-Result "LoadBalancer configuration failed"

Write-Host "Checking Kubernetes resources..." -ForegroundColor Cyan

kubectl get nodes
kubectl get pods -n retail
kubectl get svc -n retail

Write-Host "Retail deployment completed" `
    -ForegroundColor Green

Write-Host "AWS DynamoDB configuration applied" `
    -ForegroundColor Green