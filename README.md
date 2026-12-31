# helm-chart-romm

Deploys [RomM](https://romm.app/) from its official image, [`rommapp/romm`](https://github.com/rommapp/romm).
RomM scans a library of retro game ROMs, fetches their metadata and artwork, and serves them to browse, download and play in the browser.

The chart runs one replica:

- A Deployment that stops the old pod before starting the new one.
  RomM's task queue is a Valkey inside the pod, so one pod runs at a time whatever access modes the claims have.
- A PersistentVolumeClaim each for `/romm/resources` (fetched covers, screenshots and manuals), `/romm/assets` (uploaded saves and states) and `/redis-data` (the built-in Valkey's logins, tasks and downloaded metadata).
  They're ordinary claims the chart owns, so their sizes can be raised in the values; most storage classes allow claims to grow but not shrink.
  Each can instead be a claim made elsewhere, and `/redis-data` can be dropped to an `emptyDir`.
- The library volume at `/romm/library`, an empty directory unless another volume is given.
- `config.yml` from the values, in a ConfigMap mounted read-only at `/romm/config`.
  The pod restarts when it changes.
- A Service on RomM's port, 8080, and an optional Gateway API `HTTPRoute` or Ingress to it.
- A start-up, liveness and readiness probe.
  Start-up and readiness use RomM's `/api/heartbeat`; liveness uses `/`, the static page nginx serves.
  Start-up gets 5 minutes, since the image waits for Valkey and runs the database migrations before RomM listens.

RomM needs a database server, which the chart doesn't deploy.
RomM exposes no Prometheus metrics, so the chart has no `ServiceMonitor` or dashboards.

## Values

| Value | Default |
| --- | --- |
| `image.repository` | `rommapp/romm` |
| `image.tag` | the chart's `appVersion` |
| `timezone` | `Etc/UTC` |
| `authSecretKey.existingSecret` | none; required |
| `authSecretKey.key` | `key` |
| `database.driver` | `mariadb` |
| `database.host` | none; required |
| `database.port` | `3306` |
| `database.name` | `romm` |
| `database.user` | `romm` |
| `database.password.existingSecret` | none; required |
| `database.password.key` | `password` |
| `envFromSecret` | none |
| `env` | none |
| `config` | none |
| `resources` | none |
| `startupProbe` | `/api/heartbeat` every 10 seconds, failing after 30 attempts |
| `livenessProbe` | `/` every 30 seconds |
| `readinessProbe` | `/api/heartbeat` |
| `persistence.resources.existingClaim` | none |
| `persistence.resources.claimName` | `<release>-resources` |
| `persistence.resources.size` | `10Gi` |
| `persistence.resources.storageClassName` | the cluster's default class |
| `persistence.resources.accessModes` | `[ReadWriteOnce]` |
| `persistence.resources.resourcePolicy` | none |
| `persistence.assets.existingClaim` | none |
| `persistence.assets.claimName` | `<release>-assets` |
| `persistence.assets.size` | `10Gi` |
| `persistence.assets.storageClassName` | the cluster's default class |
| `persistence.assets.accessModes` | `[ReadWriteOnce]` |
| `persistence.assets.resourcePolicy` | none |
| `persistence.redisData.enabled` | `true` |
| `persistence.redisData.existingClaim` | none |
| `persistence.redisData.claimName` | `<release>-redis-data` |
| `persistence.redisData.size` | `1Gi` |
| `persistence.redisData.storageClassName` | the cluster's default class |
| `persistence.redisData.accessModes` | `[ReadWriteOnce]` |
| `persistence.redisData.resourcePolicy` | none |
| `library.readOnly` | `false` |
| `library.volume` | an `emptyDir` |
| `podSecurityContext` | none |
| `securityContext` | none |
| `extraVolumes` | none |
| `extraVolumeMounts` | none |
| `imagePullSecrets` | none |
| `nodeSelector` | none |
| `tolerations` | none |
| `affinity` | none |
| `service.type` | `ClusterIP` |
| `service.annotations` | none |
| `ingress.enabled` | `false` |
| `ingress.className` | none |
| `ingress.annotations` | none |
| `ingress.hosts` | none; required when enabled |
| `ingress.tls` | none |
| `httpRoute.enabled` | `false` |
| `httpRoute.parentRefs` | none; required when enabled |
| `httpRoute.hostnames` | none |

`authSecretKey` names a Secret holding the key RomM signs sessions and tokens with, passed as `ROMM_AUTH_SECRET_KEY`; `openssl rand -hex 32` makes one.
Without it the image would make a new key on every start, logging everyone out, so the chart requires it.

`database` is passed as `ROMM_DB_DRIVER`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` and `DB_PASSWD`.
`driver` is `mariadb`, `mysql` or `postgresql`; set `port` to match.
The database and user have to exist; RomM creates its tables on start-up.

`envFromSecret` names a Secret whose keys are RomM variable names, all passed to RomM: the place for metadata providers' keys, such as `IGDB_CLIENT_ID`, `IGDB_CLIENT_SECRET` or `SCREENSCRAPER_PASSWORD`.
`env` sets any other [RomM variable](https://docs.romm.app/latest/reference/environment-variables/) by name, for example `ENABLE_SCHEDULED_RESCAN: true`.
A string is passed as it is, and a number or boolean as its JSON text, so `SESSION_MAX_AGE_SECONDS: 2592000` reaches RomM as `2592000`.
A map is the rest of the container's `env` entry, so a variable can come from a Secret:

```yaml
env:
  IGDB_CLIENT_ID:
    valueFrom:
      secretKeyRef:
        name: romm-metadata
        key: igdb-client-id
```

`config` is written as RomM's [`config.yml`](https://docs.romm.app/latest/reference/configuration-file/): exclusions, platform bindings and versions, folder structure, scan priorities and EmulatorJS settings.
It's mounted read-only, so changes made in RomM's Library Management don't persist past a restart; change the values instead.

Each probe is passed to the container as written, so any field can be overridden; `null` leaves that probe out.
`/api/heartbeat` queries the database and lists the library, so as a liveness check it would get RomM killed during a database outage; liveness uses `/` instead.
The trade-off is that liveness won't notice a backend that hangs without exiting, which readiness takes out of the Service but doesn't restart.

`library.volume` is any Kubernetes volume source, holding RomM's [folder structure](https://docs.romm.app/latest/getting-started/folder-structure/), for example `roms/{platform}` and `bios/{platform}`.
RomM writes to it when ROMs are uploaded or deleted, so it's read-write unless `library.readOnly` is `true`.
With no `library.volume`, the library is an `emptyDir`, and ROMs uploaded to it are lost when the pod is replaced.

Uploads from the browser are staged in chunks on the `resources` volume, under `tmp/uploads`, before they're assembled into the library.
An upload bigger than that volume's free space fails, so size `persistence.resources.size` for the largest ROM uploaded.
Setting `ROMM_TMP_PATH` in `env` stages them there instead.

Each `persistence` entry's `existingClaim` names a PersistentVolumeClaim made elsewhere, such as one on NFS, which the pod mounts; the chart then makes no claim for that volume, and `claimName`, `size`, `storageClassName`, `accessModes` and `resourcePolicy` are unused.
`claimName` is only the name of the claim the chart makes.

`persistence.<volume>.resourcePolicy` is empty by default, or `keep`, which puts `helm.sh/resource-policy: keep` on the claim the chart makes.
With it empty the claim goes with the release, so these all delete the chart's claim and, with a `Delete` reclaim policy on its storage class, the data in it:

- Uninstalling the release.
- Changing `claimName`, which makes a new claim and drops the old one.
- Setting `existingClaim`, which stops the chart making its claim.

`keep` has to be applied in an upgrade before the one that changes `claimName` or sets `existingClaim`; applied in the same upgrade, the claim is already no longer the release's to keep.
A kept claim is left behind by an uninstall, and has to be deleted by hand.

`persistence.redisData.enabled: false` makes `/redis-data` an `emptyDir` and the chart makes no claim for it; the volume goes with the pod, so what the Valkey holds is lost whenever the pod is replaced:

- Logins: everyone has to sign in again.
- Running and queued tasks.
- Downloaded metadata such as LaunchBox's, which comes back only when its scheduled update runs or one is started by hand.

`enabled: false` together with `existingClaim` fails the render.
`resources` and `assets` have no such switch, since they hold data that shouldn't vanish with the pod.

`extraVolumes` and `extraVolumeMounts` add Kubernetes volumes to the pod and volume mounts to the container, after the chart's own, for example a CA bundle from a ConfigMap.

`podSecurityContext` and `securityContext` are the pod's and the container's `securityContext`, passed through as written; the chart sets neither.
The image creates a `romm` user and group, both 1000, and owns `/romm` and `/redis-data` by them, and it starts nginx as that user when it runs as root, so it can also run as 1000 from the start:

```yaml
podSecurityContext:
  runAsUser: 1000
  runAsGroup: 1000
  fsGroup: 1000
```

Volumes that already hold files written as root keep that owner.
`fsGroup` changes a volume's group only where the storage class supports it, so such a volume may need its files changed by hand before RomM can write to them.

`ingress` makes an Ingress to the Service when `enabled`, laid out as `helm create` makes it.
Each of `hosts` has a `host` and `paths` of `path` and `pathType`, and `tls` is a list of `secretName` and `hosts`:

```yaml
ingress:
  enabled: true
  className: nginx
  hosts:
    - host: romm.example.invalid
      paths:
        - path: /
          pathType: Prefix
  tls:
    - secretName: romm-tls
      hosts:
        - romm.example.invalid
```

`httpRoute` and `ingress` are independent, and either, both or neither can be enabled.

## Requirements

- A MariaDB, MySQL or PostgreSQL server, with a database and a user for RomM.
- The auth key's and the database password's Secrets.
- A storage class for the claims the chart makes, the cluster's default unless named.
- The Gateway API's `HTTPRoute` CRD, when `httpRoute.enabled` is set.

## Usage

```sh
helm repo add romm https://tonylea.github.io/helm-chart-romm
helm install romm romm/romm --values my-values.yaml
```

```yaml
timezone: Europe/London
authSecretKey:
  existingSecret: romm-auth
database:
  host: mariadb.databases
  password:
    existingSecret: romm-database
envFromSecret: romm-metadata
library:
  volume:
    hostPath:
      path: /srv/games
      type: Directory
config:
  exclude:
    platforms:
      - ps2
```

## Development

Pull requests run:

- `helm lint --strict`, and the rendered chart checked by kubeconform against Kubernetes 1.37, with `ci/kind-values.yaml`.
- helm-unittest's tests in `tests/`.
- An install and upgrade with chart-testing in a kind cluster, against a throwaway MariaDB from `ci/kind`.

Commits follow Conventional Commits.
Releases are versioned and tagged automatically from `main`, and published to the Helm repository on this repo's GitHub Pages.
