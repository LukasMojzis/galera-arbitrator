# Galera Arbitrator for Percona XtraDB Cluster 8.4

Small container image for running `garbd` as a Galera arbitrator compatible with Percona XtraDB Cluster 8.4.

The arbitrator does not store data. It only joins the Galera group to participate in quorum voting, which is useful for a site-local arbiter in a Nomad system job.

Published image:

```text
ghcr.io/lukasmojzis/galera-arbitrator:8.4
```

This project intentionally does not publish `latest`. The image tag tracks the PXC major LTS line.

## Compatibility

The image is based on:

```text
percona/percona-xtradb-cluster:8.4
```

`garbd` is installed from the matching Percona package repository already configured in that base image:

```text
percona-xtradb-cluster-garbd
```

During local verification on 2026-06-07, the base image contained Percona XtraDB Cluster packages `8.4.8-8.1.el9.x86_64`, and the matching arbitrator package candidate was:

```text
percona-xtradb-cluster-garbd-8.4.8-8.1.el9.x86_64
```

The package came from the Percona `pxc-84-lts` yum repository configured in the base image. At that time the image repo file identified it as `pxc-84-lts-testing-x86_64`.

## Runtime Configuration

The container runs `garbd` as PID 1 by default.

Environment variables:

| Variable | Default | Description |
| --- | --- | --- |
| `GARBD_GROUP` | `grenames-pxc` | Galera group name. |
| `GARBD_ADDRESS` | `gcomm://pxc.service.consul:4567` | Cluster address. |
| `GARBD_NAME` | container hostname, or `garbd` | Arbitrator node name. |
| `GARBD_LOG` | `/dev/stdout` | garbd log target. |
| `GARBD_OPTIONS` | unset | Extra raw options appended to the `garbd` command. |
| `GARBD_CONFIG` | unset | Optional explicit garbd config file path mounted into the container. |

No Docker `HEALTHCHECK` is included. A generic process check would not prove quorum participation, and `garbd` does not expose a lightweight health endpoint.

## Local Testing

Build:

```bash
docker build -t galera-arbitrator:8.4 .
```

Check the binary:

```bash
docker run --rm galera-arbitrator:8.4 garbd --help
docker run --rm galera-arbitrator:8.4 sh -lc 'command -v garbd && garbd --help >/dev/null || true'
```

Check runtime library links:

```bash
docker run --rm galera-arbitrator:8.4 sh -lc 'ldd "$(command -v garbd)" | tee /tmp/ldd.out && ! grep -q "not found" /tmp/ldd.out'
```

Start with environment variables:

```bash
docker run --rm \
  -e GARBD_GROUP=grenames-pxc \
  -e GARBD_ADDRESS=gcomm://pxc.service.consul:4567 \
  -e GARBD_NAME=garbd-site0 \
  galera-arbitrator:8.4
```

The locally verified image size on 2026-06-07 was:

```text
1173679534 bytes
```

The base `percona/percona-xtradb-cluster:8.4` image was `1149836734 bytes` at the same time. The arbitrator layer adds the matching `garbd` package and required runtime packages.

You can re-check size locally with:

```bash
docker image inspect galera-arbitrator:8.4 --format '{{.Size}} bytes'
```

The GitHub workflow also runs `docker buildx imagetools inspect` after publishing so the pushed image manifest and platform details are visible in the workflow output.

## Publishing

GitHub Actions is the authoritative CI/CD path. The workflow builds on pushes to `main` and on git tags, then publishes to GHCR with Docker Buildx.

Published tags:

| Git ref | Image tags |
| --- | --- |
| `main` | `ghcr.io/lukasmojzis/galera-arbitrator:8.4` |
| git tag | matching git tag |

The workflow logs in to GHCR with `GITHUB_TOKEN` and applies OCI labels for source repo, title, description, revision, and created timestamp.

## Git Remotes

The intended long-term workflow is:

- Gitea as `origin` once `git.grenames.cz` is available.
- GitHub as an additional remote used for Actions and GHCR publishing.

Example remote setup:

```bash
git remote add origin git@git.grenames.cz:LukasMojzis/galera-arbitrator.git
git remote add github git@github.com:LukasMojzis/galera-arbitrator.git
```

Push to Gitea:

```bash
git push origin main
```

Push to GitHub for CI/CD and GHCR publishing:

```bash
git push github main
git push github --tags
```

If the repositories do not exist yet, create them first. GitHub must contain `LukasMojzis/galera-arbitrator` for the GHCR package path and OCI source label to match this project.

## Gitea Actions

GitHub Actions remains the primary publishing implementation.

An optional `.gitea/workflows/docker.yml` is included for Gitea installations that support GitHub Actions-compatible workflows. It is intentionally configured with generic registry secrets:

```text
REGISTRY_USERNAME
REGISTRY_TOKEN
```

For a Gitea mirror, set those secrets to credentials that can push to the desired registry. To publish to GHCR from Gitea, keep:

```text
REGISTRY=ghcr.io
IMAGE_NAME=lukasmojzis/galera-arbitrator
```

If the deployed Gitea version does not support the `gitea.ref` context or the Docker metadata/build actions used by the workflow, adjust `.gitea/workflows/docker.yml` to the context names and runner image supported by that instance. Do not rely on Gitea for the primary image build while the database-backed Gitea service is being restored.

## Nomad Task Snippet

```hcl
task "garbd" {
  driver         = "docker"
  kill_timeout   = "30s"
  shutdown_delay = "10s"

  config {
    image        = "ghcr.io/lukasmojzis/galera-arbitrator:8.4"
    network_mode = "host"
    hostname     = "garbd-${meta.site}"
  }

  env {
    GARBD_GROUP   = "grenames-pxc"
    GARBD_ADDRESS = "gcomm://pxc.service.consul:4567"
    GARBD_NAME    = "garbd-${meta.site}"
    GARBD_LOG     = "/dev/stdout"
  }

  service {
    provider = "consul"
    name     = "pxc-garbd"

    tags = [
      "mysql",
      "pxc",
      "garbd",
      "role:arbiter",
      "site:${meta.site}"
    ]
  }

  resources {
    cpu    = 100
    memory = 128
  }
}
```
