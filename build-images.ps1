<#
.SYNOPSIS
  Build the 3 application images directly inside the minikube cluster (Windows, no Docker Desktop / WSL needed).

.DESCRIPTION
  Windows equivalent of script.sh. Instead of "docker build + docker push" to a registry,
  `minikube image build` builds each image inside the minikube VM, so Kubernetes can use it
  immediately (imagePullPolicy: IfNotPresent).

  Images produced (must match the deployment repo manifests):
    newrelic-demo/dotnet:<tag>          .NET 8 Web API (backend-api)
    newrelic-demo/react-crud-app:<tag>  React + Node.js frontend (frontend)
    newrelic-demo/python:<tag>          Python AI chatbot (ai-chatbot)
  <tag> = withnewrelic | withoutnewrelic

.EXAMPLE
  .\build-images.ps1 with-newrelic
  .\build-images.ps1 without-newrelic
  .\build-images.ps1 all
#>
param(
    [ValidateSet('with-newrelic', 'without-newrelic', 'all')]
    [string]$Mode = 'with-newrelic',
    [string]$ImagePrefix = 'newrelic-demo',
    [string]$Profile = 'minikube'
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command minikube -ErrorAction SilentlyContinue)) {
    throw "minikube not found in PATH. Run scripts\01-setup-minikube.ps1 from the deployment repo first."
}

$services = @('dotnet', 'react-crud-app', 'python')
$modes = if ($Mode -eq 'all') { @('without-newrelic', 'with-newrelic') } else { @($Mode) }

foreach ($m in $modes) {
    if ($m -eq 'with-newrelic') { $dockerfile = 'Dockerfile-with-NewRelic'; $tag = 'withnewrelic' }
    else { $dockerfile = 'Dockerfile'; $tag = 'withoutnewrelic' }

    foreach ($service in $services) {
        $context = Join-Path $PSScriptRoot $service
        $image = "${ImagePrefix}/${service}:${tag}"
        Write-Host "=== Building $image from $service using $dockerfile ===" -ForegroundColor Cyan
        minikube -p $Profile image build -t $image -f $dockerfile $context
        if ($LASTEXITCODE -ne 0) { throw "Build failed for $image" }
    }
}

Write-Host "`n=== Images available in the cluster ===" -ForegroundColor Cyan
minikube -p $Profile image ls | Select-String $ImagePrefix
Write-Host "All images built successfully!" -ForegroundColor Green
