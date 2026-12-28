{{- /*
Renders one Istio gateway: the Gateway, its 80->443 redirect HTTPRoute, HPA and PDB.
gateway.internal, gateway.public and every gateway.additional entry go through here,
so all of them stay in step when the chart changes.

Parameters (dict):
  root       - the chart's root context ($)
  name       - Gateway name
  gateway    - the gateway's values (loadBalancerType, addresses, autoscaling, aws, azure, gcp, oci)
  secret     - TLS secret for the https listener ("" leaves certificateRefs out)
  awsName    - AWS NLB name (EKS)
  azureSubnet - subnet of the internal Azure LB (AKS, loadBalancerType "internal")
  inClusterPorts - ports of the in-cluster-<port> listeners (only gateway.internal)
  inClusterMtls - whether those listeners require Istio mTLS

The caller resolves secret, awsName and azureSubnet because internal and public read
them from different values.
*/ -}}
{{- define "nullplatform-base.gateway" -}}
{{- $root := .root -}}
{{- $gw := .gateway -}}
{{- $name := .name -}}
{{- $provider := $root.Values.global.provider -}}
{{- $internalLB := eq $gw.loadBalancerType "internal" -}}
apiVersion: gateway.networking.k8s.io/v1beta1
kind: Gateway
metadata:
  name: {{ $name }}
  namespace: {{ $root.Values.namespaces.gateway }}
  annotations:
    {{- if $root.Values.gateway.useClusterIP }}
    networking.istio.io/service-type: ClusterIP
    external-dns.alpha.kubernetes.io/target: {{ $gw.aws.dns_name }}
    {{- else }}
    {{- if eq $provider "eks" }}
    service.beta.kubernetes.io/aws-load-balancer-name: {{ .awsName }}
    service.beta.kubernetes.io/aws-load-balancer-scheme: {{ ternary "internal" "internet-facing" $internalLB | quote }}
    service.beta.kubernetes.io/aws-load-balancer-type: "nlb"
    service.beta.kubernetes.io/aws-load-balancer-nlb-target-type: "ip"
    service.beta.kubernetes.io/aws-load-balancer-ssl-ports: "443"
    service.beta.kubernetes.io/aws-load-balancer-backend-protocol: "tcp"
    service.beta.kubernetes.io/aws-load-balancer-healthcheck-port: "15021"
    service.beta.kubernetes.io/aws-load-balancer-healthcheck-path: "/healthz/ready"
    service.beta.kubernetes.io/aws-load-balancer-healthcheck-protocol: "http"
    {{- if $gw.aws.securityGroups }}
    service.beta.kubernetes.io/aws-load-balancer-security-groups: {{ $gw.aws.securityGroups | quote }}
    service.beta.kubernetes.io/aws-load-balancer-manage-backend-security-group-rules: "false"
    {{- end }}
    {{- else if eq $provider "aks" }}
    {{- if $internalLB }}
    service.beta.kubernetes.io/azure-load-balancer-internal: 'true'
    {{- with .azureSubnet }}
    service.beta.kubernetes.io/azure-load-balancer-internal-subnet: {{ . | quote }}
    {{- end }}
    {{- else }}
    service.beta.kubernetes.io/azure-load-balancer-internal: 'false'
    {{- end }}
    service.beta.kubernetes.io/port_443_health-probe_protocol: "tcp"
    {{- if $gw.azure.networkSecurityGroup }}
    service.beta.kubernetes.io/azure-load-balancer-security-groups: {{ $gw.azure.networkSecurityGroup | quote }}
    {{- end }}
    {{- else if eq $provider "gke" }}
    networking.gke.io/load-balancer-type: {{ ternary "Internal" "External" $internalLB | quote }}
    service.beta.kubernetes.io/port_443_health-probe_protocol: "tcp"
    {{- if $gw.gcp.firewallRule }}
    # GCP firewall rule is managed externally via Terraform
    # Firewall rule name: {{ $gw.gcp.firewallRule }}
    {{- end }}
    {{- else if eq $provider "oke" }}
    service.beta.kubernetes.io/oci-load-balancer-internal: {{ ternary "true" "false" $internalLB | quote }}
    oci.oraclecloud.com/load-balancer-type: {{ $gw.oci.loadBalancerType | default "lb" | quote }}
    service.beta.kubernetes.io/oci-load-balancer-shape: {{ $gw.oci.shape | default "flexible" | quote }}
    {{- if eq ($gw.oci.shape | default "flexible") "flexible" }}
    service.beta.kubernetes.io/oci-load-balancer-shape-flex-min: {{ $gw.oci.shapeFlexMin | default "10" | quote }}
    service.beta.kubernetes.io/oci-load-balancer-shape-flex-max: {{ $gw.oci.shapeFlexMax | default "100" | quote }}
    {{- end }}
    {{- if $gw.oci.subnet }}
    service.beta.kubernetes.io/oci-load-balancer-subnet1: {{ $gw.oci.subnet | quote }}
    {{- end }}
    service.beta.kubernetes.io/oci-load-balancer-security-list-management-mode: {{ $gw.oci.securityListManagementMode | default "None" | quote }}
    {{- if $gw.oci.networkSecurityGroupIds }}
    oci.oraclecloud.com/oci-network-security-groups: {{ $gw.oci.networkSecurityGroupIds | quote }}
    {{- end }}
    service.beta.kubernetes.io/oci-load-balancer-backend-protocol: "TCP"
    {{- else }}
    {{- /* Default annotations for other providers */}}
    service.beta.kubernetes.io/port_443_health-probe_protocol: "tcp"
    {{- end }}
    {{- end }}
