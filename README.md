# Enterprise Endpoint Engineering & Automation

**PowerShell | Nexthink | Windows Endpoint Management | Software Deployment | Remediation**

A technical portfolio of Windows endpoint automation examples, designed as Nexthink Remote Actions.

## About

I have professional experience building and using endpoint automation in enterprise environments, including software deployment, application upgrades, remediation and user notifications.

The code here is a set of generic portfolio versions, written separately from production work. It contains no employer source code, configuration or data.

## Projects

| # | Project | Focus |
|---|---|---|
| 01 | [Office 2024 Deployment](01-office-odt-deployment) | ODT, local staging, installation validation |
| 02 | [WebView2 Detection & Repair](02-webview2-health) | Troubleshooting and targeted remediation |
| 03 | [Endpoint Health](03-endpoint-health) | Temp cleanup, DISM, SFC |
| 04 | [Restart Management](04-restart-management) | Uptime detection and user prompt |
| 05 | [Application Upgrade](05-application-upgrade) | MSI/EXE upgrades for VPN and workspace clients |
| 06 | [Splunk Forwarder](06-splunk-forwarder) | Silent agent installation (lab example) |
| 07 | [PST Discovery](07-pst-discovery) | Report-only file inventory |

## How It Works

```mermaid
flowchart LR
N[Nexthink Remote Action] --> S[PowerShell on the endpoint]
S --> P[Pre-checks]
P --> A[Action]
A --> V[Verification]
V --> O[Outputs to Nexthink]
S --> L[Local log]
```

## Engineering Principles

- **Reliability:** Check prerequisites and results.
- **Safety:** Change only what is needed.
- **Security:** Verify installer signatures and keep credentials out of scripts.
- **Observability:** Clear outputs and local logs.

## Status

These are lab versions and have not yet been tested. Each project README has its own testing notes.

## Disclaimer

This is an independent portfolio, not affiliated with or endorsed by any employer or software vendor. All trademarks belong to their respective owners. Use at your own risk.
