# Homelab

Nick Davenock's homelab, run as code: a K3s cluster that [Flux](https://fluxcd.io) keeps in line with Git, and the policies, dashboards and automation around it.

Development happens in a private repository. The public copy, `Thedougler/homelab`, has the parts that are useful elsewhere:

| Path | What it is |
|---|---|
| `clusters/homelab/kyverno-policies/` | [Kyverno](https://kyverno.io) admission policies: pinned images, workload sizing, pod security, rollback for Helm releases, and more |
| `policy/kyverno/` | Tests of those policies, each with resources that pass and resources that fail |
| `dashboards/lib/` | A [Jsonnet](https://jsonnet.org) library for Grafana dashboards |
| `dashboards/showcase/` | The dashboard that is public at [stats.nickdavenock.pro](https://stats.nickdavenock.pro) |

## Run the policy tests

Install the [Kyverno CLI](https://kyverno.io/docs/kyverno-cli/), then run:

```sh
kyverno test policy/kyverno
```

## Ask a question or report a problem

Open an issue on GitHub. Pull requests there can't be merged, because the copy is overwritten from the private repository.

## Licence

[MIT](LICENSE)
