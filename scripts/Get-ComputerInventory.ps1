<#
.SYNOPSIS
    Inventario basico de hardware y sistema de equipos Windows.

.DESCRIPTION
    Recoge por CIM: sistema operativo y version, fabricante, modelo, numero de serie,
    procesador, RAM y ultimo arranque. Util para el inventario de un service desk.

.EXAMPLE
    .\Get-ComputerInventory.ps1 -Equipos SRV-DC01,PC-CLI01 -RutaCsv .\inventario.csv
#>
param(
    [string[]]$Equipos = @($env:COMPUTERNAME),
    [string]$RutaCsv
)

$inventario = foreach ($equipo in $Equipos) {
    try {
        $sesion = New-CimSession -ComputerName $equipo -ErrorAction Stop
        $so   = Get-CimInstance -CimSession $sesion -ClassName Win32_OperatingSystem
        $cs   = Get-CimInstance -CimSession $sesion -ClassName Win32_ComputerSystem
        $bios = Get-CimInstance -CimSession $sesion -ClassName Win32_BIOS
        $cpu  = Get-CimInstance -CimSession $sesion -ClassName Win32_Processor | Select-Object -First 1

        [PSCustomObject]@{
            Equipo         = $equipo
            Sistema        = $so.Caption
            Version        = $so.Version
            Fabricante     = $cs.Manufacturer
            Modelo         = $cs.Model
            NumeroSerie    = $bios.SerialNumber
            Procesador     = $cpu.Name
            RAM_GB         = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
            UltimoArranque = $so.LastBootUpTime
        }
        Remove-CimSession $sesion
    }
    catch {
        Write-Warning "No se pudo inventariar $equipo : $($_.Exception.Message)"
    }
}

$inventario | Format-List
if ($RutaCsv) { $inventario | Export-Csv -Path $RutaCsv -NoTypeInformation -Encoding UTF8 }
