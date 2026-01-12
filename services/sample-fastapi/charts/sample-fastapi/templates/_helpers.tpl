{{- define "sample-fastapi.name" -}}
sample-fastapi
{{- end -}}

{{- define "sample-fastapi.fullname" -}}
{{- printf "%s" (include "sample-fastapi.name" .) -}}
{{- end -}}
