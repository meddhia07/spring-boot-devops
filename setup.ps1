# =====================================================================
#  Installation et lancement complet de l'atelier 4 (Windows)
#  1. installe Git et Docker Desktop (winget) s'ils manquent
#  2. démarre Docker Desktop
#  3. crée le dépôt Git local du projet (branche main)
#  4. lance le registre privé + Jenkins préconfiguré (docker compose)
#  Jenkins crée le job "spring-boot-devops" et lance le premier build tout seul.
# =====================================================================
$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot
Start-Transcript -Path (Join-Path $PSScriptRoot 'setup.log') -Force | Out-Null

function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}
function Has($cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }

Refresh-Path

# --- 1. Outils ---------------------------------------------------------
Step 'Vérification de Git'
if (-not (Has git)) {
    winget install -e --id Git.Git --accept-source-agreements --accept-package-agreements
    Refresh-Path
    if (-not (Has git)) { $env:Path += ';C:\Program Files\Git\cmd' }
}
git --version

Step 'Vérification de Docker Desktop'
$dockerExe = 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
if (-not (Test-Path $dockerExe)) {
    winget install -e --id Docker.DockerDesktop --accept-source-agreements --accept-package-agreements
    Refresh-Path
}
if (-not (Has docker)) { $env:Path += ';C:\Program Files\Docker\Docker\resources\bin' }
if (-not (Test-Path $dockerExe)) {
    Write-Host 'ECHEC : Docker Desktop ne s''est pas installé.' -ForegroundColor Red
    Stop-Transcript | Out-Null; exit 1
}

# --- 2. Démarrage de Docker -------------------------------------------
Step 'Démarrage de Docker Desktop'
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Start-Process -FilePath $dockerExe
    $ok = $false
    for ($i = 1; $i -le 90; $i++) {
        Start-Sleep -Seconds 5
        docker info *> $null
        if ($LASTEXITCODE -eq 0) { $ok = $true; break }
        Write-Host "  attente de Docker... ($($i * 5) s)"
    }
    if (-not $ok) {
        Write-Host 'Docker ne répond pas. Si Docker Desktop demande un redémarrage ou l''acceptation des conditions, faites-le puis relancez setup.bat.' -ForegroundColor Yellow
        Stop-Transcript | Out-Null; exit 2
    }
}
docker version --format 'Docker {{.Server.Version}}'

# --- 3. Dépôt Git ------------------------------------------------------
Step 'Dépôt Git local (branche main)'
if (-not (Test-Path '.git')) { git init -b main }
git add -A
git -c user.name='Etudiant ESPRIT' -c user.email='etudiant@esprit.tn' commit -m 'Atelier 4 : pipeline CD avec Jenkinsfile' 2>$null
git log --oneline -1

# --- 4. Registre privé + Jenkins --------------------------------------
Step 'Lancement du registre privé et de Jenkins (premier lancement : plusieurs minutes)'
docker compose -f infra/docker-compose.yml up -d --build
if ($LASTEXITCODE -ne 0) {
    Write-Host 'ECHEC de docker compose (voir ci-dessus).' -ForegroundColor Red
    Stop-Transcript | Out-Null; exit 3
}

Step 'Attente de Jenkins sur http://localhost:8081'
for ($i = 1; $i -le 60; $i++) {
    try {
        $r = Invoke-WebRequest -Uri 'http://localhost:8081/login' -UseBasicParsing -TimeoutSec 5
        if ($r.StatusCode -eq 200) { break }
    } catch { }
    Start-Sleep -Seconds 5
}

docker ps
Write-Host "`nTERMINE : Jenkins -> http://localhost:8081/job/spring-boot-devops/" -ForegroundColor Green
Stop-Transcript | Out-Null
