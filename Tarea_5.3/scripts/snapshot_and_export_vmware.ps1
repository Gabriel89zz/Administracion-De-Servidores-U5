<#
.SYNOPSIS
    Tarea 5.3 - Automatización de Snapshot en caliente, fallo controlado,
    restauración y exportación OVA/OVF usando VMware Workstation (vmrun.exe y ovftool.exe).
#>

$ErrorActionPreference = "Stop"

$VmRun   = "C:\Program Files\VMware\VMware Workstation\vmrun.exe"
$OvfTool = "C:\Program Files\VMware\VMware Workstation\OVFTool\ovftool.exe"

# AJUSTA ESTA RUTA al archivo .vmx de tu máquina virtual srv-web en VMware Workstation:
$VmxWeb   = "C:\Users\elcom\OneDrive\Documentos\Virtual Machines\U5_T53_srv-web\U5_T53_srv-web.vmx"
$IpWeb    = "192.168.1.214"
$SshUser  = "ichigo"   # Cambia por tu usuario Linux en la VM
$SnapName = "snap-estable-produccion"
$ExportDir = "$PSScriptRoot\..\exports"
New-Item -ItemType Directory -Force -Path $ExportDir | Out-Null

if (-not (Test-Path $VmxWeb)) {
    Write-Warning "No se encontró el archivo .vmx en: $VmxWeb"
    Write-Host "Edita la variable `$VmxWeb en este script con la ruta real de tu VM en VMware Workstation."
    exit 1
}

Write-Host "=== 1. Tomando Snapshot en caliente en VMware Workstation ===" -ForegroundColor Cyan
& $VmRun -T ws snapshot $VmxWeb $SnapName
& $VmRun -T ws listSnapshots $VmxWeb

Write-Host "=== 2. Verificando servicio HTTPS ANTES del fallo ===" -ForegroundColor Green
curl.exe -k -s -o NUL -w "HTTP_CODE_ANTES: %{http_code}`n" "https://$IpWeb"

Write-Host "=== 3. Simulando fallo crítico en Nginx dentro de srv-web ===" -ForegroundColor Yellow
ssh -t "${SshUser}@${IpWeb}" "sudo bash -c 'echo CONFIG_CORRUPTA_INVALIDA > /etc/nginx/sites-available/default && systemctl restart nginx' || true"
curl.exe -k -s -o NUL -w "HTTP_CODE_FALLO: %{http_code}`n" "https://$IpWeb"

Write-Host "=== 4. Restaurando Snapshot '$SnapName' ante el fallo ===" -ForegroundColor Cyan
& $VmRun -T ws revertToSnapshot $VmxWeb $SnapName
& $VmRun -T ws start $VmxWeb
Start-Sleep -Seconds 15

Write-Host "=== 5. Verificando recuperación del servicio HTTPS ===" -ForegroundColor Green
curl.exe -k -s -o NUL -w "HTTP_CODE_RECUPERADO: %{http_code}`n" "https://$IpWeb"

Write-Host "=== 6. Exportando Appliance OVA con OVFTool ===" -ForegroundColor Cyan
& $VmRun -T ws stop $VmxWeb soft
Start-Sleep -Seconds 8
& $OvfTool $VmxWeb "$ExportDir\U5_T53_srv-web.ova"
Write-Host "Appliance OVA exportado en: $ExportDir\U5_T53_srv-web.ova" -ForegroundColor Green
