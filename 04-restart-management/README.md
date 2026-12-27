# Uptime and Restart Management

## Problem
Long-running devices miss updates, but forced restarts lose user work.

## How it works
```mermaid
flowchart TD
A[Get-DeviceUptime as SYSTEM] --> B{Over threshold?}
B -- No --> Z([No action])
B -- Yes --> C[Show-RestartPrompt as user]
C --> D{User choice}
D -- Yes --> E([Restart scheduled])
D -- No --> F([Postponed])
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Uptime: Local System. Prompt: interactive user |
| Parameters | ThresholdDays, DelayMinutes |
| Outputs | UptimeDays, RestartRecommended, UserChoice (String) |

## Design decisions
- The user decides; nothing is forced.
- With Fast Startup enabled, a shutdown may not reset the reported uptime.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
