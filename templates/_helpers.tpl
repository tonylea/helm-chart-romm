{{- define "romm.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "romm.labels" -}}
{{ include "romm.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end }}

{{/* The chart's claims: the values key, the default name's suffix and the mount path, in mount order. */}}
{{- define "romm.claims" -}}
- key: resources
  suffix: resources
  mountPath: /romm/resources
- key: assets
  suffix: assets
  mountPath: /romm/assets
- key: redisData
  suffix: redis-data
  mountPath: /redis-data
{{- end }}

{{- define "romm.claimMode" -}}
{{- $persistence := index .root.Values.persistence .claim.key -}}
{{- $ephemeral := eq (toString $persistence.enabled) "false" -}}
{{- if and $ephemeral $persistence.existingClaim -}}
{{- fail (printf "persistence.%s.enabled is false, so persistence.%s.existingClaim can't be set" .claim.key .claim.key) -}}
{{- end -}}
{{- if $persistence.existingClaim -}}
existing
{{- else if $ephemeral -}}
ephemeral
{{- else -}}
created
{{- end -}}
{{- end }}

{{- define "romm.claimName" -}}
{{- $persistence := index .root.Values.persistence .claim.key -}}
{{ $persistence.existingClaim | default $persistence.claimName | default (printf "%s-%s" .root.Release.Name .claim.suffix) }}
{{- end }}
