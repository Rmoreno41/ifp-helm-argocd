{{/*
Nombre de los recursos. Por defecto es el nombre del chart; cada entorno
vive en su propio namespace, así que no hay choque de nombres.
*/}}
{{- define "ifp.fullname" -}}
{{- default .Chart.Name .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Etiquetas de selección. Son fijas: el Deployment y el Service encuentran
los pods con ellas, y el selector de un Deployment no se puede cambiar.
*/}}
{{- define "ifp.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
Etiquetas comunes de todos los recursos: las de selección más información
del chart, la versión y el entorno.
*/}}
{{- define "ifp.labels" -}}
{{ include "ifp.selectorLabels" . }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
entorno: {{ .Values.entorno }}
{{- end -}}
