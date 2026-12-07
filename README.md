# PowerShell para administración de sistemas

Scripts para automatizar tareas habituales de un administrador de sistemas Windows y Active Directory, pensados para probarse en mi [homelab](https://github.com/justinalexander091106-w/homelab). Están comentados y los que hacen cambios admiten `-WhatIf`.

| Script | Qué hace |
|---|---|
| [`New-ADUsersFromCsv.ps1`](scripts/New-ADUsersFromCsv.ps1) | Alta masiva de usuarios en AD desde un CSV: OU por departamento, grupo `GG_` y cambio de contraseña obligatorio |
| [`Disable-ADUserOffboarding.ps1`](scripts/Disable-ADUserOffboarding.ps1) | Baja de empleado: guarda los grupos, deshabilita, documenta el ticket y mueve a la OU de bajas |
| [`Get-DiskSpaceReport.ps1`](scripts/Get-DiskSpaceReport.ps1) | Informe de espacio libre en disco de varios equipos, con alerta por umbral |
| [`Get-ComputerInventory.ps1`](scripts/Get-ComputerInventory.ps1) | Inventario de hardware y sistema (modelo, nº de serie, CPU, RAM, último arranque) |

## Uso

```powershell
# Ver qué haría sin cambiar nada
.\scripts\New-ADUsersFromCsv.ps1 -RutaCsv .\scripts\usuarios_ejemplo.csv -OuBase "OU=Empresa,DC=lab,DC=local" -WhatIf
```

Requisitos: Windows PowerShell 5.1 o PowerShell 7, y el módulo **ActiveDirectory** (RSAT) para los scripts de AD.

## Decisiones de diseño

- **`-WhatIf` (`SupportsShouldProcess`):** los scripts que modifican AD se prueban en seco antes de ejecutarlos.
- **Las bajas no borran la cuenta:** se deshabilita y se conserva para auditoría; los grupos quedan guardados en un CSV para poder revertir.
- **Contraseñas con `Read-Host -AsSecureString`:** nunca se escriben en el script ni en el CSV.
- **CIM en lugar de WMI clásico:** `Get-CimInstance` es el método actual y trabaja sobre WinRM.
