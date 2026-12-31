# Changelog

All notable changes to this project will be documented in this file. See [commit-and-tag-version](https://github.com/absolute-version/commit-and-tag-version) for commit guidelines.

## [1.1.0](https://github.com/tonylea/helm-chart-romm/compare/v1.0.1...v1.1.0) (2026-12-31)

### Features

* add a service type, annotations and an optional Ingress ([fffa262](https://github.com/tonylea/helm-chart-romm/commit/fffa26233a77a8584562f38ba95df30cde788287))
* leave the container's resources unset unless the user sets them ([60f5453](https://github.com/tonylea/helm-chart-romm/commit/60f5453a96ede83bba324d995a6b58a11d9549a0))
* let users add volumes and mounts to the pod ([2efb746](https://github.com/tonylea/helm-chart-romm/commit/2efb746ccfc9c38a7ce46941ca1cc777285afad1))
* let users choose the access modes of the claims the chart makes ([f6ade71](https://github.com/tonylea/helm-chart-romm/commit/f6ade71860cecd779b8b8fe29f736a0a73f162ec))
* let users keep the claims the chart makes when the release goes ([d72a3cd](https://github.com/tonylea/helm-chart-romm/commit/d72a3cdb04c0cf98f6ccc4d3f9522181891fa7a7))
* let users set the pod's and the container's securityContext ([92e9c91](https://github.com/tonylea/helm-chart-romm/commit/92e9c917d8831fff04e1c6e79bda605bb42f9862))
* let users set tolerations, nodeSelector and imagePullSecrets ([934730a](https://github.com/tonylea/helm-chart-romm/commit/934730ab5e2b27bbbbd8767e7c6989c258703840))
* mount existing claims and let redisData be an emptyDir ([db550b4](https://github.com/tonylea/helm-chart-romm/commit/db550b469d8d8c2a27e6cda0cb29e991e776233c))

### Bug Fixes

* pass env numbers and maps to RomM as written ([87171ea](https://github.com/tonylea/helm-chart-romm/commit/87171ea4d2461a0eb2b713bd4ea690de425ffa69))
* stop liveness depending on the database and make the probes values ([fd87480](https://github.com/tonylea/helm-chart-romm/commit/fd8748029e8a32a8f1bf494665f8324ba42e058a))

### Documentation

* say where uploads are staged and what an empty library loses ([07bd76c](https://github.com/tonylea/helm-chart-romm/commit/07bd76c2cf0222bf6874c3d2cecbf417611bd618))

## [1.0.1](https://github.com/tonylea/helm-chart-romm/compare/v1.0.0...v1.0.1) (2026-11-14)

### Bug Fixes

* turn off service links, so a Service named romm can't set RomM's ROMM_PORT ([25de265](https://github.com/tonylea/helm-chart-romm/commit/25de265dd1784fe2325cbf973087e46b396252e5))

## 1.0.0 (2026-11-14)

### Features

* deploy RomM against an existing database, with claims for its resources, assets and task queue, a library volume and config.yml from values ([f094548](https://github.com/tonylea/helm-chart-romm/commit/f09454814fbbfb0bf524a362ba80883364f88bd7))

### Bug Fixes

* hash only config into the pod's checksum, so a chart release alone doesn't restart RomM ([fe24abf](https://github.com/tonylea/helm-chart-romm/commit/fe24abfe14494f4a58016ee8abd538e39cc16feb))

### Documentation

* describe the chart, its values and how to contribute ([62bbebb](https://github.com/tonylea/helm-chart-romm/commit/62bbebb4bdb0d03f7acfb24b3b3cca12ab9aa4b0))
