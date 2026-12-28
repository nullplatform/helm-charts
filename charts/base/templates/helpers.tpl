{{- define "outputCommands" -}}
{{/* Export commands for retrieving gateway external IPs */}}
export GATEWAY_PRIVATE_EXTERNAL_IP=$(kubectl get services --namespace {{ .Values.namespaces.gateway }} | grep {{ .Values.gateway.internal.name }} | awk '{print $4}')
export GATEWAY_PUBLIC_EXTERNAL_IP=$(kubectl get services --namespace {{ .Values.namespaces.gateway }} | grep {{ .Values.gateway.public.name }} | awk '{print $4}')
{{- end -}}
{{- define "inClusterListeners" -}}
{{- $mtls := .mtls }}
{{- range .ports }}
- name: in-cluster-{{ int . }}
  port: {{ int . }}
  protocol: {{ ternary "HTTPS" "HTTP" $mtls }}
  hostname: "*.svc.cluster.local"
{{- if $mtls }}
  tls:
    mode: Terminate
    options:
      gateway.istio.io/tls-terminate-mode: ISTIO_MUTUAL
{{- end }}
  allowedRoutes:
    namespaces:
      from: All
{{- end }}
{{- end -}}
