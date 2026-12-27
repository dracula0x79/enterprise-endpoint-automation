# Endpoint Health Remediation

<img width="1672" height="941" alt="image" src="https://github.com/user-attachments/assets/c0f7ceef-3f71-45b4-8b52-ff604d7663dc" />


## Problem
Slow or unstable devices often have large temp folders or a damaged Windows image.

## How it works
```mermaid
flowchart TD
A([Start]) --> B{Windows Temp over threshold?}
B -- Yes --> C[Delete files older than N days]
B -- No --> D[DISM ScanHealth]
C --> D
D --> E{Repairable?}
E -- Yes --> F[RestoreHealth then SFC]
E -- No --> G([Report])
F --> G
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Local System |
| Parameters | TempThresholdMB, OlderThanDays |
| Outputs | TempSizeMB, FilesRemoved, ImageHealth (String) |

## Design decisions
- Acts only when a problem is detected.
- Supports -WhatIf for a dry run.
- A scan can take many minutes; set the Remote Action timeout accordingly.

## Logs
- Location: `C:\Windows\Temp\EA-Health.log`.
- Use: see the result and any error on the device when a Remote Action fails.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
