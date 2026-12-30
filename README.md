# Small server starter

One small server on AWS, described in code, with monitoring that has been tested by breaking it on purpose.

It is for a business that needs one website or app looked after properly, without a large platform.

## What you get

- **Terraform** sets up the network, the server, daily backups and a warning when the month looks expensive.
- **Docker Compose** runs a small example shop, Caddy (automatic https), Prometheus, Alertmanager and Grafana.
- **Alerts in plain sentences.** Each one says what is wrong and what to do first.
- **A practice outage** that breaks the site in two ways and times how long the message takes.

## Try it on your own computer

You need Docker.

    cd stack
    GRAFANA_PASSWORD=choose-one HTTP_PORT=8080 HTTPS_PORT=8443 docker compose up -d --wait

The shop is at http://localhost:8080 and Grafana at http://localhost:3000 (user `admin`).

Then run the practice outage. It takes about ten minutes and cleans up after itself:

    bash drill/drill.sh

The last result is in [drill/last-run.md](drill/last-run.md).

## Put it on AWS

This costs money from the first hour. Look up `t3.small`, a 20 GB disk and one public address in the AWS price calculator first.

    cd terraform
    terraform init
    terraform apply \
      -var site_address=shop.example.com \
      -var repo=https://github.com/you/small-server-starter \
      -var commit=$(git rev-parse HEAD) \
      -var budget_email=you@example.com

Point your domain at the `address` it prints. `terraform destroy` removes everything.

## Choices, and why

| Choice | Why | What it costs |
|---|---|---|
| One server, not Kubernetes | One person can understand and repair it | If the server stops, the site stops |
| No SSH port | Sign-in goes through AWS Session Manager, so there is no key to lose and no port to attack | It needs the AWS command line |
| The Grafana password is write-only | It goes straight to AWS and never into Terraform's state file | Needs Terraform 1.11 or newer |
| Grafana isn't on the internet | You open it through a tunnel | One extra command |
| The site is checked through the front door | It finds problems that "the process is running" would miss | Checked from the same server, so it can't see an AWS outage. Add an outside check for that |
| A fixed commit is installed | The same code gives the same server | You change the number to update |
| Few alerts | People stop reading a noisy channel | Some slow problems show only on the dashboard |

## Tested

- `terraform test`: 7 checks against a pretend AWS, including that only ports 80 and 443 are open.
- `promtool test rules`: 6 situations, including two that must stay quiet.
- The practice outage, on a real machine, run twice. The first message came after 90 and 86 seconds, and there were no false alarms.
- A Trivy scan. Two remarks are left on purpose: the server may call any web address, because updates and certificates come from many places, and network flow logs are off, because they cost extra and nobody would read them here.

**Not tested:** `terraform apply` on a real AWS account.
