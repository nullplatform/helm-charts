{{/*
Expand the name of the chart.
*/}}
{{- define "agent.name" -}}
{{- default "nullplatform-agent" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "agent.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "agent.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "agent.labels" -}}
helm.sh/chart: {{ include "agent.chart" . }}
{{ include "agent.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "agent.selectorLabels" -}}
app.kubernetes.io/name: {{ include "agent.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "agent.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "agent.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Fail the render when githubTokenInit is set. It was removed in favour of
github.apps, and Helm would otherwise ignore it silently.
*/}}
{{- define "agent.githubTokenInitRemoved" -}}
{{- if .Values.githubTokenInit -}}
{{- fail "githubTokenInit was removed: the agent now mints per-org GitHub App installation tokens natively and renews them, instead of an init container minting one token that never refreshes. Move each App to a `github.apps` entry (see values.yaml) and drop the githubTokenInit block." -}}
{{- end -}}
{{- end -}}

{{/*
Name of the Secret holding one GitHub App private key per org:
github.secret.name when set, otherwise a name derived from the release.
*/}}
{{- define "agent.githubAppsSecretName" -}}
{{- if .Values.github.secret.name -}}
{{- .Values.github.secret.name -}}
{{- else -}}
{{- printf "nullplatform-agent-github-apps-%s" .Release.Name -}}
{{- end -}}
{{- end -}}

{{/*
Validate github.apps. Renders nothing; calls fail on the first invalid entry.
An empty list is valid.
*/}}
{{- define "agent.githubAppsValidate" -}}
{{- $create := .Values.github.secret.create -}}
{{- $secretName := .Values.github.secret.name -}}
{{- $seen := dict -}}
{{- range $i, $app := .Values.github.apps -}}
  {{- if not $app.org -}}
  {{- fail (printf "github.apps[%d]: org is required" $i) -}}
  {{- end -}}
  {{- if not $app.appId -}}
  {{- fail (printf "github.apps[%d] (org %s): appId is required" $i $app.org) -}}
  {{- end -}}
  {{- $org := lower $app.org -}}
  {{- if hasKey $seen $org -}}
  {{- fail (printf "github.apps: duplicate entry for org %s; one entry per org" $org) -}}
  {{- end -}}
  {{- $_ := set $seen $org true -}}
  {{- if $app.privateKeySsmParameter -}}
    {{- if or $app.privateKey $app.privateKeySecretKey -}}
    {{- fail (printf "github.apps[%d] (org %s): privateKeySsmParameter cannot be combined with privateKey or privateKeySecretKey; pick one key source" $i $org) -}}
    {{- end -}}
  {{- else if $create -}}
    {{- if not $app.privateKey -}}
    {{- fail (printf "github.apps[%d] (org %s): github.secret.create is true, so privateKey (the PEM) is required; use privateKeySecretKey with secret.create=false to reference an existing Secret, or privateKeySsmParameter to read the key from AWS SSM" $i $org) -}}
    {{- end -}}
  {{- else -}}
    {{- if $app.privateKey -}}
    {{- fail (printf "github.apps[%d] (org %s): privateKey is set but github.secret.create is false, so nothing would store it; set secret.create=true or reference an existing Secret with privateKeySecretKey" $i $org) -}}
    {{- end -}}
    {{- if not $secretName -}}
    {{- fail (printf "github.apps[%d] (org %s): needs a private key file, so github.secret.name must name an existing Secret (or set secret.create=true, or use privateKeySsmParameter)" $i $org) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- end -}}

{{/*
Render github.apps as the agent's NP_GITHUB_APPS env var: entries separated by
";", fields within an entry by ",". Emits paths, ids and parameter names only,
never key material. An env var rather than args because --github-app is
repeatable and Kubernetes substitutes $(VAR) only inside a single arg value.
*/}}
{{- define "agent.githubAppsEnv" -}}
{{- include "agent.githubTokenInitRemoved" . -}}
{{- include "agent.githubAppsValidate" . -}}
{{- $mountPath := .Values.github.mountPath -}}
{{- $entries := list -}}
{{- range .Values.github.apps -}}
  {{- $org := lower .org -}}
  {{- $fields := list (printf "org=%s" $org) (printf "app-id=%s" (.appId | toString)) -}}
  {{- if .installationId -}}
  {{- $fields = append $fields (printf "installation-id=%s" (.installationId | toString)) -}}
  {{- end -}}
  {{- if .privateKeySsmParameter -}}
  {{- $fields = append $fields (printf "private-key-ssm-parameter=%s" .privateKeySsmParameter) -}}
  {{- else -}}
  {{- $fields = append $fields (printf "private-key=%s/%s" $mountPath (.privateKeySecretKey | default (printf "%s.pem" $org))) -}}
  {{- end -}}
  {{- $entries = append $entries (join "," $fields) -}}
{{- end -}}
{{- if $entries -}}
- name: NP_GITHUB_APPS
  value: {{ join ";" $entries | quote }}
{{- end -}}
{{- end -}}

{{/*
"true" when at least one org reads its private key from a file, meaning the
Secret has to be mounted. Empty otherwise.
*/}}
{{- define "agent.githubAppsNeedsKeyVolume" -}}
{{- $needs := false -}}
{{- range .Values.github.apps -}}
{{- if not .privateKeySsmParameter -}}{{- $needs = true -}}{{- end -}}
{{- end -}}
{{- if $needs -}}true{{- end -}}
{{- end -}}

{{/*
Join a map into "k1=v1,k2=v2" for the agent's NP_WORKER_* env vars.
*/}}
{{- define "agent.kvJoin" -}}
{{- $pairs := list -}}
{{- range $k, $v := . -}}{{- $pairs = append $pairs (printf "%s=%s" $k $v) -}}{{- end -}}
{{- join "," $pairs -}}
{{- end -}}

{{/*
Render shutdownDrainTimeoutSeconds as NP_SHUTDOWN_DRAIN_TIMEOUT, unless
configuration.values already sets it (an explicit env entry would override the
secret's envFrom). The drain has to end before the kill: without
terminationGracePeriodSeconds the pod gets Kubernetes' default of 30s.
*/}}
{{- define "agent.shutdownEnv" -}}
{{- $drain := .Values.shutdownDrainTimeoutSeconds }}
{{- if and (not (kindIs "invalid" $drain)) (not (hasKey (.Values.configuration.values | default dict) "NP_SHUTDOWN_DRAIN_TIMEOUT")) }}
{{- $drain = int $drain }}
{{- if lt $drain 0 }}
{{- fail (printf "shutdownDrainTimeoutSeconds: %d is not valid; use 0 to disable the drain" $drain) }}
{{- end }}
{{- $grace := int (.Values.terminationGracePeriodSeconds | default 30) }}
{{- if gt (add $drain 10) $grace }}
{{- fail (printf "shutdownDrainTimeoutSeconds (%d) must be at least 10s below terminationGracePeriodSeconds (%d): the agent is killed when the grace period runs out, cutting the drain and the disconnect after it" $drain $grace) }}
{{- end }}
- name: NP_SHUTDOWN_DRAIN_TIMEOUT
  value: {{ printf "%ds" $drain | quote }}
{{- end }}
{{- end -}}

{{/*
Render the worker orchestrator config as NP_WORKER_* env for the agent container.
The agent reads these (os.Getenv) to pick the backend and shape worker pods.
*/}}
{{- define "agent.workerEnv" -}}
{{- with .Values.worker }}
- name: NP_WORKER_BACKEND
  value: {{ .backend | default "kubernetes" | quote }}
{{- $security := .security | default "plaintext" }}
{{- if not (has $security (list "plaintext" "mtls" "insecure")) }}
{{- fail (printf "worker.security: %q is not valid; use plaintext or mtls (insecure is a deprecated alias for plaintext)" $security) }}
{{- end }}
- name: NP_WORKER_SECURITY
  value: {{ $security | quote }}
- name: NP_WORKER_NAMESPACE
  value: {{ .namespace | default $.Values.namespace | quote }}
# Stable per-install identity: this agent only ever manages workers labelled with
# it, so two agents in one cluster never collide on worker names or talk to each
# other's workers. The release name is constant across pod restarts.
- name: NP_AGENT_INSTANCE
  value: {{ $.Release.Name | quote }}
{{- if .allowedRegistries }}
- name: NP_ALLOWED_REGISTRIES
  value: {{ join "," .allowedRegistries | quote }}
{{- end }}
{{- if .pins }}
- name: NP_WORKERS
  value: {{ .pins | toJson | quote }}
{{- end }}
{{- if .rules }}
- name: NP_WORKER_RULES
  value: {{ .rules | toJson | quote }}
{{- end }}
{{- $patches := concat (include "agent.workerServiceAccountPatches" $ | fromJsonArray) (.patches | default list) }}
{{- if $patches }}
- name: NP_WORKER_PATCHES
  value: {{ $patches | toJson | quote }}
{{- end }}
{{- if .idleTTL }}
- name: NP_WORKER_IDLE_TTL
  value: {{ .idleTTL | quote }}
{{- end }}
{{- with .defaults }}
{{- if .serviceAccount }}
- name: NP_WORKER_SERVICE_ACCOUNT
  value: {{ .serviceAccount | quote }}
{{- end }}
{{- if .nodeSelector }}
- name: NP_WORKER_NODE_SELECTOR
  value: {{ include "agent.kvJoin" .nodeSelector | quote }}
{{- end }}
{{- if .labels }}
- name: NP_WORKER_LABELS
  value: {{ include "agent.kvJoin" .labels | quote }}
{{- end }}
{{- if .imagePullSecrets }}
- name: NP_WORKER_IMAGE_PULL_SECRETS
  value: {{ join "," .imagePullSecrets | quote }}
{{- end }}
{{- if .env }}
- name: NP_WORKER_ENV
  value: {{ include "agent.kvJoin" .env | quote }}
{{- end }}
{{- with .resources }}
{{- with .requests }}
{{- if .cpu }}
- name: NP_WORKER_CPU_REQUEST
  value: {{ .cpu | quote }}
{{- end }}
{{- if .memory }}
- name: NP_WORKER_MEM_REQUEST
  value: {{ .memory | quote }}
{{- end }}
{{- end }}
{{- with .limits }}
{{- if .cpu }}
- name: NP_WORKER_CPU_LIMIT
  value: {{ .cpu | quote }}
{{- end }}
{{- if .memory }}
- name: NP_WORKER_MEM_LIMIT
  value: {{ .memory | quote }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}{{/* end with .defaults */}}
{{- end }}{{/* end with .Values.worker */}}
{{- end -}}

{{- define "agent.maxReplicas" -}}
{{- if .Values.autoscaling.enabled -}}
{{- int .Values.autoscaling.maxReplicas -}}
{{- else -}}
{{- int .Values.replicaCount -}}
{{- end -}}
{{- end -}}

{{- define "agent.topologySpreadConstraints" -}}
{{- $config := .Values.topologySpreadConstraints | default dict -}}
{{- if not (kindIs "map" $config) -}}
{{- fail "topologySpreadConstraints must be a map with enabled and, optionally, constraints (the list of topology spread constraints)" -}}
{{- end -}}
{{- if $config.enabled -}}
{{- $replicas := int (include "agent.maxReplicas" .) -}}
{{- if le $replicas 1 -}}
{{- fail (printf "topologySpreadConstraints.enabled needs more than one agent replica, but the agent runs at most %d: raise replicaCount (or autoscaling.maxReplicas), or disable topologySpreadConstraints" $replicas) -}}
{{- end -}}
{{- $custom := $config.constraints | default list -}}
{{- if not (kindIs "slice" $custom) -}}
{{- fail "topologySpreadConstraints.constraints must be a list of topology spread constraints" -}}
{{- end -}}
{{- $default := list (dict "maxSkew" 1 "topologyKey" "kubernetes.io/hostname" "whenUnsatisfiable" "ScheduleAnyway") -}}
{{- $selector := dict "matchLabels" (include "agent.selectorLabels" . | fromYaml) -}}
{{- $constraints := list -}}
{{- range ($custom | default $default) -}}
{{- $constraint := deepCopy . -}}
{{- if not (hasKey $constraint "labelSelector") -}}
{{- $_ := set $constraint "labelSelector" $selector -}}
{{- end -}}
{{- $constraints = append $constraints $constraint -}}
{{- end -}}
topologySpreadConstraints:
{{ toYaml $constraints }}
{{- end -}}
{{- end -}}

{{- define "agent.workersEnabled" -}}
{{- $w := .Values.worker -}}
{{- if and (eq ($w.backend | default "kubernetes") "kubernetes") (or $w.allowedRegistries $w.pins) -}}true{{- end -}}
{{- end -}}

{{- define "agent.executesScopes" -}}
{{- $role := .Values.serviceAccount.role | default dict -}}
{{- if not (kindIs "invalid" $role.executesScopes) -}}
{{- if $role.executesScopes -}}true{{- end -}}
{{- else if .Values.configuration.create -}}
{{- if .Values.configuration.values.AGENT_REPO -}}true{{- end -}}
{{- else -}}true{{- end -}}
{{- end -}}

{{- define "agent.runtimeK8s" -}}
{{- $args := .Values.args | default list -}}
{{- range $i, $arg := $args -}}
{{- if eq (toString $arg) "--runtime=k8s" -}}true{{- end -}}
{{- if and (eq (toString $arg) "--runtime") (lt (add1 $i) (len $args)) -}}
{{- if eq (toString (index $args (add1 $i))) "k8s" -}}true{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "agent.validateScope" -}}
{{- if not (has .scope (list "namespace" "cluster" "labeled")) -}}
{{- fail (printf "%s: %q is not valid; use namespace, labeled or cluster" .field .scope) -}}
{{- end -}}
{{- end -}}

{{- define "agent.rbacScope" -}}
{{- $sa := .Values.serviceAccount -}}
{{- $scope := $sa.scope -}}
{{- if not $scope -}}
{{- if not (kindIs "invalid" $sa.clusterWide) -}}
{{- $scope = ternary "cluster" "namespace" $sa.clusterWide -}}
{{- else if and (include "agent.workersEnabled" .) (not (include "agent.executesScopes" .)) -}}
{{- $scope = "namespace" -}}
{{- else -}}
{{- $scope = "cluster" -}}
{{- end -}}
{{- end -}}
{{- include "agent.validateScope" (dict "field" "serviceAccount.scope" "scope" $scope) -}}
{{- $scope -}}
{{- end -}}

{{- define "agent.workerNamespace" -}}
{{- .Values.worker.namespace | default .Values.namespace -}}
{{- end -}}

{{- define "agent.workerNamespaces" -}}
{{- $namespaces := list (include "agent.workerNamespace" .) -}}
{{- range concat (.Values.worker.pins | default list) (.Values.worker.rules | default list) -}}
{{- if .namespace -}}
{{- $namespaces = append $namespaces .namespace -}}
{{- end -}}
{{- end -}}
{{- range $namespaces -}}
{{- if has . (list "kube-system" "kube-public" "kube-node-lease") -}}
{{- fail (printf "worker namespace %q is a Kubernetes system namespace; run workers in their own namespace" .) -}}
{{- end -}}
{{- end -}}
{{- toJson (uniq $namespaces) -}}
{{- end -}}

{{- define "agent.validateWorkerServiceAccounts" -}}
{{- $workerNamespace := include "agent.workerNamespace" . -}}
{{- $agentServiceAccount := include "agent.serviceAccountName" . -}}
{{- $placements := concat (.Values.worker.pins | default list) (.Values.worker.rules | default list) -}}
{{- $names := list -}}
{{- $packages := list -}}
{{- range .Values.worker.serviceAccounts | default list -}}
{{- $sa := . -}}
{{- if not .name -}}
{{- fail "worker.serviceAccounts: every entry needs a name" -}}
{{- end -}}
{{- if eq .name "default" -}}
{{- fail "worker.serviceAccounts: \"default\" is the namespace default ServiceAccount; give the workers their own name" -}}
{{- end -}}
{{- if eq .name $agentServiceAccount -}}
{{- fail (printf "worker.serviceAccounts: %q is the agent's own ServiceAccount; give the workers another name" .name) -}}
{{- end -}}
{{- if has .name $names -}}
{{- fail (printf "worker.serviceAccounts: %q is declared twice" .name) -}}
{{- end -}}
{{- $names = append $names .name -}}
{{- if not .packages -}}
{{- fail (printf "worker.serviceAccounts[%s]: packages is empty, no worker would run with it" .name) -}}
{{- end -}}
{{- range .packages -}}
{{- $package := . -}}
{{- if has $package $packages -}}
{{- fail (printf "worker.serviceAccounts: package %q is assigned to more than one ServiceAccount" $package) -}}
{{- end -}}
{{- $packages = append $packages $package -}}
{{- range $placements -}}
{{- $placed := .package | default (dig "match" "package" "" .) -}}
{{- if and (eq $placed $package) .namespace (ne .namespace $workerNamespace) -}}
{{- fail (printf "worker.serviceAccounts[%s]: package %q runs in namespace %q, but its ServiceAccount is created in %q" $sa.name $package .namespace $workerNamespace) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- include "agent.validateScope" (dict "field" (printf "worker.serviceAccounts[%s].scope" .name) "scope" (.scope | default "cluster")) -}}
{{- end -}}
{{- end -}}

{{- define "agent.workerServiceAccountPatches" -}}
{{- $patches := list -}}
{{- $labeled := include "agent.labeledIdentity" . | fromJson -}}
{{- if and $labeled $labeled.agent (include "agent.workersEnabled" .) -}}
{{- /* Workers may run with the agent's ServiceAccount: they need the names too */ -}}
{{- $container := dict "name" "worker" "env" (include "agent.labeledEnv" . | fromYamlArray) -}}
{{- $patches = append $patches (dict "target" dict "merge" (dict "spec" (dict "containers" (list $container)))) -}}
{{- end -}}
{{- range .Values.worker.serviceAccounts | default list -}}
{{- $spec := dict "serviceAccountName" .name -}}
{{- if eq (.scope | default "cluster") "labeled" -}}
{{- $_ := set $spec "containers" (list (dict "name" "worker" "env" (include "agent.labeledEnv" $ | fromYamlArray))) -}}
{{- else if and $labeled $labeled.agent -}}
{{- /* Undo the patch above: this worker runs with its own ServiceAccount */ -}}
{{- $_ := set $spec "containers" (list (dict "name" "worker" "env" (list (dict "name" "NP_RBAC_CLUSTER_ROLE" "value" "") (dict "name" "NP_RBAC_SUBJECT" "value" "") (dict "name" "NP_RBAC_PROBE" "value" "")))) -}}
{{- end -}}
{{- $merge := dict "spec" $spec -}}
{{- with .podLabels -}}
{{- $_ := set $merge "metadata" (dict "labels" .) -}}
{{- end -}}
{{- range .packages -}}
{{- $patches = append $patches (dict "target" (dict "package" .) "merge" $merge) -}}
{{- end -}}
{{- end -}}
{{- toJson $patches -}}
{{- end -}}

{{- define "agent.scopesRules" -}}
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "list", "watch", "delete"]
- apiGroups: [""]
  resources: ["pods/log"]
  verbs: ["get"]
