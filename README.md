# Enterprise Endpoint Automation

![Endpoint Automation](docs/banner.svg)

PowerShell examples for Windows endpoint management, designed as Nexthink Remote Actions.

## About

I have professional experience building and using endpoint automation in enterprise environments, including software deployment, application upgrades, remediation and user notifications.

The code here is a set of generic portfolio versions, written separately from production work. It contains no employer source code, configuration or data.

## Projects
| # | Project | Shows |
|---|---|---|
| 01 | [Office 2024 deployment](01-office-odt-deployment) | ODT, staging, signature and result validation |
| 02 | [WebView2 detect and repair](02-webview2-health) | Troubleshooting and targeted remediation |
| 03 | [Endpoint health](03-endpoint-health) | Conditional DISM, SFC and cleanup |
| 04 | [Restart management](04-restart-management) | SYSTEM vs. user context, user experience |
| 05 | [Application upgrade](05-application-upgrade) | MSI and EXE lifecycle (VPN, workspace clients) |
| 06 | [Splunk forwarder](06-splunk-forwarder) | Silent agent onboarding |
| 07 | [PST discovery](07-pst-discovery) | Inventory with privacy in mind |

## Architecture (Nexthink V6)

### Servers and applications
![Infrastructure](docs/1-infrastructure.svg)

### Remote Action flow
![Flow](docs/architecture.svg)

## Engineering Process

Illustrations use a generic example. They are not screenshots of any production system.

![Lifecycle](docs/0-lifecycle.svg)

### 1. Develop and test
![Authoring](docs/2-authoring.svg)

### 2. Sign
![Signing](docs/3-signing.svg)

### 3 and 4. Import and configure
![Finder](docs/4-finder.svg)

### 5 and 6. Pilot and run
Run on a few test devices, check outputs, execution status and the local log, then widen the target group gradually.

## Usage
- Windows PowerShell 5.1, elevated unless the project says otherwise.
- Scripts that change the system through staging or repair support `-WhatIf`.
- Outside Nexthink, results print to the console.
- In Nexthink, declare the parameters and String outputs listed in each README, and sign scripts with your own certificate.

## Status
These are lab versions and have not yet been tested. Each project README has its own testing notes.

## Disclaimer
Not affiliated with or endorsed by any employer or vendor. All trademarks belong to their owners. Use at your own risk.
