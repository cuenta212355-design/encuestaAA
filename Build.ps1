# Compila EmmanuelOptimizer.exe y el instalador EmmanuelOptimizer_Setup.exe  (carpeta dist)
# FIRMA (opcional): si tienes un certificado de firma de codigo de CONFIANZA instalado, pasa su huella:
#   .\Build.ps1 -CertThumbprint ABCDEF...      (o define $env:EO_CERT_THUMBPRINT)
# Se firma el .exe ANTES de meterlo en el instalador y luego el Setup. Sin huella no se firma nada
# (un .exe sin firma es mejor que uno con firma invalida: "invalid-signature" suma sospecha en VirusTotal).
# Firma MANUAL (signtool con tu .pfx): .\Build.ps1 -ManualSign   -> se detiene dos veces para que firmes tu mismo.
# Usar tu .exe YA compilado y firmado (no recompila ni toca la firma): ponlo en dist\EmmanuelOptimizer.exe y ejecuta
#   .\Build.ps1 -UseExe        -> solo lo empaqueta dentro del instalador (EmmanuelOptimizer_Setup.exe)
param([string]$CertThumbprint = $env:EO_CERT_THUMBPRINT, [switch]$ManualSign, [switch]$UseExe)
$ErrorActionPreference = 'Stop'
function Sign-Exe([string]$path) {
    if ($ManualSign) {
        Write-Host ''
        Write-Host ('>> FIRMA MANUAL: firma ahora este archivo con signtool:  ' + $path) -ForegroundColor Yellow
        [void](Read-Host '   Cuando termines de firmarlo, pulsa ENTER para continuar')
        $v = Get-AuthenticodeSignature -FilePath $path
        Write-Host ('   Estado de la firma: ' + $v.Status) -ForegroundColor Cyan
        return
    }
    if (-not $CertThumbprint) { Write-Host "  (sin firma: $([IO.Path]::GetFileName($path)))" -ForegroundColor DarkGray; return }
    $cert = Get-ChildItem Cert:\CurrentUser\My, Cert:\LocalMachine\My -ErrorAction SilentlyContinue | Where-Object { $_.Thumbprint -eq $CertThumbprint } | Select-Object -First 1
    if (-not $cert) { throw "No encuentro el certificado $CertThumbprint en el almacen de certificados." }
    $r = Set-AuthenticodeSignature -FilePath $path -Certificate $cert -HashAlgorithm SHA256 -TimestampServer 'http://timestamp.digicert.com'
    $v = Get-AuthenticodeSignature -FilePath $path
    if ($v.Status -ne 'Valid') {
        Write-Host ("  AVISO: la firma de " + [IO.Path]::GetFileName($path) + " NO es valida (" + $v.Status + "). Un certificado propio/autofirmado NO sirve: usa uno de una entidad de confianza o compila sin firma.") -ForegroundColor Yellow
    } else { Write-Host ("  Firmado OK: " + [IO.Path]::GetFileName($path)) -ForegroundColor Green }
}
$root = $PSScriptRoot
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$ver = '5.5.0'

Write-Host '[1/5] Preparando ps2exe...' -ForegroundColor Cyan
if (-not (Get-Module -ListAvailable -Name ps2exe)) {
    try { Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null } catch {}
    Install-Module -Name ps2exe -Scope CurrentUser -Force -AllowClobber
}
Import-Module ps2exe

$app    = Join-Path $root 'EmmanuelOptimizer.ps1'
$appExe = Join-Path $dist 'EmmanuelOptimizer.exe'
$ico    = Join-Path $root 'icon.ico'
if ($UseExe) {
    Write-Host '[2/5] Usando tu EmmanuelOptimizer.exe ya firmado (sin recompilar)...' -ForegroundColor Cyan
    if (-not (Test-Path $appExe)) { throw "Con -UseExe necesito tu exe firmado en: $appExe" }
    Write-Host ('   Firma de ese exe: ' + (Get-AuthenticodeSignature -FilePath $appExe).Status) -ForegroundColor Cyan
} else {
    Write-Host '[2/5] Compilando la aplicacion...' -ForegroundColor Cyan
    Invoke-PS2EXE -inputFile $app -outputFile $appExe -noConsole -STA -requireAdmin -iconFile $ico `
        -title 'Emmanuel Optimizer' -product 'Emmanuel Optimizer' -company 'Emmanuel MTA' -copyright 'Emmanuel MTA' -version "$ver.0"
    if (-not (Test-Path $appExe)) { throw 'No se pudo crear EmmanuelOptimizer.exe' }
    Sign-Exe $appExe
}

Write-Host '[3/5] Empaquetando archivos del instalador...' -ForegroundColor Cyan
$stage = Join-Path $env:TEMP ('eo_stage_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $stage | Out-Null
Copy-Item $appExe $stage
Copy-Item $ico $stage
$zip = Join-Path $env:TEMP ('eo_payload_' + [guid]::NewGuid().ToString('N') + '.zip')
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip)
$payload = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($zip))
Remove-Item $stage -Recurse -Force; Remove-Item $zip -Force

Write-Host '[4/5] Generando instalador...' -ForegroundColor Cyan
$logo = ([regex]::Match((Get-Content $app -Raw), "\`$LogoB64 = '([A-Za-z0-9+/=]+)'")).Groups[1].Value
$tpl = Get-Content (Join-Path $root 'Installer_template.ps1') -Raw
$tpl = $tpl.Replace('__VERSION__', $ver).Replace('__LOGO__', $logo).Replace('__PAYLOAD__', $payload)
$inst = Join-Path $env:TEMP 'EmmanuelOptimizer_Setup_build.ps1'
[System.IO.File]::WriteAllText($inst, $tpl, (New-Object System.Text.UTF8Encoding($true)))

Write-Host '[5/5] Compilando instalador...' -ForegroundColor Cyan
$setupExe = Join-Path $dist 'EmmanuelOptimizer_Setup.exe'
Invoke-PS2EXE -inputFile $inst -outputFile $setupExe -noConsole -STA -iconFile $ico `
    -title 'Emmanuel Optimizer Setup' -product 'Emmanuel Optimizer' -company 'Emmanuel MTA' -copyright 'Emmanuel MTA' -version "$ver.0"
Remove-Item $inst -Force -ErrorAction SilentlyContinue
if (Test-Path $setupExe) { Sign-Exe $setupExe }

Write-Host ''
Write-Host 'LISTO. Archivos en la carpeta dist:' -ForegroundColor Green
Write-Host '  EmmanuelOptimizer_Setup.exe   <- este es el instalador que compartes/vendes'
Write-Host '  EmmanuelOptimizer.exe         <- la aplicacion (sin instalar)'
