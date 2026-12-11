$ErrorActionPreference = "Stop"
$env:AWS_PAGER = ""

$Region = "us-east-1"
$ProjectPath = "C:\shopops"
$Table = "shopops-tf-lock"

Set-Location $ProjectPath

function Invoke-Aws {
    param([string[]]$Arguments)

    $PreviousPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"

    try {
        $Result = & aws @Arguments 2>&1
        $ExitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $PreviousPreference
    }

    if ($ExitCode -ne 0) {
        throw "AWS CLI error: $($Result -join ' ')"
    }

    return $Result
}

Write-Host "Checking AWS connection..." -ForegroundColor Cyan

$AccountId = Invoke-Aws -Arguments @(
    "sts", "get-caller-identity",
    "--query", "Account",
    "--output", "text"
)

$AccountId = "$AccountId".Trim()

if ($AccountId -notmatch '^\d{12}$') {
    throw "Invalid AWS account ID."
}

$Bucket = "shopops-tfstate-$AccountId"

Write-Host "AWS connection successful." -ForegroundColor Green
Write-Host "S3 bucket: $Bucket"
Write-Host "DynamoDB table: $Table"

# 1. Check existing S3 buckets

$BucketList = Invoke-Aws -Arguments @(
    "s3api", "list-buckets",
    "--output", "json"
) | ConvertFrom-Json

if ($BucketList.Buckets.Name -notcontains $Bucket) {

    Write-Host "Creating S3 bucket..." -ForegroundColor Cyan

    Invoke-Aws -Arguments @(
        "s3api", "create-bucket",
        "--bucket", $Bucket,
        "--region", $Region
    ) | Out-Null

} else {
    Write-Host "S3 bucket already exists." -ForegroundColor Yellow
}

# 2. Enable S3 versioning

Invoke-Aws -Arguments @(
    "s3api", "put-bucket-versioning",
    "--bucket", $Bucket,
    "--versioning-configuration", "Status=Enabled",
    "--region", $Region
) | Out-Null

# 3. Block public access

Invoke-Aws -Arguments @(
    "s3api", "put-public-access-block",
    "--bucket", $Bucket,
    "--public-access-block-configuration",
    "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true",
    "--region", $Region
) | Out-Null

# 4. Enable S3 encryption

Invoke-Aws -Arguments @(
    "s3api", "put-bucket-encryption",
    "--bucket", $Bucket,
    "--server-side-encryption-configuration",
    "Rules=[{ApplyServerSideEncryptionByDefault={SSEAlgorithm=AES256}}]",
    "--region", $Region
) | Out-Null

Write-Host "S3 bucket ready." -ForegroundColor Green

# 5. Check existing DynamoDB tables

$TableList = Invoke-Aws -Arguments @(
    "dynamodb", "list-tables",
    "--region", $Region,
    "--output", "json"
) | ConvertFrom-Json

if ($TableList.TableNames -notcontains $Table) {

    Write-Host "Creating DynamoDB table..." -ForegroundColor Cyan

    Invoke-Aws -Arguments @(
        "dynamodb", "create-table",
        "--table-name", $Table,
        "--attribute-definitions", "AttributeName=LockID,AttributeType=S",
        "--key-schema", "AttributeName=LockID,KeyType=HASH",
        "--billing-mode", "PAY_PER_REQUEST",
        "--region", $Region
    ) | Out-Null

} else {
    Write-Host "DynamoDB table already exists." -ForegroundColor Yellow
}

# 6. Wait for DynamoDB

Invoke-Aws -Arguments @(
    "dynamodb", "wait", "table-exists",
    "--table-name", $Table,
    "--region", $Region
) | Out-Null

$TableStatus = Invoke-Aws -Arguments @(
    "dynamodb", "describe-table",
    "--table-name", $Table,
    "--region", $Region,
    "--query", "Table.TableStatus",
    "--output", "text"
)

if ("$TableStatus".Trim() -ne "ACTIVE") {
    throw "DynamoDB table is not ACTIVE."
}

Write-Host "DynamoDB table ready." -ForegroundColor Green

# 7. Generate Terraform backend configuration

@"
bucket         = "$Bucket"
key            = "shopops/terraform.tfstate"
region         = "$Region"
dynamodb_table = "$Table"
encrypt        = true
"@ | Set-Content -Path "$ProjectPath\infra-shopops\backend.hcl" -Encoding ASCII

Write-Host ""
Write-Host "====================================" -ForegroundColor Green
Write-Host "Terraform backend ready" -ForegroundColor Green
Write-Host "====================================" -ForegroundColor Green
Write-Host "S3 bucket : $Bucket"
Write-Host "DynamoDB  : $Table"
Write-Host "Backend   : infra-shopops/backend.hcl"