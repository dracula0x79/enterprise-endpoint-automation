# Office 2024 Deployment (ODT)

<img width="1536" height="1024" alt="image" src="https://github.com/user-attachments/assets/fcff3443-ad3f-417a-8339-a80d96ceb8b1" />


## Problem
Deploying large Office sources over the network is fragile and hard to verify.

## How it works
```mermaid
flowchart TD
A([Start]) --> B{Product already installed?}
B -- Yes --> Z([AlreadyInstalled])
B -- No --> C{Disk space and source OK?}
C -- No --> F([Failed])
C -- Yes --> D[Copy to protected staging]
D --> E{setup.exe signed by Microsoft?}
E -- No --> F
E -- Yes --> G[Generate XML and run ODT]
G --> H{Verified in registry?}
H -- Yes --> I([Installed])
H -- No --> F
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Local System |
| Parameters | SourcePath, Product, Edition |
| Output | Status (String) |


## Design decisions
- One script covers Office, Visio and Project.
- Local staging avoids failures caused by network drops.
- Activation (KMS or MAK) is handled outside the script; no keys are stored here.

## Logs
- Location: `C:\Windows\Temp\EA-Office.log`.
- Use: see the result and any error on the device when a Remote Action fails.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
