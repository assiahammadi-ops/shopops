$ErrorActionPreference = "Stop"

$Root = Split-Path $PSScriptRoot -Parent

$Release = "v1.6.3"

$Url = "https://github.com/aws-containers/retail-store-sample-app/releases/download/$Release/kubernetes.yaml"

$Manifest = "$Root\k8s\retail.yaml"

Invoke-WebRequest `
    -Uri $Url `
    -OutFile $Manifest

aws eks update-kubeconfig `
    --region us-east-1 `
    --name eks-shopops

if ($LASTEXITCODE -ne 0) {
    throw "EKS connection failed"
}

kubectl create namespace retail `
    --dry-run=client -o yaml |
    kubectl apply -f -

kubectl apply -f "$Root\k8s\gp3.yaml"

kubectl apply -f $Manifest -n retail

if ($LASTEXITCODE -ne 0) {
    throw "Retail deployment failed"
}

kubectl patch svc ui -n retail `
    --type merge `
    --patch-file "$Root\k8s\ui-service-patch.yaml"

kubectl get pods -n retail
kubectl get svc -n retail

Write-Host "Retail deployment submitted" `
    -ForegroundColor Green