<#
.SYNOPSIS
    Informe de espacio libre en disco de uno o varios equipos.

.DESCRIPTION
    Consulta por CIM los discos locales (DriveType 3) y marca como ALERTA los que esten
    por debajo del porcentaje indicado. Opcionalmente exporta el resultado a CSV.

.EXAMPLE
    .\Get-DiskSpaceReport.ps1
    .\Get-DiskSpaceReport.ps1 -Equipos SRV-DC01,PC-CLI01 -UmbralPorcentaje 15 -RutaCsv .\discos.csv
#>
param(
    [string[]]$Equipos = @($env:COMPUTERNAME),
    [int]$UmbralPorcentaje = 10,
    [string]$RutaCsv
)

$resultado = foreach ($equipo in $Equipos) {
    try {
        Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3" -ComputerName $equipo -ErrorAction Stop |
            ForEach-Object {
                $libre = [math]::Round(($_.FreeSpace / $_.Size) * 100, 1)
                [PSCustomObject]@{
                    Equipo   = $equipo
                    Unidad   = $_.DeviceID
                    TotalGB  = [math]::Round($_.Size / 1GB, 1)
                    LibreGB  = [math]::Round($_.FreeSpace / 1GB, 1)
                    LibrePct = $libre
                    Estado   = if ($libre -lt $UmbralPorcentaje) { 'ALERTA' } else { 'OK' }
                }
            }
    }
    catch {
        Write-Warning "No se pudo consultar $equipo : $($_.Exception.Message)"
    }
}

$resultado | Sort-Object LibrePct | Format-Table -AutoSize
if ($RutaCsv) { $resultado | Export-Csv -Path $RutaCsv -NoTypeInformation -Encoding UTF8 }
