<#
.SYNOPSIS
    Da de alta usuarios de Active Directory a partir de un archivo CSV.

.DESCRIPTION
    Lee un CSV con las columnas Nombre, Apellido, Departamento y Puesto y, por cada fila:
      - genera el SamAccountName con el formato nombre.apellido (sin tildes, en minusculas),
      - crea el usuario en la OU del departamento,
      - lo anade al grupo global del departamento (GG_<Departamento>),
      - le obliga a cambiar la contrasena en el primer inicio de sesion.
    Si el usuario ya existe, lo indica y pasa al siguiente.
    Con -WhatIf muestra lo que haria sin crear nada.

.PARAMETER RutaCsv
    Ruta del archivo CSV (separado por comas, codificacion UTF-8).

.PARAMETER OuBase
    OU que contiene las OUs de departamento. Ejemplo: "OU=Empresa,DC=lab,DC=local".

.EXAMPLE
    .\New-ADUsersFromCsv.ps1 -RutaCsv .\usuarios_ejemplo.csv -OuBase "OU=Empresa,DC=lab,DC=local" -WhatIf

.NOTES
    Requiere el modulo ActiveDirectory (RSAT) y permisos para crear usuarios.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$RutaCsv,
    [Parameter(Mandatory)][string]$OuBase
)

Import-Module ActiveDirectory -ErrorAction Stop

# Quita tildes y caracteres especiales para el nombre de usuario
function ConvertTo-SinTildes([string]$Texto) {
    $normalizado = $Texto.Normalize([Text.NormalizationForm]::FormD)
    ($normalizado.ToCharArray() | Where-Object {
        [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne [Globalization.UnicodeCategory]::NonSpacingMark
    }) -join '' -replace '[^a-zA-Z]', ''
}

$dominio  = (Get-ADDomain).DNSRoot
$password = Read-Host "Contrasena inicial para los usuarios nuevos" -AsSecureString
$usuarios = Import-Csv -Path $RutaCsv -Encoding UTF8

foreach ($u in $usuarios) {
    $sam   = ("{0}.{1}" -f (ConvertTo-SinTildes $u.Nombre), (ConvertTo-SinTildes $u.Apellido)).ToLower()
    $ou    = "OU=$($u.Departamento),$OuBase"
    $grupo = "GG_$($u.Departamento)"

    if (Get-ADUser -Filter "SamAccountName -eq '$sam'") {
        Write-Warning "El usuario $sam ya existe. Se omite."
        continue
    }

    if ($PSCmdlet.ShouldProcess($sam, "Crear usuario en $ou")) {
        New-ADUser -Name "$($u.Nombre) $($u.Apellido)" `
                   -GivenName $u.Nombre -Surname $u.Apellido `
                   -SamAccountName $sam -UserPrincipalName "$sam@$dominio" `
                   -Department $u.Departamento -Title $u.Puesto `
                   -Path $ou -AccountPassword $password `
                   -ChangePasswordAtLogon $true -Enabled $true
        Add-ADGroupMember -Identity $grupo -Members $sam
        Write-Host "Creado $sam y anadido a $grupo" -ForegroundColor Green
    }
}
