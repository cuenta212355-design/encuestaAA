# ===== PRIVADO: NO LO COMPARTAS NI LO PONGAS EN EL INSTALADOR =====
# Administra las keys ONLINE de Emmanuel Optimizer (cada key es de UN SOLO USO: se ata al primer PC que la activa).
#
# Primera vez:  $env:EO_ADMIN_TOKEN = 'tu-ADMIN_TOKEN-de-Vercel'     (o pasa -Token)
#
#   Crear 5 keys de por vida:   powershell -ExecutionPolicy Bypass -File Generar_Keys.ps1 -Action create -Plan L -Count 5
#   Ver todas y su estado:      ... -Action list
#   Ver una key:                ... -Action info   -Key LXXXX-XXXXX-XXXXX-XXXXX
#   Anular una key:             ... -Action revoke -Key LXXXX-XXXXX-XXXXX-XXXXX
#   Liberar para OTRO PC:       ... -Action reset  -Key LXXXX-XXXXX-XXXXX-XXXXX   (cliente cambio de PC)
#   Plan: L = de por vida | Y = anual (365 dias) | M = mensual (30 dias) | T = prueba (3 dias)
#   Los dias empiezan a contar cuando el cliente activa la key, no cuando la creas.
param(
    [ValidateSet('create', 'list', 'info', 'revoke', 'reset')][string]$Action = 'create',
    [ValidateSet('L', 'Y', 'M', 'T')][string]$Plan = 'L',
    [int]$Count = 5,
    [string]$Key = '',
    [string]$Note = '',
    [string]$Api = 'https://server-omega-five-38.vercel.app/api',   # misma URL que $global:LicApi en la app
    [string]$Token = $env:EO_ADMIN_TOKEN
)
if (-not $Token) { Write-Host 'Falta el token. Usa:  $env:EO_ADMIN_TOKEN = "tu-token"   (o -Token tu-token)' -ForegroundColor Red; exit 1 }
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
$body = @{ action = $Action }
if ($Action -eq 'create') { $body.plan = $Plan; $body.count = $Count; $body.note = $Note }
if ($Action -in 'info', 'revoke', 'reset') {
    if (-not $Key) { Write-Host 'Falta -Key' -ForegroundColor Red; exit 1 }
    $body.key = $Key
}
try {
    $r = Invoke-RestMethod -Uri ($Api.TrimEnd('/') + '/admin') -Method Post -ContentType 'application/json' `
        -Headers @{ Authorization = 'Bearer ' + $Token } -Body ($body | ConvertTo-Json -Compress) -TimeoutSec 30
} catch {
    $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch {}
    if ($code -eq 401) { Write-Host 'Token incorrecto (401).' -ForegroundColor Red }
    elseif ($code -eq 429) { Write-Host 'Demasiados intentos. Espera unos minutos.' -ForegroundColor Red }
    else { Write-Host ('No se pudo conectar con el servidor: ' + $_.Exception.Message) -ForegroundColor Red }
    exit 1
}
switch ($Action) {
    'create' { Write-Host ("Keys creadas (plan $Plan):") -ForegroundColor Green; $r.keys | ForEach-Object { Write-Host "  $_" } }
    'list'   { Write-Host ("Total: " + $r.total) -ForegroundColor Cyan; $r.keys | Format-Table key, plan, estado, nota, activada, vence, pc -AutoSize }
    default  { $r.key | Format-List }
}