spec:
  gatewayClassName: istio
  {{- with $gw.addresses }}
  addresses:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  listeners:
  {{- if $root.Values.gateway.http.enabled }}
    - name: http
      port: 80
      protocol: HTTP
      allowedRoutes:
        namespaces:
          {{- /* Without TLS there is no https listener, so app routes must bind here. */}}
          from: {{ ternary "Same" "All" $root.Values.tls.required }}
  {{- end }}
  {{- if $root.Values.tls.required }}
    - name: https
      port: 443
      protocol: HTTPS
    {{- with .secret }}
      tls:
        certificateRefs:
          - group: ''
            kind: Secret
            name: {{ . }}
    {{- end }}
      allowedRoutes:
        namespaces:
          from: All
  {{- end }}
  {{- with .inClusterPorts }}
    {{- include "inClusterListeners" (dict "ports" . "mtls" $.inClusterMtls) | trim | nindent 4 }}
  {{- end }}
{{- if and $root.Values.gateway.http.enabled $root.Values.tls.required }}
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: {{ $name }}-http-redirect
  namespace: {{ $root.Values.namespaces.gateway }}
spec:
  parentRefs:
    - group: gateway.networking.k8s.io
      kind: Gateway
      name: {{ $name }}
      sectionName: http
  rules:
    - filters:
        - type: RequestRedirect
          requestRedirect:
            scheme: https
            statusCode: 301
{{- end }}
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: {{ $name }}
  namespace: {{ $root.Values.namespaces.gateway }}
spec:
  # Match the generated Deployment by reference
  # Note: Do not use `kind: Gateway`.
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: {{ $name }}-istio
  minReplicas: {{ $gw.autoscaling.minReplicas }}
  maxReplicas: {{ $gw.autoscaling.maxReplicas }}
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: {{ $name }}
  namespace: {{ $root.Values.namespaces.gateway }}
spec:
  maxUnavailable: 50%
  selector:
    # Match the generated Deployment by label.
    # Istio dropped `istio.io/gateway-name` in 1.24 for the Gateway API standard
    # key below. With the old key this selector matches zero pods, so the PDB
    # silently protects nothing.
    matchLabels:
      gateway.networking.k8s.io/gateway-name: {{ $name }}
{{- end -}}
