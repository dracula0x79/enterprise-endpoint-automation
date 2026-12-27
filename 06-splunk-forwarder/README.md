# Splunk Universal Forwarder Install

## Problem
Endpoints need a consistent log forwarder that points to central management.

## How it works
```mermaid
flowchart TD
A([Start]) --> B{Service exists?}
B -- Yes --> Z([AlreadyInstalled])
B -- No --> C[Copy package to protected staging]
C --> D{Batch hash and MSI signature OK?}
D -- No --> G([Failed])
D -- Yes --> E[Run security team batch file]
E --> F{Exit code and service OK?}
F -- Yes --> H([Installed-Running])
F -- No --> G
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Local System |
| Parameters | PackagePath, BatchSha256, BatchName |
| Output | Status (String) |

## Design decisions
- Configuration stays in the batch file owned by the security team. It is not published here.
- Get the approved hash with `Get-FileHash install.bat`.

## Logs
- Location: `C:\Windows\Temp\EA-Splunk.log`, `C:\Windows\Temp\EA-Splunk-batch.log`.
- Use: see the result and any error on the device when a Remote Action fails.

## Testing
Not yet tested.
