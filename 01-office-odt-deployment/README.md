# Office 2024 Deployment & Remediation (ODT)

<img width="1536" height="1024" alt="Office Deployment" src="https://github.com/user-attachments/assets/fcff3443-ad3f-417a-8339-a80d96ceb8b1" />

## Problem
Reinstalling Office across enterprise endpoints can be disrupted by network failures, running applications, and unsaved user work.

## How It Works

```mermaid
flowchart TD
    A([Start]) --> B[Copy Office source locally using Robocopy]
    B --> C{Copy successful?}
    C -- No --> F([Failed])
    C -- Yes --> D{Office apps running?}
    D -- Yes --> E[Warn user and attempt auto-save]
    D -- No --> G{Office installed?}
    E --> H[Graceful close, then force if needed]
    H --> G
    G -- Yes --> I[Uninstall Office and clean cache]
    G -- No --> J[Install Office via ODT]
    I --> J
    J --> K{Exit code = 0?}
    K -- Yes --> L([Success])
    K -- No --> F
    L --> M[Clean staging]
    F --> M
```

## Nexthink Setup

| Setting | Value |
|---|---|
| Context | Local System |
| Parameters | OfficeSharePath, LocalStagingRoot, WarningSeconds |
| Output | PowerShell result object (no native Nexthink SDK output) |

## Design Decisions

- **Robocopy:** Local staging with network retry and resume support.
- **User Warning:** WPF popup or `msg.exe` notification (default 120s).
- **Application Handling:** Best-effort auto-save, graceful close, then forced termination if required.
- **Reinstallation:** Detect existing Office, uninstall, clean cache, and reinstall using ODT.
- **Logging:** Record execution details and errors.
- **Activation:** Managed separately; no product keys stored.

## Logs

- Main: `C:\Temp\Office_Reinstall_<timestamp>.log`
- Robocopy: `C:\Temp\Robocopy_OfficeStage_<timestamp>.log`

## Limitations

- Auto-save is unreliable when running as SYSTEM.
- Forced application closure may cause unsaved data loss.
- Uninstall configuration may remove multiple Office products.
- No file hash verification, rollback, or post-install health check.
- Staging permissions are not explicitly hardened.

## Testing

**Lab version. Not yet production-tested.**

Test network failures, running applications, existing Office installations, and installation results before deployment.
