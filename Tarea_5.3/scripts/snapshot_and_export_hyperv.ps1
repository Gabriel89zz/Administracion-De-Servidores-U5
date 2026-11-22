<#
.SYNOPSIS
    Tarea 5.3 - Equivalente en Microsoft Hyper-V:
    Checkpoint (Snapshot) en caliente, restauración ante fallo y Export-VM (plantilla).
#>

$ErrorActionPreference = "Stop"
$VmName = "HV-SRV-Web"
$SnapName = "Checkpoint-Estable-U5"
$ExportPath = "C:\HyperV\Exports\Unidad5_T53"
New-Item -ItemType Directory -Force -Path $ExportPath | Out-Null

# 1. Crear Checkpoint en caliente (Production Checkpoint)
Checkpoint-VM -Name $VmName -SnapshotName $SnapName
Get-VMSnapshot -VMName $VmName

# 2. (Tras simular fallo en configuración del servicio web) Restaurar Checkpoint
Restore-VMSnapshot -Name $SnapName -VMName $VmName -Confirm:$false
Start-VM -Name $VmName

# 3. Exportar VM como plantilla replicable
Export-VM -Name $VmName -Path $ExportPath
Write-Host "Plantilla Hyper-V exportada en: $ExportPath\$VmName" -ForegroundColor Green
