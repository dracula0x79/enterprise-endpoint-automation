# Splunk Universal Forwarder Install

## Problem
Endpoints need a consistent log forwarder that points to central management.

## How it works
```mermaid
flowchart TD
A([Start]) --> B{Service exists?}
B -- Yes --> Z([AlreadyInstalled])
B -- No --> C[Stage MSI and verify signature]
C --> D[Silent install with deployment server]
D --> E{Service running?}
E -- Yes --> F([Installed-Running])
E -- No --> G([Failed])
```

## Nexthink setup
| Setting | Value |
|---|---|
| Context | Local System |
| Parameters | MsiPath, DeploymentServer |
| Output | Status (String) |

## Design decisions
- Lab example built from the public installer options. Check them against the Splunk documentation for your version.
- No credentials are stored in the script.

## Testing
Not yet tested. Record OS version, PowerShell version, scenario and result here.
