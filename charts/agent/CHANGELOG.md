# Changelog

## [5.1.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-5.0.0...nullplatform-agent-5.1.0) (2026-12-16)


### Features

* **agent:** add an opt-in admission policy for the agent and its workers ([45ba45c](https://github.com/nullplatform/helm-charts/commit/45ba45c335714b1594d43fe628f89bd293255baa))
* **agent:** deny inbound traffic to the agent and its workers by default ([abd6d21](https://github.com/nullplatform/helm-charts/commit/abd6d21398f8ff517a0065b548612d0c8873e7f5))


### Bug Fixes

* **agent:** apply admissionPolicy.allowedWrites to resources, not subresources ([9d6ce95](https://github.com/nullplatform/helm-charts/commit/9d6ce950d94d740a5d397092f15b1402b19b6400))

## [5.0.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-4.0.0...nullplatform-agent-5.0.0) (2026-12-02)


### ⚠ BREAKING CHANGES

* **agent:** scope agent RBAC and give each worker its own ServiceAccount

### Features

* **agent:** scope agent RBAC and give each worker its own ServiceAccount ([d7ff995](https://github.com/nullplatform/helm-charts/commit/d7ff995d6013a228ee899a730b65d7a8d0c64938))

## [4.0.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.6.1...nullplatform-agent-4.0.0) (2026-11-18)


### ⚠ BREAKING CHANGES

* **agent:** image.tag is required. Set it to an agent version, or to latest to keep the previous behavior. Installations that relied on the default fail to render until they set it.

### Features

* **agent:** require image.tag instead of defaulting to latest ([538fd45](https://github.com/nullplatform/helm-charts/commit/538fd456a1cd739bc3b206486a90a056d1c1e1c2))

## [3.6.1](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.6.0...nullplatform-agent-3.6.1) (2026-11-12)


### Bug Fixes

* **agent:** point HPA to the agent workload ([03dbe47](https://github.com/nullplatform/helm-charts/commit/03dbe47feed404956f4cfcc21986d86c60923f60))

## [3.6.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.5.0...nullplatform-agent-3.6.0) (2026-11-09)


### Features

* **agent:** configurable topology spread constraints ([31b09c8](https://github.com/nullplatform/helm-charts/commit/31b09c898e79cadaf8a0988d51c7d50b86da666a))

## [3.5.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.4.0...nullplatform-agent-3.5.0) (2026-10-26)


### Features

* **agent:** raise the workers' CPU limit to 1 ([12952d5](https://github.com/nullplatform/helm-charts/commit/12952d5f9167cc1ad3eb5b5c05c68ae0522041f7))

## [3.4.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.3.0...nullplatform-agent-3.4.0) (2026-10-26)


### Features

* **agent:** default resources for the agent and its workers ([6615d47](https://github.com/nullplatform/helm-charts/commit/6615d4722499df2eb14e9db5fbd9d677f82af7eb))

## [3.3.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.2.0...nullplatform-agent-3.3.0) (2026-10-20)


### Features

* **agent:** size the shutdown drain to fit long actions ([bb412e0](https://github.com/nullplatform/helm-charts/commit/bb412e02b5f56bd1887aa9f291c1f64808c85dbc))

## [3.2.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.1.0...nullplatform-agent-3.2.0) (2026-10-16)


### Features

* **agent:** keep autoscalers from evicting the agent mid-action ([9beccde](https://github.com/nullplatform/helm-charts/commit/9beccded70d399a1f87fed3b499f73e13e01a2f8))

## [3.1.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-3.0.0...nullplatform-agent-3.1.0) (2026-09-16)


### Features

* **agent:** worker.security plaintext replaces insecure (alias kept) ([c5402da](https://github.com/nullplatform/helm-charts/commit/c5402dabe3f13adf8d5a297b5c800a0e679f450d))

## [3.0.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-2.37.0...nullplatform-agent-3.0.0) (2026-09-01)


### ⚠ BREAKING CHANGES

* **agent:** githubTokenInit is removed. It signed the JWT with openssl/jq in an init container, minted one token and cloned once, so the token was never renewed and only a single installationId was supported; the agent now mints per-org installation tokens natively and renews them before they expire. Helm silently ignores unknown values, so a render that still sets githubTokenInit now aborts with a message pointing at `github.apps` -- otherwise the init container would just disappear from a live release with no error attached.

### Features

* **agent:** per-org GitHub App credentials for command repos ([d6cfcb4](https://github.com/nullplatform/helm-charts/commit/d6cfcb4e9f3299e468627bd9869efb0328834808))
* **agent:** rename githubApps to github, drop githubTokenInit ([df03f38](https://github.com/nullplatform/helm-charts/commit/df03f383acbd11ade761fbd51a6f24ac4a7c7d16))
* **agent:** require GitHub App PEMs to come from a cluster Secret or SSM ([8e88f81](https://github.com/nullplatform/helm-charts/commit/8e88f81c5780fd0fba6b359bf7f3703a828f0be6))

## [2.37.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-2.36.0...nullplatform-agent-2.37.0) (2026-08-07)


### Features

* **agent:** worker patches, per-install isolation, idle reaper, insecure default ([abba9e4](https://github.com/nullplatform/helm-charts/commit/abba9e45cb6e05664f4635b93a8c8cda1e4a4ce7))

## [2.36.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-2.35.0...nullplatform-agent-2.36.0) (2026-07-30)


### Features

* **agent chart:** allowedRegistries guardrail + rules/defaults/pins ([fb01923](https://github.com/nullplatform/helm-charts/commit/fb01923dc29ff93aa20762345808ec2584d5d0b2))
* **agent chart:** worker mTLS + NetworkPolicy, secure by default ([5f39261](https://github.com/nullplatform/helm-charts/commit/5f3926132bcd3d5f5f91a862d45ab9f0c2bbdd2b))
* **agent chart:** worker orchestration config + scoped worker RBAC ([7a63c80](https://github.com/nullplatform/helm-charts/commit/7a63c804e5e60c60e54614cf2b0502ca00468247))
* **agent:** multi-worker registry, secretKeyRef api key, scoped RBAC ([59bf737](https://github.com/nullplatform/helm-charts/commit/59bf73761f86b80f22d4dea8f5a625383a1ef44b))
* **agent:** plumb worker.* values into the agent as NP_WORKER_* env ([7c79e01](https://github.com/nullplatform/helm-charts/commit/7c79e01f531763b257efd1f64d1da2a025932f9d))


### Bug Fixes

* **agent chart:** always set NP_WORKER_NAMESPACE (default = agent namespace) ([aed0465](https://github.com/nullplatform/helm-charts/commit/aed046556582e312774e8ea1fc3c203c037d84d8))


### Reverts

* **agent chart:** keep the agent's default RBAC unchanged (retrocompat) ([b92b741](https://github.com/nullplatform/helm-charts/commit/b92b7410ecd7a9bcdc69eaaa601ad3d8765bf9ab))

## [2.35.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-2.34.0...nullplatform-agent-2.35.0) (2026-02-26)


### Features

* **agent:** add github app authentication support ([5d0cd4f](https://github.com/nullplatform/helm-charts/commit/5d0cd4fc2954c69488e2274989de78c0bb2637ce))

## [2.34.0](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-2.33.1...nullplatform-agent-2.34.0) (2026-01-30)


### Features

* **ci:** use centralized changelog-release workflow ([a90e4a1](https://github.com/nullplatform/helm-charts/commit/a90e4a17725f6833f953cc2dcfcb34fa29f212b0))



## [2.33.1](https://github.com/nullplatform/helm-charts/compare/nullplatform-agent-2.33.0...nullplatform-agent-2.33.1) (2026-01-28)


## [2.33.0](https://github.com/nullplatform/helm-charts/releases/tag/nullplatform-agent-2.33.0) (2026-01-28)


### Features

* **helm-charts:** add new features to helm charts ([fb9af0a](https://github.com/nullplatform/helm-charts/commit/fb9af0aded702f87cb7b355aafb577b1b0d543da))
* **agent:** support agent by namespace ([a567739](https://github.com/nullplatform/helm-charts/commit/a567739fdad69f1e97e175ef3afdc4c04397ebaa))
* **agent:** Comment out image pull secret credential fields ([533228c](https://github.com/nullplatform/helm-charts/commit/533228c5ac1c09fe203e2627b9e102500616154c))
* **agent:** Add image pull secret configuration ([4a5efe6](https://github.com/nullplatform/helm-charts/commit/4a5efe6e34c42b026057535ab65886c3f7bdc14f))
* **agent:** fix configMap ([74cfd95](https://github.com/nullplatform/helm-charts/commit/74cfd9531805a84ab1a2af587853c2f5ffe8e1e5))
* **agent:** resolve conflic ([b43e33c](https://github.com/nullplatform/helm-charts/commit/b43e33ca78f27cadd15a320029512b1418a202fb))
* **agent:** add configmap to initScript ([49e7942](https://github.com/nullplatform/helm-charts/commit/49e79423f6d5d99b6b9f491e873bb86f15a64b53))
* **agent:** add init scripts ([cf4179e](https://github.com/nullplatform/helm-charts/commit/cf4179ed21f8e77039d55b7489eb9c4d918cc6b4))
* **agent:** resolve conflic ([a00fe85](https://github.com/nullplatform/helm-charts/commit/a00fe85f65a7c93327b4155ccd15d0d42bc66871))
* **docs:** Improve docs and support install in k3s ([6fb9e58](https://github.com/nullplatform/helm-charts/commit/6fb9e5833a049313be6e138f1dbd71482d42220f))
* **agent:** [main] add init scripts ([d649fe9](https://github.com/nullplatform/helm-charts/commit/d649fe932952054289e84f01a62aad699c1426b1))
* **agent:** [main] independent deployment ([0695f5c](https://github.com/nullplatform/helm-charts/commit/0695f5c6e5ba0ad8d06b6478ee91dbf77b49da95))
* **docs:** Improve docs and support install in k3s ([e1425f3](https://github.com/nullplatform/helm-charts/commit/e1425f3859522dd9e527a0ea8314da1eb47bc038))
* **agent:** add configmap to initScript ([6aa6c60](https://github.com/nullplatform/helm-charts/commit/6aa6c60d11ab9728f24df15264dc778608290053))
* **agent:** add init scripts ([9a9c679](https://github.com/nullplatform/helm-charts/commit/9a9c6790a22ae7c4bcd3729f236c31e9359ca92c))
* **agent:** [main] independent deployment ([36e50ef](https://github.com/nullplatform/helm-charts/commit/36e50ef57903ec55f9f13e36e25416dbf690a79d))
* **agent:** add init scripts ([21eb9cb](https://github.com/nullplatform/helm-charts/commit/21eb9cbe0b505666ec6e316744705e3e92291b79))
* **agent:** [main] independent deployment ([8d28618](https://github.com/nullplatform/helm-charts/commit/8d2861834a33006d12208597d155faed45448988))
* **agent:** [main] multiple agent installations ([11e8c62](https://github.com/nullplatform/helm-charts/commit/11e8c6249e79da5f7661f00e4170426a86842fbf))
* **nullplatform-agent:** BAC-1805 add nullplatform-agent ([259efe4](https://github.com/nullplatform/helm-charts/commit/259efe403c3d76156b6ca50a5e167e8102405a78))
* **agent:** BAC-1773 delete resources req/lim ([0b04906](https://github.com/nullplatform/helm-charts/commit/0b04906567cae50f3b06d0e21e9088699b5fc138))
* **agent:** BAC-1707 update resources req/lim ([6daf2df](https://github.com/nullplatform/helm-charts/commit/6daf2df03c194dbbda3fd57bf04bfc97a3375236))
* **agent:** BAC-1651 add lifecycle ([7240503](https://github.com/nullplatform/helm-charts/commit/7240503a8720f4749f3900730fae033a72c2679a))
* **agent:** BAC-1633 increase request/limit ([eb37de7](https://github.com/nullplatform/helm-charts/commit/eb37de712dc4a3fc801f4852b5e017b0fb80f653))
* **agent:** BAC-1633 refactor command-git ([cc179e4](https://github.com/nullplatform/helm-charts/commit/cc179e4746a3ab77c57cd8b60f6dca60e28d3293))
* **agent:** BAC-1448 final commit ([78eeae1](https://github.com/nullplatform/helm-charts/commit/78eeae1a4c9ce44645b79e382dd1feabacd845ee))
* **agent:** BAC-1448 add initScript feature ([c2306a1](https://github.com/nullplatform/helm-charts/commit/c2306a138f460125a8aad79e6dc23de5eb200df0))
* **agent:** GIT-0000 add configurable initContainers ([6cd41e2](https://github.com/nullplatform/helm-charts/commit/6cd41e26986b5cc0acb628c1c0fa3b16c9a57909))
* **agent:** BAC-1406 added agent chart ([e895501](https://github.com/nullplatform/helm-charts/commit/e895501535265579551da16c8d605eb7498782dd))


### Bug Fixes

* **helm-charts:** fix comments ([f61f8ed](https://github.com/nullplatform/helm-charts/commit/f61f8ed5e884ce8304384f78c9e79ccf7df0ccd4))
* **agent:** BAC-1458 imagePullPolicy set to always in the agent ([66b2ee5](https://github.com/nullplatform/helm-charts/commit/66b2ee5daf351f2c30ce01969578ff93c0205361))
* **agent:** BAC-1406 rename agents chart ([c6187c6](https://github.com/nullplatform/helm-charts/commit/c6187c64ef7e2fdf779733427736b7b42ae96dff))
