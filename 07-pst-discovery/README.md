# PST File Discovery

<img width="1536" height="1024" alt="image" src="https://github.com/user-attachments/assets/0f3a8c2f-41bc-43c1-8754-275c4a89c76b" />

## Problem
Local PST files are a backup and data-governance risk.

## How it works
```mermaid
flowchart TD
A([Start]) --> B[Scan local user profiles]
B --> C[Count files and total size]
C --> D[Send count and size to Nexthink]
C --> E[Keep paths in the local log]
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Local System |
| Outputs | PstCount, PstTotalMB (String) |

## Design decisions
- Report only; nothing is moved or deleted.
- File paths are not sent off the device.

## Logs
- Location: `C:\Windows\Temp\EA-Pst.log`.
- Use: see the result and any error on the device when a Remote Action fails.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
