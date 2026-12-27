# Application Upgrade from a File Share

<img width="1672" height="941" alt="image" src="https://github.com/user-attachments/assets/a76e510b-b18e-47df-bfa4-0ed70563943e" />


## Problem
VPN and workspace clients need in-place upgrades without user interaction.

## How it works
```mermaid
flowchart TD
A([Start]) --> B{Installed and older than target?}
B -- No --> Z([Skip])
B -- Yes --> C[Copy to protected staging]
C --> D{Signature and publisher valid?}
D -- No --> F([Failed])
D -- Yes --> E[Silent MSI or EXE install]
E --> G{Exit code and version OK?}
G -- Yes --> H([Upgraded])
G -- No --> F
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Local System |
| Parameters | InstallerPath, DisplayName, TargetVersion, Publisher, ExeArguments |
| Output | Status (String) |

## Scripts
- `Update-GlobalProtect.ps1`: MSI upgrade.
- `Update-CitrixWorkspace.ps1`: full EXE installer.
- `Update-ApplicationFromShare.ps1`: generic version for other applications.

## Design decisions
- Examples: GlobalProtect (MSI), Citrix Workspace full installer (EXE).
- Confirm silent switches in the vendor documentation for your version.
- A VPN upgrade can disconnect remote users; pilot first and tell users.
- The computer account needs read access to the share.

## Logs
- Location: `C:\Windows\Temp\EA-AppUpgrade.log`, `C:\Windows\Temp\EA-Update-GlobalProtect.log`, `C:\Windows\Temp\EA-Update-CitrixWorkspace.log`.
- Use: see the result and any error on the device when a Remote Action fails.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
