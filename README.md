# Enterprise Endpoint Automation

![Endpoint Automation](docs/banner.svg)

Independent PowerShell examples for Windows endpoint management, inspired by enterprise automation workflows and Nexthink Remote Actions.

## About

This repository is a personal technical portfolio showcasing PowerShell-based endpoint management and automation examples.

The scripts and documentation presented here are **independently developed portfolio samples**, inspired by common enterprise IT scenarios and practical engineering concepts.

**Important clarification:**
- None of the scripts published here are copies of production scripts used at my current or previous workplaces.
- All examples are independently written and maintained for portfolio and educational purposes.
- No employer-owned source code, proprietary configurations, internal documentation, credentials, or organizational data are included.
- These examples may serve as references or starting points for similar implementations, but should be reviewed, adapted, and tested in the target environment before use.
- This repository does not represent or disclose the internal infrastructure, processes, or security practices of any employer.

The professional experience described in this portfolio reflects my own work experience, while the code published here consists of separate, generic implementations.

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


