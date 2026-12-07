<#
.SYNOPSIS
    Procedimiento de baja de un empleado en Active Directory.

.DESCRIPTION
    Aplica los pasos habituales cuando una persona deja la empresa:
      1. Guarda sus grupos en un CSV por si hay que revertir la baja.
      2. Deshabilita la cuenta (no se borra: se conserva para auditoria).
      3. Anota en la descripcion la fecha de baja y el numero de ticket.
      4. Quita al usuario de sus grupos (el grupo primario "Usuarios del dominio" no aparece en MemberOf).
      5. Mueve la cuenta a la OU de bajas.

.EXAMPLE
    .\Disable-ADUserOffboarding.ps1 -Usuario luis.moreno -Ticket INC0010023 -OuBajas "OU=Bajas,OU=Empresa,DC=lab,DC=local" -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$Usuario,
    [Parameter(Mandatory)][string]$Ticket,
    [Parameter(Mandatory)][string]$OuBajas,
    [string]$CarpetaRegistro = ".\bajas"
)

Import-Module ActiveDirectory -ErrorAction Stop

$cuenta = Get-ADUser -Identity $Usuario -Properties MemberOf
$fecha  = Get-Date -Format "yyyy-MM-dd"

# 1. Copia de seguridad de los grupos
New-Item -ItemType Directory -Path $CarpetaRegistro -Force | Out-Null
$grupos = $cuenta.MemberOf | ForEach-Object { Get-ADGroup -Identity $_ }
$grupos | Select-Object Name, DistinguishedName |
    Export-Csv -Path (Join-Path $CarpetaRegistro "$Usuario-grupos-$fecha.csv") -NoTypeInformation -Encoding UTF8

if ($PSCmdlet.ShouldProcess($Usuario, "Deshabilitar, quitar grupos y mover a $OuBajas")) {
    # 2 y 3. Deshabilitar y documentar
    Disable-ADAccount -Identity $cuenta
    Set-ADUser -Identity $cuenta -Description "BAJA $fecha - $Ticket"

    # 4. Quitar de los grupos
    foreach ($g in $grupos) {
        Remove-ADGroupMember -Identity $g -Members $cuenta -Confirm:$false
    }

    # 5. Mover a la OU de bajas
    Move-ADObject -Identity $cuenta.DistinguishedName -TargetPath $OuBajas

    Write-Host "Baja de $Usuario completada ($Ticket). Grupos guardados en $CarpetaRegistro." -ForegroundColor Green
}
