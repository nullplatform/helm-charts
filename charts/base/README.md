# nullplatform-base

![Version: 2.47.0](https://img.shields.io/badge/Version-2.47.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 2.32.1](https://img.shields.io/badge/AppVersion-2.32.1-informational?style=flat-square)

A Helm chart for deploying the nullplatform base dependencies applications using Kubernetes

**Homepage:** <https://nullplatform.com>

## Installation

```bash
helm repo add nullplatform https://nullplatform.github.io/helm-charts
helm repo update
helm install nullplatform-base nullplatform/nullplatform-base
```

## Maintainers

| Name | Email | Url |
| ---- | ------ | --- |
| Nullplatform | <support@nullplatform.com> |  |

## Source Code

* <https://github.com/nullplatform/helm-charts>

## Requirements

| Repository | Name | Version |
|------------|------|---------|
| https://kubernetes-sigs.github.io/metrics-server | metrics-server | ^3.12.0 |

## Additional gateways

Besides `gateway.internal` and `gateway.public`, the chart can create any number of extra Istio gateways from
`gateway.additional`. Each entry gets the same four resources as the built-in ones: a `Gateway` of class `istio`,
the 80→443 redirect `HTTPRoute` (when `gateway.http.enabled` and `tls.required`), an HPA and a PDB.

```yaml
gateway:
  additional:
    - name: gateway-edge          # required, unique across all gateways
      loadBalancerType: internal  # "internal" (default) or "external"
      azure:
        subnet: aks_lb            # internal LB subnet on AKS
        networkSecurityGroup: ""
      addresses:
        - type: IPAddress
          value: 10.0.0.20
```

- Only `name` is required. `enabled` defaults to `true`, `autoscaling` to 2–10 replicas and `aws.name` to `name`.
- The https listener uses `tls.secretPrivateName` for internal gateways and `tls.secretName` for external ones.
  Set `tlsSecretName` on the entry to use another secret.
- `aws`, `gcp` and `oci` take the same keys as `gateway.internal`; on AKS the subnet goes in `azure.subnet`.
- Scopes attach their routes to these gateways through `additional_private_gateways` /
  `additional_public_gateways` in the container orchestration provider (`tofu-modules` ≥ v9.22.0, `scopes` ≥ 1.19.0).

With `gateway.additional` empty (the default) the rendered manifests are the same as before.

## Configuration

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| cloudwatch.accessLogs.enabled | bool | `false` |  |
| cloudwatch.customMetrics.enabled | bool | `true` |  |
| cloudwatch.enabled | bool | `false` |  |
| cloudwatch.logs.annotation | string | `""` |  |
| cloudwatch.logs.enabled | bool | `true` |  |
| cloudwatch.performanceMetrics.enabled | bool | `true` |  |
| cloudwatch.region | string | `"us-east-1"` |  |
| cloudwatch.retentionDays | int | `7` |  |
| cloudwatch.serviceAccount.annotations | object | `{}` |  |
| customConf.configMapName | string | `""` |  |
| customConf.enabled | bool | `false` |  |
| envoy.filters.preserveExternalRequestId.enabled | bool | `false` |  |
| gateway.additional | list | `[]` | Extra gateways besides internal and public. Each one gets the same Gateway, 80->443 redirect HTTPRoute, HPA and PDB as the two above. Pair them with additional_private_gateways / additional_public_gateways in container orchestration so scopes attach their routes to them. Only `name` is required. Defaults: enabled true, loadBalancerType "internal", autoscaling 2-10, aws.name = name, and the TLS secret is tls.secretPrivateName for "internal" or tls.secretName for "external" (override with tlsSecretName). aws, azure, gcp and oci take the same keys as internal/public; on AKS the internal LB subnet goes in azure.subnet. Example:   additional:     - name: gateway-edge       loadBalancerType: internal       azure:         subnet: aks_lb         networkSecurityGroup: ""       addresses:         - type: IPAddress           value: 10.0.0.20 |
| gateway.http.enabled | bool | `false` |  |
| gateway.inCluster.ports[0] | int | `8080` |  |
| gateway.inCluster.routeOwnership | bool | `true` |  |
| gateway.internal.addresses | object | `{}` |  |
| gateway.internal.autoscaling.maxReplicas | int | `10` |  |
| gateway.internal.autoscaling.minReplicas | int | `2` |  |
| gateway.internal.aws.dns_name | string | `""` |  |
| gateway.internal.aws.name | string | `"k8s-nullplatform-internal"` |  |
| gateway.internal.aws.securityGroups | string | `""` |  |
| gateway.internal.azure.networkSecurityGroup | string | `""` |  |
| gateway.internal.azure_load_balancer_subnet | string | `nil` |  |
| gateway.internal.enabled | bool | `true` |  |
| gateway.internal.gcp.firewallRule | string | `""` |  |
| gateway.internal.loadBalancerSourceRanges | list | `[]` |  |
| gateway.internal.loadBalancerType | string | `"internal"` |  |
| gateway.internal.name | string | `"gateway-private"` |  |
| gateway.internal.oci.loadBalancerType | string | `"lb"` |  |
| gateway.internal.oci.networkSecurityGroupIds | string | `""` |  |
| gateway.internal.oci.securityListManagementMode | string | `"None"` |  |
| gateway.internal.oci.shape | string | `"flexible"` |  |
| gateway.internal.oci.shapeFlexMax | string | `"100"` |  |
| gateway.internal.oci.shapeFlexMin | string | `"10"` |  |
| gateway.internal.oci.subnet | string | `""` |  |
| gateway.public.addresses | object | `{}` |  |
| gateway.public.autoscaling.maxReplicas | int | `10` |  |
| gateway.public.autoscaling.minReplicas | int | `2` |  |
| gateway.public.aws.dns_name | string | `""` |  |
| gateway.public.aws.name | string | `"k8s-nullplatform-internet-facing"` |  |
| gateway.public.aws.securityGroups | string | `""` |  |
| gateway.public.azure.networkSecurityGroup | string | `""` |  |
| gateway.public.azure.subnet | string | `""` |  |
| gateway.public.enabled | bool | `true` |  |
| gateway.public.gcp.firewallRule | string | `""` |  |
| gateway.public.loadBalancerSourceRanges | list | `[]` |  |
| gateway.public.loadBalancerType | string | `"external"` |  |
| gateway.public.name | string | `"gateway-public"` |  |
| gateway.public.oci.loadBalancerType | string | `"lb"` |  |
| gateway.public.oci.networkSecurityGroupIds | string | `""` |  |
| gateway.public.oci.securityListManagementMode | string | `"None"` |  |
| gateway.public.oci.shape | string | `"flexible"` |  |
| gateway.public.oci.shapeFlexMax | string | `"100"` |  |
| gateway.public.oci.shapeFlexMin | string | `"10"` |  |
| gateway.public.oci.subnet | string | `""` |  |
| gateway.routeAttachment.allowedNamespaces | list | `[]` |  |
| gateway.routeAttachment.allowedUsers[0] | string | `"system:serviceaccount:nullplatform-tools:nullplatform-agent"` |  |
| gateway.routeAttachment.enforcement | string | `"Warn"` |  |
| gateway.routeAttachment.extraGateways | list | `[]` |  |
| gateway.useClusterIP | bool | `true` |  |
| gatewayAPI.crds.install | bool | `true` |  |
| gatewayAPI.enabled | bool | `true` |  |
| gateways.enabled | bool | `true` |  |
| global.awsRegion | string | `"us-east-1"` |  |
| global.gatewayApiCrdRef | string | `"v1.5.1"` |  |
| global.installGatewayV2Crd | bool | `true` |  |
| global.provider | string | `"eks"` |  |
| imagePullSecrets.enabled | bool | `false` |  |
| imagePullSecrets.name | string | `"image-pull-secret-nullplatform"` |  |
| imagePullSecrets.password | string | `""` |  |
| imagePullSecrets.registry | string | `""` |  |
| imagePullSecrets.username | string | `""` |  |
| ingressControllers.private.domain | string | `""` |  |
| ingressControllers.private.enabled | bool | `true` |  |
| ingressControllers.private.name | string | `"internal"` |  |
| ingressControllers.private.scope | string | `"Internal"` |  |
| ingressControllers.public.domain | string | `""` |  |
| ingressControllers.public.enabled | bool | `true` |  |
| ingressControllers.public.name | string | `"internet-facing"` |  |
| ingressControllers.public.scope | string | `"External"` |  |
| logging.applicationLogs.enabled | bool | `true` |  |
| logging.controller.image | string | `"public.ecr.aws/nullplatform/k8s-logs-controller:v1.8.0"` |  |
| logging.controller.resources.limits.cpu | string | `"700m"` |  |
| logging.controller.resources.limits.memory | string | `"300Mi"` |  |
| logging.controller.resources.requests.cpu | string | `"100m"` |  |
| logging.controller.resources.requests.memory | string | `"200Mi"` |  |
| logging.datadog.apiKey | string | `""` |  |
| logging.datadog.enabled | bool | `false` |  |
| logging.datadog.logsAnnotation | string | `""` |  |
| logging.datadog.logsEnabled | bool | `true` |  |
| logging.datadog.metricsEnabled | bool | `true` |  |
| logging.datadog.region | string | `""` |  |
| logging.dynatrace.apiKey | string | `""` |  |
| logging.dynatrace.enabled | bool | `false` |  |
| logging.dynatrace.environmentId | string | `""` |  |
| logging.dynatrace.logsEnabled | bool | `true` |  |
| logging.dynatrace.metricsEnabled | bool | `true` |  |
| logging.enabled | bool | `true` |  |
| logging.ensureLease | bool | `true` |  |
| logging.gelf.enabled | bool | `false` |  |
| logging.gelf.host | string | `""` |  |
| logging.gelf.port | string | `""` |  |
| logging.istioAccessLogs.enabled | bool | `false` |  |
| logging.loki.bearerToken | string | `""` |  |
| logging.loki.enabled | bool | `false` |  |
| logging.loki.host | string | `""` |  |
| logging.loki.matchRegex | string | `"container.*.application"` |  |
| logging.loki.password | string | `""` |  |
| logging.loki.port | string | `""` |  |
| logging.loki.user | string | `""` |  |
| logging.mountDockerContainers | bool | `false` |  |
| logging.newrelic.enabled | bool | `false` |  |
| logging.newrelic.licenseKey | string | `""` |  |
| logging.newrelic.logsEnabled | bool | `true` |  |
| logging.newrelic.metricsEnabled | bool | `true` |  |
| logging.newrelic.region | string | `""` |  |
| logging.prometheus.enabled | bool | `false` |  |
| logging.prometheus.exporterPort | int | `2021` |  |
| logging.streams.enabled | bool | `false` |  |
| logging.streams.mountPath | string | `"/etc/null-logs/streams-dd.conf"` |  |
| logging.streams.subPath | string | `"streams-dd.conf"` |  |
| logging.streamsConfigMapName | string | `"streams-dd-config"` |  |
| logging.tolerations | list | `[]` |  |
| metricsServer.enabled | bool | `true` |  |
| namespaces.gateway | string | `"gateways"` |  |
| namespaces.nullplatformApplications | string | `"nullplatform"` |  |
| namespaces.nullplatformTools | string | `"nullplatform-tools"` |  |
| tls.required | bool | `false` |  |
| tls.secretName | string | `"wildcard-tls"` |  |
| tls.secretPrivateName | string | `"wildcard-tls-internal"` |  |

----------------------------------------------
Autogenerated from chart metadata using [helm-docs v1.14.2](https://github.com/norwoodj/helm-docs/releases/v1.14.2)
