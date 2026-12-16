{{- define "guess-game.name" -}}
guess-game
{{- end -}}

{{- define "guess-game.backendImage" -}}
{{ printf "%s/%s:%s" .Values.dockerHubUser .Values.image.backend.repository .Values.image.backend.tag }}
{{- end -}}

{{- define "guess-game.frontendImage" -}}
{{ printf "%s/%s:%s" .Values.dockerHubUser .Values.image.frontend.repository .Values.image.frontend.tag }}
{{- end -}}
