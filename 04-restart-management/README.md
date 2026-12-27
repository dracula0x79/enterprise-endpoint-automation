# Uptime and Restart Management

<img width="1672" height="941" alt="image" src="https://github.com/user-attachments/assets/021ce76c-8b8b-4e7a-8a35-43428d4fc418" />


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

## Logs
- Location: `C:\Windows\Temp\EA-Uptime.log`. The restart prompt logs to `%TEMP%\EA-RestartPrompt.log` of the signed-in user.
- Use: see the result and any error on the device when a Remote Action fails.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
