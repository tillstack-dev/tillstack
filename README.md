# tillstack

The Roboshop microservices on Azure Kubernetes Service: nine services, built and deployed with Terraform, GitHub Actions, Helm and Argo CD.

**Status:** work in progress. Repository set up, nothing deployed yet.

## Layout

| Path | Holds |
|---|---|
| `terraform/dns` | The shared DNS zone. Never destroyed |
| `terraform/foundation` | Network, registry and Key Vault |
| `terraform/platform` | The AKS cluster. Destroyed after every session |
| `terraform/workload` | What runs on the cluster. Destroyed after every session |
| `app` | The services |
| `charts` | Helm charts |
| `scripts` | What the `make` commands run |
| `docs/adr` | Architecture decisions and the reasons for them |

## Commands

Run `make` to list them. `make up` shows each plan and asks before it builds anything. `make down` removes the workload and platform layers, and leaves foundation and DNS alone.

## Before the first commit

```bash
pre-commit install
```