- apiGroups: [""]
  resources: ["pods/exec"]
  verbs: ["get", "create"]
- apiGroups: [""]
  resources: ["services", "secrets", "serviceaccounts"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list", "watch", "delete"]
- apiGroups: [""]
  resources: ["endpoints", "events", "persistentvolumeclaims"]
  verbs: ["get", "list"]
- apiGroups: ["apps"]
  resources: ["deployments"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["apps"]
  resources: ["deployments/scale"]
  verbs: ["get", "update", "patch"]
- apiGroups: ["apps"]
  resources: ["replicasets"]
  verbs: ["get", "list"]
- apiGroups: ["autoscaling"]
  resources: ["horizontalpodautoscalers"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["policy"]
  resources: ["poddisruptionbudgets"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["batch"]
  resources: ["cronjobs", "jobs"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["batch"]
  resources: ["cronjobs/finalizers"]
  verbs: ["update"]
- apiGroups: ["coordination.k8s.io"]
  resources: ["leases"]
  verbs: ["get", "create", "update", "patch"]
- apiGroups: ["gateway.networking.k8s.io"]
  resources: ["httproutes"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["gateway.networking.k8s.io"]
  resources: ["gateways"]
  verbs: ["get"]
- apiGroups: ["externaldns.k8s.io"]
  resources: ["dnsendpoints"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["route.openshift.io"]
  resources: ["routes"]
  verbs: ["get", "list", "watch", "create", "patch", "delete"]
- apiGroups: ["route.openshift.io"]
  resources: ["routes/custom-host"]
  verbs: ["create"]
{{- end -}}

{{- define "agent.scopesClusterRules" -}}
- apiGroups: [""]
  resources: ["namespaces"]
  verbs: ["get", "create"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingressclasses"]
  verbs: ["list"]
{{- end -}}

{{/*
The one ServiceAccount with scope "labeled", as JSON: it creates its own
RoleBinding in each namespace labeled nullplatform=true. Empty when none has it.
*/}}
{{- define "agent.labeledIdentity" -}}
{{- $found := list -}}
{{- $agentScope := include "agent.rbacScope" . -}}
{{- $agentRuns := or (include "agent.executesScopes" .) .Values.serviceAccount.role.rules -}}
{{- if eq $agentScope "labeled" -}}
{{- if not .Values.serviceAccount.create -}}
{{- fail "serviceAccount.scope=labeled needs serviceAccount.create=true: the chart creates the roles together with the ServiceAccount" -}}
{{- end -}}
{{- if not $agentRuns -}}
{{- fail "serviceAccount.scope=labeled has nothing to grant: the agent does not run scopes itself (serviceAccount.role.executesScopes) and serviceAccount.role.rules is empty. Set scope=labeled on the worker.serviceAccounts entry that runs them" -}}
{{- end -}}
{{- $name := include "agent.serviceAccountName" . -}}
{{- $rules := ternary list (.Values.serviceAccount.role.rules | default list) (not (empty (include "agent.executesScopes" .))) -}}
{{- $found = append $found (dict "agent" true "name" $name "namespace" .Values.namespace "role" (printf "%s-role" $name) "probe" (include "agent.rbacProbe" $rules)) -}}
{{- end -}}
{{- if include "agent.workersEnabled" . -}}
{{- $workerNamespace := include "agent.workerNamespace" . -}}
{{- range .Values.worker.serviceAccounts | default list -}}
{{- if eq (.scope | default "cluster") "labeled" -}}
{{- $found = append $found (dict "agent" false "name" .name "namespace" $workerNamespace "role" (printf "%s-%s-%s" $.Release.Name $workerNamespace .name) "probe" (include "agent.rbacProbe" (.rules | default list))) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- if gt (len $found) 1 -}}
{{- $names := list -}}
{{- range $found -}}{{- $names = append $names .name -}}{{- end -}}
{{- fail (printf "scope=labeled is set on %s: only one ServiceAccount may create RoleBindings. Run the packages that create namespaces with a single ServiceAccount" (join ", " $names)) -}}
{{- end -}}
{{- if $found -}}
{{- $identity := first $found -}}
{{- if not .Values.admissionPolicy.create -}}
{{- fail (printf "scope=labeled on %s needs admissionPolicy.create=true: RBAC cannot limit where a ServiceAccount creates RoleBindings, the admission policy does" $identity.name) -}}
{{- end -}}
{{- if and (not $identity.agent) (include "agent.executesScopes" .) (eq $agentScope "cluster") -}}
{{- fail (printf "scope=labeled on %s has no effect while the agent's ServiceAccount keeps the same rules in the whole cluster: set serviceAccount.role.executesScopes=false, or serviceAccount.scope=namespace" $identity.name) -}}
{{- end -}}
{{- if and $identity.agent (include "agent.workersEnabled" .) -}}
{{- range .Values.worker.serviceAccounts | default list -}}
{{- if and (empty .rules) (ne (.scope | default "cluster") "labeled") -}}
{{- fail (printf "serviceAccount.scope=labeled has no effect while worker.serviceAccounts entry %s keeps the scopes rules (empty rules) with scope=%s: drop the entry so its packages run with the agent's ServiceAccount, or set scope=labeled on it instead of on serviceAccount" .name (.scope | default "cluster")) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- toJson $identity -}}
{{- else -}}
{}
{{- end -}}
{{- end -}}

{{/*
What the scope scripts need to create that RoleBinding.
*/}}
{{- define "agent.labeledEnv" -}}
{{- $labeled := include "agent.labeledIdentity" . | fromJson -}}
{{- if $labeled }}
- name: NP_RBAC_CLUSTER_ROLE
  value: {{ $labeled.role | quote }}
- name: NP_RBAC_SUBJECT
  value: {{ printf "%s:%s" $labeled.namespace $labeled.name | quote }}
{{- if $labeled.probe }}
- name: NP_RBAC_PROBE
  value: {{ $labeled.probe | quote }}
{{- end }}
{{- end }}
{{- end -}}

{{/*
Read-only rules of a labeled ServiceAccount in namespaces it does not manage:
gateways and their load balancers.
*/}}
{{- define "agent.gatewayReadRules" -}}
- apiGroups: ["gateway.networking.k8s.io"]
  resources: ["gateways"]
  verbs: ["get"]
- apiGroups: [""]
  resources: ["services"]
  verbs: ["get"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses"]
  verbs: ["get"]
{{- end -}}

{{- define "agent.clusterRoleBinding" -}}
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: {{ .name }}
  labels:
    {{- include "agent.labels" .root | nindent 4 }}
subjects:
  - kind: ServiceAccount
    name: {{ .serviceAccount }}
    namespace: {{ .namespace }}
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: {{ .clusterRole }}
{{- end -}}

{{- define "agent.rbacObjects" -}}
{{- $root := .root -}}
{{- if and .namespaceRoles (ne .scope "labeled") -}}
{{- fail (printf "namespaceRoles is set on %s with scope=%s: it only applies with scope=labeled" .serviceAccount .scope) -}}
{{- end -}}
{{- if and .additionalNamespaces (eq .scope "labeled") -}}
{{- fail (printf "additionalNamespaces is set on %s with scope=labeled: it only applies with scope=namespace. Label those namespaces nullplatform=true, or use namespaceRoles for read-only access" .serviceAccount) -}}
{{- end -}}
{{- $scopesPreset := and (empty .rules) .defaultToScopes -}}
{{- $rules := .rules -}}
{{- if $scopesPreset -}}
{{- $rules = include "agent.scopesRules" $root | fromYamlArray -}}
{{- end -}}
{{- if $rules -}}
{{- if eq .scope "cluster" -}}
{{- if $scopesPreset -}}
{{- $rules = concat $rules (include "agent.scopesClusterRules" $root | fromYamlArray) -}}
{{- end }}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: {{ .clusterRoleName }}
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
rules:
  {{- toYaml $rules | nindent 2 }}
---
{{ include "agent.clusterRoleBinding" (dict "root" $root "name" .clusterBindingName "clusterRole" .clusterRoleName "serviceAccount" .serviceAccount "namespace" .namespace) }}
{{- else if eq .scope "labeled" }}
---
# Not bound here: the ServiceAccount binds it to itself, with a RoleBinding, in
# each namespace labeled nullplatform=true.
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: {{ .clusterRoleName }}
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
rules:
  {{- toYaml $rules | nindent 2 }}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: {{ .clusterRoleName }}-namespaces
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
rules:
  {{- include "agent.scopesClusterRules" $root | nindent 2 }}
  # The admission policy limits where, and to what, these two apply.
  - apiGroups: ["rbac.authorization.k8s.io"]
    resources: ["rolebindings"]
    verbs: ["create"]
  - apiGroups: ["rbac.authorization.k8s.io"]
    resources: ["clusterroles"]
    resourceNames: [{{ .clusterRoleName | quote }}]
    verbs: ["bind"]
  # The scope scripts look a scope up in each labeled namespace.
  - apiGroups: [""]
    resources: ["namespaces"]
    verbs: ["list"]
---
{{ include "agent.clusterRoleBinding" (dict "root" $root "name" (printf "%s-namespaces" .clusterBindingName) "clusterRole" (printf "%s-namespaces" .clusterRoleName) "serviceAccount" .serviceAccount "namespace" .namespace) }}
{{- range $i, $grant := .namespaceRoles | default list }}
{{- if not $grant.namespaces }}
{{- fail (printf "%s: namespaceRoles[%d].namespaces cannot be empty" $.serviceAccount $i) }}
{{- end }}
{{- $grantRules := $grant.rules | default (include "agent.gatewayReadRules" $root | fromYamlArray) }}
{{- range $grant.namespaces }}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: {{ printf "%s-%d" $.clusterRoleName $i }}
  namespace: {{ . }}
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
rules:
  {{- toYaml $grantRules | nindent 2 }}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: {{ printf "%s-%d" $.clusterRoleName $i }}
  namespace: {{ . }}
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
subjects:
  - kind: ServiceAccount
    name: {{ $.serviceAccount }}
    namespace: {{ $.namespace }}
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: {{ printf "%s-%d" $.clusterRoleName $i }}
{{- end }}
{{- end }}
{{- else -}}
{{- $namespaces := uniq (prepend (.additionalNamespaces | default list) .namespace) -}}
{{- range $namespaces }}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: {{ $.roleName }}
  namespace: {{ . }}
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
rules:
  {{- toYaml $rules | nindent 2 }}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: {{ $.bindingName }}
  namespace: {{ . }}
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
subjects:
  - kind: ServiceAccount
    name: {{ $.serviceAccount }}
    namespace: {{ $.namespace }}
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: {{ $.roleName }}
{{- end }}
{{- if $scopesPreset }}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: {{ .clusterRoleName }}-namespaces
  labels:
    {{- include "agent.labels" $root | nindent 4 }}
rules:
  - apiGroups: [""]
    resources: ["namespaces"]
    resourceNames:
      {{- toYaml $namespaces | nindent 6 }}
    verbs: ["get"]
---
{{ include "agent.clusterRoleBinding" (dict "root" $root "name" (printf "%s-namespaces" .clusterBindingName) "clusterRole" (printf "%s-namespaces" .clusterRoleName) "serviceAccount" .serviceAccount "namespace" .namespace) }}
{{- end }}
{{- end }}
{{- end }}
{{- end -}}

{{/*
Namespaces where the scopes keep the deploy lock: NP_DEPLOY_LOCK_NAMESPACE, else
K8S_NAMESPACE, from the agent's configuration and from the worker patches; the
scopes' default when none is set.
*/}}
{{/*
CEL: whether the expression .var is one of .names or starts with one of .prefixes.
*/}}
{{- define "agent.reservedCheck" -}}
{{- $var := .var -}}
{{- $terms := list (printf "%s in %s" $var (toJson .names)) -}}
{{- range .prefixes -}}{{- $terms = append $terms (printf "%s.startsWith(%s)" $var (toJson .)) -}}{{- end -}}
({{ join " || " $terms }})
{{- end -}}

{{/*
Namespaces the namespaceRoles of the agent and its workers grant reads in.
*/}}
{{- define "agent.namespaceRoleNamespaces" -}}
{{- $found := list -}}
{{- $grants := .Values.serviceAccount.namespaceRoles | default list -}}
{{- range .Values.worker.serviceAccounts | default list -}}{{- $grants = concat $grants (.namespaceRoles | default list) -}}{{- end -}}
{{- range $grants -}}{{- $found = concat $found (.namespaces | default list) -}}{{- end -}}
{{- $found | uniq | toJson -}}
{{- end -}}

{{- define "agent.lockNamespaces" -}}
{{- $found := list -}}
{{- $sources := list (.Values.configuration.values | default dict) -}}
{{- range .Values.worker.patches | default list -}}
{{- range ((.merge | default dict).spec | default dict).containers | default list -}}
{{- $env := dict -}}
{{- range .env | default list -}}{{- if .value -}}{{- $_ := set $env .name .value -}}{{- end -}}{{- end -}}
{{- $sources = append $sources $env -}}
{{- end -}}
{{- end -}}
{{- range $sources -}}
{{- $ns := index . "NP_DEPLOY_LOCK_NAMESPACE" | default (index . "K8S_NAMESPACE") -}}
{{- if $ns -}}{{- $found = append $found (toString $ns) -}}{{- end -}}
{{- end -}}
{{- if not $found -}}{{- $found = list "nullplatform" -}}{{- end -}}
{{- $found | uniq | toJson -}}
{{- end -}}

{{/*
"<verb> <resource>[.<group>]" the scopes check to tell whether the RoleBinding
works in a namespace, from custom rules: the first one the ServiceAccount does
not also have cluster-wide. Empty for the nullplatform/scopes rules, whose
check is the scripts' default.
*/}}
{{- define "agent.rbacProbe" -}}
{{- $probe := "" -}}
{{- range . -}}
{{- $resource := first (.resources | default list) | default "" -}}
{{- $verb := first (.verbs | default list) | default "" -}}
{{- if and (not $probe) $resource $verb (not (has $resource (list "namespaces" "ingressclasses" "rolebindings"))) (not (contains "/" $resource)) -}}
{{- $group := first (.apiGroups | default list) | default "" -}}
{{- $probe = printf "%s %s%s" $verb $resource (ternary (printf ".%s" $group) "" (ne $group "")) -}}
{{- end -}}
{{- end -}}
{{- $probe -}}
{{- end -}}
