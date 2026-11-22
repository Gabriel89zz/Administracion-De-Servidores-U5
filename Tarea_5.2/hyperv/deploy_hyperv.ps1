<#
.SYNOPSIS
    Tarea 5.2 - Despliegue automatizado en Microsoft Hyper-V (Segundo Entorno/Hipervisor).
    Configura vSwitches (External/Bridged, Internal/NAT, Private/Host-Only),
    VMs con memoria dinámica, vCPU con peso relativo, discos VHDX Thin Provisioning
    y carpeta compartida (Guest Services / SMB).
#>

$ErrorActionPreference = "Stop"

$BaseDir = "C:\HyperV\Unidad5_T52"
$IsoPath = "C:\HyperV\ISOs\ubuntu-22.04-live-server-amd64.iso" # Ajustar según ISO local
New-Item -ItemType Directory -Force -Path "$BaseDir\VHDX", "$BaseDir\SharedHost" | Out-Null

Write-Host "=== 1. Creando Switches Virtuales (Bridged, NAT/Internal, Private) ===" -ForegroundColor Cyan

# Switch Externo (Modo Puente / Bridged a la NIC física activa)
$PhysicalNic = (Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.Virtual -eq $false } | Select-Object -First 1).Name
if (-not (Get-VMSwitch -Name "vSwitch-Bridged" -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name "vSwitch-Bridged" -NetAdapterName $PhysicalNic -AllowManagementOS $true
}

# Switch Interno para NAT (Host <-> VMs + Salida NAT)
if (-not (Get-VMSwitch -Name "vSwitch-NAT" -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name "vSwitch-NAT" -SwitchType Internal
    $NatIf = Get-NetAdapter | Where-Object { $_.Name -like "*vSwitch-NAT*" }
    New-NetIPAddress -IPAddress 172.20.0.1 -PrefixLength 24 -InterfaceIndex $NatIf.ifIndex -ErrorAction SilentlyContinue
    New-NetNat -Name "NAT-Unidad5" -InternalIPInterfaceAddressPrefix "172.20.0.0/24" -ErrorAction SilentlyContinue
}

# Switch Privado (Red Interna Aislada - Solo VMs entre sí)
if (-not (Get-VMSwitch -Name "vSwitch-Private-Backend" -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name "vSwitch-Private-Backend" -SwitchType Private
}

function New-LabServerVM {
    param(
        [string]$VmName,
        [string]$PrimarySwitch,
        [string]$SecondarySwitch = ""
    )

    $VhdPath = "$BaseDir\VHDX\$VmName.vhdx"
    $DataVhdPath = "$BaseDir\VHDX\${VmName}_DataThin.vhdx"

    # Thin Provisioning: Discos VHDX dinámicos (crecen bajo demanda)
    if (-not (Test-Path $VhdPath)) {
        New-VHD -Path $VhdPath -SizeBytes 20GB -Dynamic | Out-Null
    }
    if (-not (Test-Path $DataVhdPath)) {
        New-VHD -Path $DataVhdPath -SizeBytes 10GB -Dynamic | Out-Null
    }

    if (-not (Get-VM -Name $VmName -ErrorAction SilentlyContinue)) {
        New-VM -Name $VmName -MemoryStartupBytes 1024MB -Generation 2 -VHDPath $VhdPath -SwitchName $PrimarySwitch

        # Asignación dinámica de RAM (Dynamic Memory) y vCPU
        Set-VMMemory -VMName $VmName -DynamicMemoryEnabled $true `
            -MinimumBytes 512MB -StartupBytes 1024MB -MaximumBytes 2048MB -Priority 50 -Buffer 20

        Set-VMProcessor -VMName $VmName -Count 2 -Reserve 10 -Maximum 85 -RelativeWeight 100

        # Adjuntar disco secundario Thin Provisioning
        Add-VMHardDiskDrive -VMName $VmName -Path $DataVhdPath

        # Adaptador secundario si aplica (segmentación backend)
        if ($SecondarySwitch -ne "") {
            Add-VMNetworkAdapter -VMName $VmName -SwitchName $SecondarySwitch -Name "NIC-Backend"
        }

        # Habilitar Guest Service Interface para transferencia de archivos Host <-> Guest
        Enable-VMIntegrationService -VMName $VmName -Name "Guest Service Interface"

        if (Test-Path $IsoPath) {
            Add-VMDvdDrive -VMName $VmName -Path $IsoPath
            $Dvd = Get-VMDvdDrive -VMName $VmName
            Set-VMFirmware -VMName $VmName -FirstBootDevice $Dvd -EnableSecureBoot On -SecureBootTemplate "MicrosoftUEFICertificateAuthority"
        }
    }
}

Write-Host "=== 2. Desplegando VMs en Hyper-V ===" -ForegroundColor Cyan
New-LabServerVM -VmName "HV-SRV-Gateway" -PrimarySwitch "vSwitch-Bridged" -SecondarySwitch "vSwitch-Private-Backend"
New-LabServerVM -VmName "HV-SRV-Backend" -PrimarySwitch "vSwitch-Private-Backend" -SecondarySwitch "vSwitch-NAT"

Write-Host "=== 3. Compartición de carpeta Host -> Guest vía SMB ===" -ForegroundColor Cyan
if (-not (Get-SmbShare -Name "U5_SharedHost" -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name "U5_SharedHost" -Path "$BaseDir\SharedHost" -FullAccess "Everyone"
}

Write-Host "Despliegue Hyper-V completado. Resumen de VMs y discos Thin Provisioning:" -ForegroundColor Green
Get-VM -Name "HV-SRV-*" | Format-Table Name, State, ProcessorCount, MemoryAssigned, DynamicMemoryEnabled
Get-VHD -Path "$BaseDir\VHDX\*.vhdx" | Format-Table Path, VhdType, @{N="SizeGB";E={$_.Size/1GB}}, @{N="FileSizeMB";E={[math]::Round($_.FileSize/1MB,2)}}
