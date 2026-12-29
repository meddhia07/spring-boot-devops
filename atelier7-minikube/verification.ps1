# =====================================================================
#  Atelier 7 - Architecture Kubernetes (Minikube)
#  Installe minikube + kubectl si besoin, demarre le cluster, explore
#  l'architecture (Control Plane / Worker Node) et lance un Pod de test.
#  Toutes les commandes et leurs resultats sont ecrits dans
#  atelier7-verification.txt (a cote de ce script).
# =====================================================================
$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot
$out = Join-Path $PSScriptRoot 'atelier7-verification.txt'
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

Section 'Verifications (cluster stable)'
Run 'minikube status'
Run 'kubectl get nodes -o wide'
Run 'kubectl cluster-info'
Section 'Composants du Control Plane'
Run 'kubectl get pods -n kube-system -o wide'
Section 'Le noeud'
Run 'kubectl describe node minikube | findstr /C:"Roles:" /C:"Taints:" /C:"Ready " /C:"Pressure" /C:"cpu:" /C:"memory:" /C:"pods:" /C:"InternalIP" /C:"OS Image" /C:"Container Runtime" /C:"Kubelet Version"'
Run 'docker ps --filter name=minikube --format "table {{.ID}}\t{{.Image}}\t{{.Status}}\t{{.Names}}"'
Run 'minikube ssh -- "hostname && uname -a"'
Section 'Pod de test'
Run 'kubectl run test-pod --image=nginx --restart=Never'
Run 'kubectl wait --for=condition=Ready pod/test-pod --timeout=180s'
Run 'kubectl get pods -o wide'
Run 'kubectl get events --field-selector involvedObject.name=test-pod --sort-by=.metadata.creationTimestamp'
Run 'kubectl delete pod test-pod'
Run 'kubectl get pods'
Add-Content -Path $out -Value 'TERMINE' -Encoding utf8
Write-Host "`nTERMINE" -ForegroundColor Green
