# WebView2 Detection and Repair

<img width="1672" height="941" alt="image" src="https://github.com/user-attachments/assets/6f73f202-c5a5-4915-98d0-fcd69c111117" />


## Problem
Apps such as Microsoft Teams can fail when WebView2 is registered but its files are missing.

## How it works
```mermaid
flowchart TD
A([Detect]) --> B{Registered version?}
B -- No --> N[NotInstalled]
B -- Yes --> C{Executable on disk?}
C -- Yes --> H([Healthy])
C -- No --> X[Broken]
N --> R[Verify signature of offline installer]
X --> R
R --> S[If broken: back up and remove stale key]
S --> T[Silent install]
T --> V{Healthy now?}
V -- Yes --> OK([Repaired])
V -- No --> KO([Failed])
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Local System |
| Parameters | InstallerPath (repair only) |
| Output | State / Status (String) |

## Design decisions
- Detection checks files, not only the registry.
- Detection and repair are separate, so repair targets affected devices only.

## Logs
- Location: `C:\Windows\Temp\EA-WebView2Detect.log`, `C:\Windows\Temp\EA-WebView2Repair.log`.
- Use: see the result and any error on the device when a Remote Action fails.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
