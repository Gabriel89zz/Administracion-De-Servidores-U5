<#
.SYNOPSIS
    Tarea 5.3 - Automatización de Snapshot en caliente, simulación de fallo controlado,
    restauración ante fallo y exportación de Appliance OVA/OVF en VirtualBox + Vagrant.
#>

$ErrorActionPreference = "Stop"
$VmWeb = "U5_T53_srv-web"
$SnapName = "snap-estable-produccion"
$ExportDir = "$PSScriptRoot\..\exports"
New-Item -ItemType Directory -Force -Path $ExportDir | Out-Null

Write-Host "=== 1. Tomando Snapshot en caliente (Live Snapshot) de $VmWeb ===" -ForegroundColor Cyan
VBoxManage snapshot $VmWeb take $SnapName --description "Estado estable: Nginx HTTPS + PHP + NFS operativo" --live

Write-Host "=== 2. Verificando servicio HTTPS ANTES del fallo ===" -ForegroundColor Green
vagrant ssh cli-test -c "curl -k -s -o /dev/null -w '%{http_code}\n' https://10.50.0.20"

Write-Host "=== 3. Simulando fallo crítico de configuración en srv-web ===" -ForegroundColor Yellow
vagrant ssh srv-web -c "sudo bash -c 'echo CONFIG_CORRUPTA_INVALIDA > /etc/nginx/sites-available/default && sudo systemctl restart nginx || true'"
Write-Host "Comprobando caída del servicio HTTPS:" -ForegroundColor Red
vagrant ssh cli-test -c "curl -k -s -o /dev/null -w 'HTTP_CODE:%{http_code}\n' https://10.50.0.20 || true"

Write-Host "=== 4. Restaurando Snapshot '$SnapName' ante el fallo ===" -ForegroundColor Cyan
VBoxManage controlvm $VmWeb poweroff
VBoxManage snapshot $VmWeb restore $SnapName
VBoxManage startvm $VmWeb --type headless
Start-Sleep -Seconds 15

Write-Host "=== 5. Verificando recuperación del servicio HTTPS ===" -ForegroundColor Green
vagrant ssh cli-test -c "curl -k -s -o /dev/null -w 'HTTP_CODE_RECUPERADO:%{http_code}\n' https://10.50.0.20"

Write-Host "=== 6. Exportando Appliance OVA (OVF 2.0) para migración/replicación ===" -ForegroundColor Cyan
VBoxManage controlvm $VmWeb acpipowerbutton
Start-Sleep -Seconds 10
VBoxManage export $VmWeb -o "$ExportDir\U5_T53_srv-web.ova" --ovf20 --manifest
Write-Host "Appliance exportado en: $ExportDir\U5_T53_srv-web.ova" -ForegroundColor Green
