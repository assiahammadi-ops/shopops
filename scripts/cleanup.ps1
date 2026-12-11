$ErrorActionPreference = "Stop"

$Root = Split-Path $PSScriptRoot -Parent

Write-Host "ShopOps cleanup" -ForegroundColor Yellow

$Confirmation = Read-Host "Type DELETE to confirm ShopOps cleanup"

if ($Confirmation -ne "DELETE") {
    Write-Host "Cleanup cancelled"
    exit
}

aws eks update-kubeconfig `
    --region us-east-1 `
    --name eks-shopops

if ($LASTEXITCODE -ne 0) {
    throw "Cannot connect to EKS. Check resources manually."
}

kubectl delete svc --all `
    -n retail `
    --ignore-not-found

kubectl delete pod load-generator `
    -n retail `
    --ignore-not-found

kubectl delete pod crash-test `
    -n retail `
    --ignore-not-found

$Monitoring = helm list -n monitoring -q

if ($Monitoring -contains "monitoring") {
    helm uninstall monitoring -n monitoring
}

kubectl delete namespace retail `
    --ignore-not-found `
    --timeout=300s

kubectl delete namespace monitoring `
    --ignore-not-found `
    --timeout=300s

Write-Host "Check that ShopOps load balancers and EBS volumes are deleted."

$Ready = Read-Host "Type YES after verification"

if ($Ready -ne "YES") {
    throw "Terraform destruction postponed"
}

Push-Location "$Root\infra-shopops"

try {
    terraform destroy

    if ($LASTEXITCODE -ne 0) {
        throw "Terraform destroy failed"
    }

    terraform state list
}
finally {
    Pop-Location
}

Write-Host "Cleanup finished. Verify AWS console." `
    -ForegroundColor Green