# =====================================================================
#  Atelier 7 - Architecture Kubernetes (Minikube)
#  Installe minikube + kubectl si besoin, demarre le cluster, explore
#  l'architecture (Control Plane / Worker Node) et lance un Pod de test.
#  Toutes les commandes et leurs resultats sont ecrits dans
#  atelier7-resultats.txt (a cote de ce script).
# =====================================================================
$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot
$out = Join-Path $PSScriptRoot 'atelier7-resultats.txt'
"Atelier 7 - Minikube - $(Get-Date -Format 'yyyy-MM-dd HH:mm')" | Set-Content -Path $out -Encoding utf8

function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User') +
                ';C:\Program Files\Kubernetes\Minikube;C:\Program Files\Docker\Docker\resources\bin'
}
function Has($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function Section($title) {
    $line = "`n==================== $title ===================="
    Write-Host $line -ForegroundColor Cyan
    Add-Content -Path $out -Value $line -Encoding utf8
}
function Run($cmd) {
    Write-Host "`n> $cmd" -ForegroundColor Yellow
    Add-Content -Path $out -Value "`n> $cmd" -Encoding utf8
    $res = cmd /c "$cmd 2>&1" | Out-String
    Write-Host $res
    Add-Content -Path $out -Value $res -Encoding utf8
}

Refresh-Path

# ---------------------------------------------------------------------
Section 'Prerequis : Docker, kubectl, minikube'
if (-not (Has kubectl)) {
    winget install -e --id Kubernetes.kubectl --accept-source-agreements --accept-package-agreements
    Refresh-Path
}
if (-not (Has minikube)) {
    winget install -e --id Kubernetes.minikube --accept-source-agreements --accept-package-agreements
    Refresh-Path
}

docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Demarrage de Docker Desktop...' -ForegroundColor Yellow
    Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
    for ($i = 1; $i -le 60; $i++) {
        Start-Sleep -Seconds 5
        docker info *> $null
        if ($LASTEXITCODE -eq 0) { break }
    }
}
Run 'docker --version'
Run 'kubectl version --client'
Run 'minikube version'

# ---------------------------------------------------------------------
Section 'Partie 1 : Demarrage du cluster'
# Image du noeud depuis Docker Hub (gcr.io ne repond pas sur ce reseau).
# docker pull garde les couches deja telechargees : un nouvel essai reprend ou il s'est arrete.
$kic = 'kicbase/stable:v0.0.51'
Add-Content -Path $out -Value "`n> docker pull $kic" -Encoding utf8
for ($try = 1; $try -le 10; $try++) {
    Write-Host "`n> docker pull $kic   (essai $try)" -ForegroundColor Yellow
    docker pull $kic
    if ($LASTEXITCODE -eq 0) { Add-Content -Path $out -Value "image $kic telechargee" -Encoding utf8; break }
    Start-Sleep -Seconds 10
}

Run 'minikube delete'
for ($try = 1; $try -le 3; $try++) {
    Run "minikube start --driver=docker --cpus=2 --memory=2048 --disk-size=20g --base-image=$kic"
    cmd /c "minikube status >nul 2>&1"
    if ($LASTEXITCODE -eq 0) { break }
    Add-Content -Path $out -Value "Echec du demarrage (essai $try), nouvel essai..." -Encoding utf8
    Run 'minikube delete'
}
Run 'kubectl config use-context minikube'

Section 'Partie 1 : Verifications post-demarrage'
Run 'minikube status'
Run 'kubectl get nodes'
Run 'kubectl cluster-info'

# ---------------------------------------------------------------------
Section 'Partie 2 : Composants du Control Plane'
Run 'kubectl get pods -n kube-system'

Section 'Partie 2 : Explorer le noeud'
Run 'kubectl describe node minikube'

Section 'Partie 2 : Le noeud est un conteneur Docker'
Run 'docker ps --filter name=minikube'
Run 'minikube ssh -- "hostname && uname -a"'

# ---------------------------------------------------------------------
Section 'Partie 3 : Le Control Plane en action (Pod de test)'
Run 'kubectl run test-pod --image=nginx --restart=Never'
Run 'kubectl wait --for=condition=Ready pod/test-pod --timeout=180s'
Run 'kubectl get pods -o wide'
Run 'kubectl get events --field-selector involvedObject.name=test-pod --sort-by=.metadata.creationTimestamp'

Section 'Partie 3 : Nettoyage'
Run 'kubectl delete pod test-pod'
Run 'kubectl get pods'

Section 'FIN'
Add-Content -Path $out -Value 'TERMINE' -Encoding utf8
Write-Host "`nTERMINE. Resultats dans : $out" -ForegroundColor Green
