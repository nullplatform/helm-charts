# nullplatform-agent

![Version: 5.1.0](https://img.shields.io/badge/Version-5.1.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 2.32.1](https://img.shields.io/badge/AppVersion-2.32.1-informational?style=flat-square)

Agent used to interact with services, scopes and telemetry inside a cluster

**Homepage:** <https://nullplatform.com>

## Installation

```bash
helm repo add nullplatform https://nullplatform.github.io/helm-charts
helm repo update
helm install nullplatform-agent nullplatform/nullplatform-agent \
  --set image.tag=<agent-version>
```

`image.tag` is required: the chart does not pick an agent version. The published versions are
listed at https://gallery.ecr.aws/nullplatform/controlplane-agent. Set it to `latest` to keep
following the newest release, which is what the chart did by default up to 3.x.

## Maintainers

| Name | Email | Url |
| ---- | ------ | --- |
| Nullplatform | <support@nullplatform.com> |  |

## Source Code

* <https://github.com/nullplatform/helm-charts>

## Admission policy

`admissionPolicy.create: true` adds a ValidatingAdmissionPolicy that keeps the writes of the agent
and its workers inside namespaces labeled `nullplatform=true`. It is off by default and needs
Kubernetes 1.30+.

It applies to the agent's ServiceAccount, every `worker.serviceAccounts` entry and the `default`
ServiceAccount of each worker namespace. For them:

- create, update, delete and exec are allowed only in namespaces labeled `nullplatform=true`;
- a namespace can be created only with that label and a name that is not reserved (`default`,
  `kube-*`, the agent and worker namespaces, and `admissionPolicy.reservedNamespaces`);
- namespaces cannot be modified or deleted, and cluster-scoped objects cannot be written.

The policy only covers writes: what the agent and its workers can read is set by RBAC alone.

### Before turning it on

Label the existing namespaces the agent and its workers write to:

- the agent namespace, where the agent creates its workers, and any other worker namespace;
- the workload namespace (`K8S_NAMESPACE`), where the k8s scope keeps its deploy lock;
- any other existing namespace where scopes or services run.

```bash
kubectl label namespace <namespace> nullplatform=true
```

Namespaces created by the k8s scope already carry the label.

### Writes outside labeled namespaces

Some packages manage objects in a shared namespace that should not carry the label, such as the
Istio policies endpoint-exposer manages in the gateway namespace. List those writes in
`admissionPolicy.allowedWrites`. A write passes only on the listed namespaces, API groups and
resources, and only on objects whose `nullplatform.com/managed-by` label has one of the
`managedBy` values, so objects managed by others cannot be changed or relabeled. Subresources are
not covered.

```yaml
admissionPolicy:
  create: true
  allowedWrites:
    - namespaces: [gateways]
      apiGroups: [security.istio.io]
      resources: [authorizationpolicies, requestauthentications]
      managedBy: [http-route-access-control, http-route-access-control-baseline]
```

Admission policies and webhooks are evaluated independently: if another one in the cluster
denies these writes, it needs its own exception.

### Checking and turning it off

A denied write fails with `ValidatingAdmissionPolicy '<release>-<namespace>-namespaces' ... denied
request` followed by the rule it broke, for example that the namespace is not labeled
`nullplatform=true`. List the policy with `kubectl get validatingadmissionpolicy`. Set
`admissionPolicy.create: false` to remove the policy and its binding.

## Configuration

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| admissionPolicy | object | `{"allowedWrites":[],"create":false,"reservedNamespaces":[]}` | ValidatingAdmissionPolicy that confines the writes of the agent and its workers to namespaces labeled `nullplatform=true`, whatever their RBAC scope. It matches the agent's ServiceAccount, every `worker.serviceAccounts` entry and `default` in each worker namespace. They may create, update, delete and exec only in labeled namespaces, create a namespace only with that label and a name that is not reserved, and never modify or delete a namespace. The worker namespaces and the deploy lock namespace (`K8S_NAMESPACE`) need the label too, or the agent cannot create its workers or take the lock. Off by default: label those namespaces first, then turn it on. Always Deny, with failurePolicy Fail. Needs Kubernetes 1.30+. |
| admissionPolicy.allowedWrites | list | `[]` | Writes allowed in namespaces without the label, e.g. the gateway namespace for services that manage Istio policies there. A write passes only when the namespace, API group and resource are listed and the object carries `nullplatform.com/managed-by` with one of the `managedBy` values: on the new object for create, on the existing one for delete, and on both for update, so objects managed by others cannot be changed or relabeled. It applies to the resource itself, not to its subresources. `serviceAccounts` limits the entry to the agent's ServiceAccount or `worker.serviceAccounts` names (empty: every identity the policy matches). Every field but `serviceAccounts` is required and `*` is not accepted. Admission policies only deny: another policy or webhook in the cluster that denies these writes needs its own exception. |
| admissionPolicy.reservedNamespaces | list | `[]` | Namespaces that cannot be created, besides `default`, `kube-*`, the agent's namespace and the worker namespaces, which are always reserved. |
| affinity | object | `{}` |  |
| args[0] | string | `"--tags=$(TAGS)"` |  |
| args[1] | string | `"--apikey=$(NP_API_KEY)"` |  |
| args[2] | string | `"--runtime=host"` |  |
| args[3] | string | `"--command-executor-env=NP_API_KEY=$(NP_API_KEY)"` |  |
| args[4] | string | `"--command-executor-debug"` |  |
| args[5] | string | `"--webserver-enabled"` |  |
| args[6] | string | `"--command-executor-git-command-repos $(AGENT_REPO)"` |  |
| autoscaling.enabled | bool | `false` |  |
| autoscaling.maxReplicas | int | `2` |  |
| autoscaling.minReplicas | int | `1` |  |
| autoscaling.targetCPUUtilizationPercentage | int | `80` |  |
| configuration.create | bool | `true` |  |
| configuration.secretName | string | `"nullplatform-agent-secret"` |  |
| configuration.values.AGENT_REPO | string | `""` |  |
| configuration.values.NP_API_KEY | string | `""` |  |
| configuration.values.NP_LOG_LEVEL | string | `"DEBUG"` |  |
| configuration.values.TAGS | string | `"gato:negro"` |  |
| fullnameOverride | string | `""` |  |
| github | object | `{"apps":[],"mountPath":"/etc/nullplatform/github-apps","secret":{"create":false,"name":""}}` | GitHub credentials for cloning the command repos: one set per GitHub organization, each with its own App ID and private key. Orgs not listed here keep using the credential embedded in their repo URL. |
| github.apps | list | `[]` | One entry per GitHub organization; empty disables GitHub App auth. Each entry takes `org`, `appId` and one key source: `privateKeySecretKey` (a file from the Secret), `privateKeySsmParameter` (AWS SSM, needs IRSA on the serviceAccount) or `privateKey` (inline PEM, requires `secret.create: true`). `installationId` is optional; when unset it is resolved from the org. |
| github.mountPath | string | `"/etc/nullplatform/github-apps"` | Read-only mount point for the PEM files inside the agent container. |
| github.secret.create | bool | `false` | Create the Secret holding the PEMs from `apps[].privateKey`. Dev only: the keys live in values.yaml. In production leave this false and point `secret.name` at an existing Secret. |
| github.secret.name | string | `""` | Existing Secret holding one PEM per org. Required when `create` is false and any org reads its key from a file. Defaults to "nullplatform-agent-github-apps-<release>" when `create` is true. |
| image.pullPolicy | string | `"Always"` |  |
| image.repository | string | `"public.ecr.aws/nullplatform/controlplane-agent"` |  |
| image.tag | string | `""` | Agent version to run, from https://gallery.ecr.aws/nullplatform/controlplane-agent. Required: the chart does not pick one. `latest` follows the newest release |
| imagePullSecret.create | bool | `false` |  |
| initContainers | list | `[]` |  |
| initScripts | list | `[]` |  |
| lifecycle.preStop.exec.command[0] | string | `"/bin/sh"` |  |
| lifecycle.preStop.exec.command[1] | string | `"-c"` |  |
| lifecycle.preStop.exec.command[2] | string | `"pid=$(pgrep -f agent) && kill -15 $pid && sleep 30"` |  |
| livenessProbe.httpGet.path | string | `"/health"` |  |
| livenessProbe.httpGet.port | int | `8080` |  |
| nameOverride | string | `""` |  |
| namespace | string | `"nullplatform-tools"` |  |
| networkPolicy | object | `{"create":true}` | NetworkPolicy that denies all inbound traffic to the agent pod. The agent opens every connection itself; kubelet probes from its node are not affected. |
| nodeSelector | object | `{}` |  |
| podAnnotations."cluster-autoscaler.kubernetes.io/safe-to-evict" | string | `"false"` |  |
| podAnnotations."karpenter.sh/do-not-disrupt" | string | `"true"` |  |
| podAnnotations.name | string | `"nullplatform-agent"` |  |
| podDisruptionBudget | object | `{"enabled":false}` | Optional PodDisruptionBudget for the agent. Off by default: with a single replica a budget that allows no eviction blocks node drains and cluster upgrades, so the chart refuses `maxUnavailable: 0` and a `minAvailable` that is not below the replica count. Set either minAvailable or maxUnavailable; with neither, the budget uses maxUnavailable: 1. |
| podLabels.name | string | `"nullplatform-agent"` |  |
| podSecurityContext | object | `{}` |  |
| priorityClass.enabled | bool | `true` |  |
| priorityClass.value | int | `500000` |  |
| readinessProbe.httpGet.path | string | `"/health"` |  |
| readinessProbe.httpGet.port | int | `8080` |  |
| replicaCount | int | `1` |  |
| resources | object | `{"limits":{"memory":"1Gi"},"requests":{"cpu":"100m","memory":"256Mi"}}` | Agent container resources. From load tests on t3.medium nodes (64 secrets per deploy): the agent idles at 14-47Mi and, with the parameters-provider value cache, peaks under 143Mi and ~600m; without the cache it went past 2.29Gi and took its node down. The request reflects real use, and the 1Gi memory limit is the safety ceiling: an excess OOM-restarts the agent instead of starving the node. No CPU limit: the spikes are short (~600m for ~2s), and throttling the process that fills the cache delays every retrieve waiting on it. |
| securityContext | object | `{}` |  |
| serviceAccount.additionalNamespaces | list | `[]` | Extra namespaces the agent's rules also apply to when `scope` is `namespace`. |
| serviceAccount.annotations | object | `{}` |  |
| serviceAccount.automount | bool | `true` |  |
| serviceAccount.create | bool | `true` |  |
| serviceAccount.name | string | `"nullplatform-agent"` |  |
| serviceAccount.role.executesScopes | string | `nil` | Whether the agent runs scopes itself (the command-executor flow fed by AGENT_REPO). Null detects it: true when `configuration.values.AGENT_REPO` is set, or when `configuration.create` is false and the chart cannot tell. |
| serviceAccount.role.rules | list | `[]` | Rules of the agent's own Role/ClusterRole. Empty uses the rules the nullplatform/scopes scripts need when `executesScopes` is true, and none otherwise. Managing workers is granted separately, in each worker namespace. |
| serviceAccount.scope | string | `""` | Where the agent's `role.rules` apply: `namespace` (a Role in `namespace` and in each of `additionalNamespaces`) or `cluster` (a ClusterRole). Empty picks `namespace` when the agent only orchestrates workers (workers enabled and `role.executesScopes` false), `cluster` otherwise. The deprecated `clusterWide: true|false` is still honored when `scope` is empty. |
| shutdownDrainTimeoutSeconds | int | `90` | Seconds the agent waits on SIGTERM for the commands it is running to finish and report their result before it disconnects (NP_SHUTDOWN_DRAIN_TIMEOUT, agent >= 0.14.0). Commands still running after that are re-delivered by the platform to the next agent, so size it to your longest action (a start-blue-green takes ~70s). 0 disables the wait. A NP_SHUTDOWN_DRAIN_TIMEOUT in configuration.values takes precedence and skips the check against terminationGracePeriodSeconds. |
| startupProbe | object | `{"failureThreshold":30,"httpGet":{"path":"/health","port":8080},"periodSeconds":10}` | Holds off the liveness and readiness probes until the agent first answers /health, which it does only after cloning every command repo. Without it the liveness probe kills the container after ~30s on a slow clone and the pod restarts, re-cloning from scratch each time. The default allows up to 5 minutes. |
| statefulset.podManagementPolicy | string | `"OrderedReady"` |  |
| statefulset.serviceName | string | `"nullplatform-agent"` |  |
| statefulset.updateStrategy.type | string | `"RollingUpdate"` |  |
| statefulset.volumeClaimTemplates | list | `[]` |  |
| terminationGracePeriodSeconds | int | `120` | Seconds the agent gets to stop after SIGTERM before it is killed. It has to fit the shutdown drain plus the disconnect that follows, so the chart refuses a value that is not at least 10s above shutdownDrainTimeoutSeconds. |
| tolerations[0].effect | string | `"NoExecute"` |  |
| tolerations[0].key | string | `"node.kubernetes.io/not-ready"` |  |
| tolerations[0].operator | string | `"Exists"` |  |
| tolerations[0].tolerationSeconds | int | `300` |  |
| tolerations[1].effect | string | `"NoExecute"` |  |
| tolerations[1].key | string | `"node.kubernetes.io/unreachable"` |  |
| tolerations[1].operator | string | `"Exists"` |  |
| tolerations[1].tolerationSeconds | int | `300` |  |
| topologySpreadConstraints | object | `{"constraints":[],"enabled":false}` | Spread the agent's replicas across nodes. `enabled: true` alone spreads them by kubernetes.io/hostname with ScheduleAnyway; `constraints` replaces that default, and an entry without a labelSelector gets the agent's selector labels. The chart refuses it when the agent never runs more than one replica. |
| volumeMounts | list | `[]` |  |
| volumes | list | `[]` |  |
| worker.allowedRegistries | list | `[]` |  |
| worker.backend | string | `"kubernetes"` |  |
| worker.defaults.env | object | `{}` |  |
| worker.defaults.imagePullSecrets | list | `[]` |  |
| worker.defaults.labels | object | `{}` |  |
| worker.defaults.nodeSelector | object | `{}` |  |
| worker.defaults.resources.limits.cpu | string | `"1"` |  |
| worker.defaults.resources.limits.memory | string | `"2Gi"` |  |
| worker.defaults.resources.requests.cpu | string | `"100m"` |  |
| worker.defaults.resources.requests.memory | string | `"256Mi"` |  |
| worker.defaults.serviceAccount | string | `""` |  |
| worker.grpcPort | int | `50051` |  |
| worker.idleTTL | string | `""` |  |
| worker.namespace | string | `""` |  |
| worker.networkPolicy.create | bool | `true` |  |
| worker.patches | list | `[]` |  |
| worker.pins | list | `[]` |  |
| worker.rbac | object | `{"create":true}` | Grant the agent the Role it needs to manage workers in every worker namespace. |
| worker.rules | list | `[]` |  |
| worker.security | string | `"plaintext"` |  |
| worker.serviceAccounts | list | `[]` |  |
| workloadType | string | `"deployment"` |  |

----------------------------------------------
Autogenerated from chart metadata using [helm-docs v1.14.2](https://github.com/norwoodj/helm-docs/releases/v1.14.2)
