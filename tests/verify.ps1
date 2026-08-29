$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "terraform fmt -check"
terraform fmt -check -recursive
if ($LASTEXITCODE -ne 0) {
    Write-Error "terraform fmt -check failed"
    exit $LASTEXITCODE
}

if (-not (Test-Path (Join-Path $Root ".terraform"))) {
    Write-Error "Run terraform init at the repo root before validate."
    exit 1
}

Write-Host "terraform validate"
terraform validate
if ($LASTEXITCODE -ne 0) {
    Write-Error "terraform validate failed"
    exit $LASTEXITCODE
}

Write-Host "verify.ps1 OK. Manual checks: tests/checklist.md (US-4, US-5, US-7)."
exit 0
