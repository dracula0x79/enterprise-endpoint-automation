# Remote Action Engineering Process

Images are illustrations with a generic example, not screenshots of any production system.

![Lifecycle](docs/0-lifecycle.svg)

## Platform architecture
![Infrastructure](docs/1-infrastructure.svg)

The Collector on each device talks to an Engine. The Engine stores activity and results and schedules Remote Actions. The Portal aggregates Engine data for dashboards. Administrators author and trigger actions from the Finder.

## 1. Develop
![Authoring](docs/2-authoring.svg)

One script solves one problem, returns clear outputs and exit codes, and is tested outside Nexthink first.

## 2. Sign
![Signing](docs/3-signing.svg)

With the recommended policy, devices run only trusted signed scripts. The certificate is distributed to Trusted Publishers, for example with Group Policy. Private keys never go into the repository.

## 3 and 4. Import and configure
![Finder](docs/4-finder.svg)

| Setting | Decision |
|---|---|
| Run as | Local System for machine changes; interactive user when the person must see a window |
| Time out | Longer than the worst realistic run time |
| Outputs | Names and types match the script |
| Trigger | Start manually; automate only after a successful pilot |

## 5 and 6. Pilot and run
Run on a few test devices, check the outputs, execution status and local log, then widen the target group gradually.
