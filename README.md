# k8s-gitops-platform

Kubernetes cluster setup managed by Argo CD using the app-of-apps pattern.

This repo is the source of truth for the platform services of an on-premises
cluster. A root Application deploys everything in `argocd/apps/`; each app
is a pinned Helm chart with its values, plain manifests, or both. Argo CD applies
every push to `main`, and most apps also revert manual changes in the cluster
(self-heal). Secrets stay in Vault, never in git.

| Area | Components |
|---|---|
| Networking | Cilium (CNI, kube-proxy replacement, BGP), Gateway API |
| Certificates and secrets | cert-manager, External Secrets Operator with HashiCorp Vault |
| Login | Keycloak (OIDC) on a CloudNativePG Postgres cluster |
| Storage | Nutanix CSI |
| Monitoring and logs | Prometheus, Alertmanager, Grafana, Fluent Bit, OpenSearch |
| Security | Falco |
| Autoscaling | KEDA |
| Infrastructure as code | Crossplane with the Proxmox provider; Proxmox and AWS resources as disabled examples |
| Tools | Headlamp (cluster UI), Jenkins (CI/CD), Nautobot (network source of truth) |

## Layout

```
argocd/
  root-app.yaml                # root Application, deploys everything in argocd/apps
  apps/                        # one file per application (some hold several Applications)
    argocd.yaml                # Argo CD HTTPRoute
    certmanager-helm.yaml      # cert-manager chart + ClusterIssuer
    cilium.yaml                # cilium-helm (CNI, Gateway API CRDs) + cilium-bgp
    claude-readonly.yaml       # read-only ServiceAccount for the Claude Code agent
    cnpg-helm.yaml             # CloudNativePG operator (Postgres for keycloak)
    crossplane.yaml            # crossplane-helm + crossplane-proxmox
    external-secrets-helm.yaml # External Secrets Operator
    falco-helm.yaml
    fluentbit-helm.yaml        # logs to OpenSearch
    headlamp.yaml
    jenkins.yaml               # jenkins (manifests) + jenkins-new-helm (chart + JCasC)
    keda-helm.yaml             # KEDA (event-driven pod autoscaling)
    keycloak.yaml              # Keycloak (operator CR) + CloudNativePG Postgres cluster
    monitoring.yaml            # Grafana route, ExternalSecrets, etcd scraping
    prometheus-helm.yaml       # kube-prometheus-stack
    nautobot.yaml              # nautobot (manifests) + nautobot-helm
    nutanix-csi-helm.yaml      # nutanix-csi-helm + nutanix-csi (manifests)
    opensearch.yaml            # opensearch (manifests) + opensearch-operator-helm
    *.example                  # disabled examples: proxmox-wc, infra-aws-vpc, infra-aws-ec2
                               # (Argo CD only reads .yaml/.yml/.json)
kubernetes/
  <app>/
    values.yaml                # Helm values, referenced as $values/kubernetes/<app>/values.yaml
    manifests/                 # plain manifests, synced as a directory
    image/Dockerfile           # images of the app for our own registry
  jenkins/config/              # JCasC (kustomize ConfigMap), Dockerfile, plugins.txt
infra/
  proxmox-wc/                  # Crossplane Proxmox resources (app disabled)
  aws/vpc/, aws/ec2/           # Crossplane AWS resources (apps disabled)
helm-values/
  argocd-values.yaml           # values for installing Argo CD itself
scripts/
  build-images.sh              # builds and pushes the images in kubernetes/*/
```

Where an app folder has both `values.yaml` and plain manifests, the manifests
live in `manifests/` so the directory sync does not try to apply the values
file. Folders with only manifests (for example `kubernetes/keycloak/`) are
synced as they are.

## Helm charts

Versions are pinned in `targetRevision` of each Application in `argocd/apps/`.
Update this table when you bump a chart.

| Application | Chart | Version | Namespace | Repository |
|---|---|---|---|---|
| cert-manager-helm | cert-manager | v1.21.3 | cert-manager | https://charts.jetstack.io |
| cilium-helm | cilium | 1.20.5 | kube-system | https://helm.cilium.io |
| cnpg-helm | cloudnative-pg | 0.30.0 | cnpg-system | https://cloudnative-pg.github.io/charts |
| crossplane-helm | crossplane | 2.5.0 | crossplane-system | https://charts.crossplane.io/stable |
| external-secrets-helm | external-secrets | 2.15.0 | external-secrets | https://charts.external-secrets.io |
| falco-helm | falco | 9.2.2 | falco | https://falcosecurity.github.io/charts |
| fluent-bit-helm | fluent-bit | 0.59.1 | opensearch | https://fluent.github.io/helm-charts |
| headlamp | headlamp | 0.46.0 | headlamp | https://kubernetes-sigs.github.io/headlamp |
| jenkins-new-helm | jenkins | 5.15.26 | jenkins | https://charts.jenkins.io |
| keda-helm | keda | 2.21.2 | keda | https://kedacore.github.io/charts |
| nautobot-helm | nautobot | 3.2.2 | jenkins | https://nautobot.github.io/helm-charts |
| nutanix-csi-helm | nutanix-csi-storage | 3.10.0 | ntnx-system | https://nutanix.github.io/helm-releases |
| opensearch-operator-helm | opensearch-operator | 3.0.14 | opensearch | https://opensearch-project.github.io/opensearch-k8s-operator |
| prometheus-stack-helm | kube-prometheus-stack | 96.3.0 | monitoring | https://prometheus-community.github.io/helm-charts |

Charts and CRDs taken from git instead of a Helm repository:

| Application | Source | Version |
|---|---|---|
| cilium-helm | Gateway API CRDs (`kubernetes-sigs/gateway-api`, `config/crd/standard`) | v1.6.3 |

To see the latest version of a chart (no `helm repo add` needed):

```
helm show chart <chart> --repo <repository> | grep '^version:'
```

## Bootstrap

1. Install Argo CD:
   ```
   helm repo add argo https://argoproj.github.io/argo-helm
   helm install argocd argo/argo-cd -n argocd --create-namespace -f helm-values/argocd-values.yaml
   ```
2. Give Argo CD SSH access to the repo:
   - `git@github.com:gvv2018/k8s-gitops-platform.git` (this repo: root app, app manifests and values)
3. Apply the root app once:
   ```
   kubectl apply -f argocd/root-app.yaml
   ```

After that, everything is deployed from git. All `Application` objects live in
the `argocd` namespace.

## Adding an app

1. Put Helm values in `kubernetes/<app>/values.yaml` and plain manifests in
   `kubernetes/<app>/manifests/`.
2. Add `argocd/apps/<app>.yaml`. For a Helm chart, add the values repo as a
   `ref: values` source and point `valueFiles` at it:
   ```yaml
   sources:
     - repoURL: git@github.com:gvv2018/k8s-gitops-platform.git
       targetRevision: main
       ref: values
     - repoURL: https://charts.example.org
       chart: <chart>
       targetRevision: <version>
       helm:
         releaseName: <app>
         valueFiles:
           - $values/kubernetes/<app>/values.yaml
   ```
3. Push.

## Container images

Every app folder has a Dockerfile for the images it uses:

- Mirrors (`kubernetes/<app>/image/Dockerfile`): one `FROM ... AS <stage>` per
  upstream image, unchanged. The upstream path and tag are kept, for example
  `quay.io/jetstack/cert-manager-webhook` becomes
  `registry.example.com/platform/jetstack/cert-manager-webhook`.
- Custom builds: `nautobot/image`, `claude-readonly/image` and `jenkins/config`
  (put the CA certificates in `jenkins/config/certs/` first).

```
docker login registry.example.com
bash scripts/build-images.sh --list               # show all source files and targets
bash scripts/build-images.sh --push keda falco    # selected apps
bash scripts/build-images.sh --push               # everything
```

- Tags already in the registry are skipped; `--force` overwrites them.
- When you bump a chart, update the tags in the app's Dockerfile as well.
- Images are built for `linux/amd64`. Set `PLATFORM` or `REGISTRY` to change the
  platform or the target registry.
- The charts still pull from the upstream registries. Point an app's
  `values.yaml` at the mirror only after its images are pushed.
- The Crossplane Proxmox provider is a package, not a normal image. Copy it as is:
  `skopeo copy --all docker://xpkg.upbound.io/valkiriaaquaticamendi/provider-proxmox-bpg:v1.18.0 docker://registry.example.com/platform/valkiriaaquaticamendi/provider-proxmox-bpg:v1.18.0`

## Autoscaling with KEDA

`keda-helm` (`argocd/apps/keda-helm.yaml`) installs KEDA and its CRDs in the
`keda` namespace. It scales nothing by itself: add a `ScaledObject` next to the
app it scales. KEDA then creates and owns the HPA, so do not add a separate one.

Apps scaled today, both on CPU use read from Prometheus:

| App | Deployment | Pods | Target per pod | ScaledObject |
|---|---|---|---|---|
| Headlamp | `headlamp/headlamp` | 1-2 | 0.2 cores | `kubernetes/headlamp/manifests/headlamp-scaledobject.yaml` |
| Nautobot (web) | `jenkins/nautobot-default` | 2-5 | 0.6 cores | `kubernetes/nautobot/manifests/nautobot-scaledobject.yaml` |

- Headlamp keeps the OIDC login state in pod memory, so a login can fail while
  two pods run. Try again, or set `maxReplicaCount: 1`.
- Nautobot Celery is not scaled: scaling workers down can kill running jobs, and
  Beat must stay at one pod.

Example, scaling on a Prometheus query:

```yaml
apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata:
  name: <app>
  namespace: <app>
spec:
  scaleTargetRef:
    name: <deployment>        # kind defaults to Deployment
  minReplicaCount: 2
  maxReplicaCount: 10
  triggers:
    - type: prometheus
      metadata:
        serverAddress: http://prometheus-kube-prometheus-prometheus.monitoring.svc:9090
        query: sum(rate(http_requests_total{namespace="<app>"}[2m]))
        threshold: "100"      # target value per replica
```

- Leave `replicas` out of the Deployment in git. Otherwise Argo CD self-heal
  and the HPA keep overwriting each other. If a chart always sets it, add
  `ignoreDifferences` for `/spec/replicas` and the `RespectIgnoreDifferences=true`
  sync option to the Application.
- `cpu` and `memory` triggers need metrics-server, which is not deployed from
  this repo, and resource requests on the target pods.
- Do not autoscale workloads managed by their own operator (CloudNativePG,
  OpenSearch, Keycloak) by targeting their StatefulSets.

```
kubectl get scaledobjects,hpa -A
kubectl get apiservice v1beta1.external.metrics.k8s.io   # AVAILABLE: True
```

## Keycloak and Postgres

Keycloak runs from the `Keycloak` CR in `kubernetes/keycloak/keycloak.yaml`
(Keycloak operator) and stores its data in a CloudNativePG cluster
(`kubernetes/keycloak/postgres.yaml`):

| What | Value |
|---|---|
| Operator | `cnpg-helm` (`argocd/apps/cnpg-helm.yaml`), namespace `cnpg-system`, sync wave `-10` |
| Cluster | `keycloak/keycloak-postgres`, 3 instances, 40Gi each |
| Service used by Keycloak | `keycloak-postgres-rw:5432`, database `keycloak` |
| Credentials | `keycloak/keycloak-db-user` from Vault `kubernetes/keycloak/pg` |
| Backups | `ScheduledBackup keycloak-postgres-daily`, volume snapshot every day at 02:00 (`nutanix-snapshot-class`) |

`cnpg-helm` installs the `postgresql.cnpg.io` CRDs. If `keycloak` syncs before
them, its first sync fails with `no matches for kind "Cluster"`; it recovers on
the next retry, or sync `cnpg-helm` first.

```
kubectl get clusters.postgresql.cnpg.io -n keycloak   # STATUS: Cluster in healthy state
kubectl get backups,scheduledbackups -n keycloak
kubectl get keycloak -n keycloak
```

## Nautobot

Nautobot runs in the `jenkins` namespace from the `nautobot-helm` chart, with an
external MariaDB and the Redis bundled with the chart.

| What | Value |
|---|---|
| Image | `registry.example.com/platform/nautobot/nautobot-vault`, built from `kubernetes/nautobot/image/Dockerfile` |
| Image contents | Nautobot 2.4.x, `nautobot-bgp-models`, `hvac` (Vault client), AD/LDAP and OIDC login libraries |
| Login | AD/LDAP, configured in `kubernetes/nautobot/values.yaml`. OIDC is installed but not configured |

- The chart is made for Nautobot 3.x. It works with a 2.4 image as long as the
  tag is set and `celery.celery_health_probes_as_files` is `false`. Remove that
  line when the image moves to 3.x.
- To upgrade: back up MariaDB, build and push the new image, then change the tag
  in `values.yaml`. New pods run the database migrations when they start.

## Claude read-only access

Claude can inspect the live cluster in two ways. Both use the ServiceAccount
`claude-readonly/claude-readonly` (app `claude-readonly`), which can only
get/list/watch and cannot read Secrets. Neither runs unless you start it.

```
kubernetes/claude-readonly/
  manifests/                          # synced by Argo CD
    rbac.yaml                         # ServiceAccount, token Secret, ClusterRole, binding
    cronjob.yaml                      # suspended CronJob = template for on-demand runs
    instructions-configmap.yaml       # CLAUDE.md for the in-cluster run
    credentials-externalsecret.yaml.example   # disabled until you add credentials
  image/Dockerfile                    # Claude Code CLI + kubectl
.claude/agents/k8s-readonly.md        # local subagent
```

RBAC cannot say "everything except Secrets", so the ClusterRole in `rbac.yaml`
lists API groups by name. When a new operator adds a group, add it there, or
Claude gets `Forbidden` for it.

### In the cluster (pod)

The pod uses its ServiceAccount token directly, no kubeconfig. The repo holds
no credentials: the pod starts without a Claude key and the run fails with an
auth error until you add one.

**1. Build the image** (once, and when you want a newer Claude Code or kubectl):

```
docker build -t registry.example.com/platform/claude-readonly:1.0.0 \
  --build-arg CLAUDE_CODE_VERSION=<version> --build-arg KUBECTL_VERSION=<v1.x.y> \
  kubernetes/claude-readonly/image
docker push registry.example.com/platform/claude-readonly:1.0.0
```

Bump the tag in `manifests/cronjob.yaml` when you push a new one.

**2. Add credentials.** Use one of these:

| Key | What it is | Where to get it |
|---|---|---|
| `ANTHROPIC_API_KEY` | API key, billed per use | Claude Console → API keys |
| `CLAUDE_CODE_OAUTH_TOKEN` | Token for a Claude Pro/Max subscription | run `claude setup-token` on your PC |

Put it in Vault (it never goes into git):

```
vault kv put secret/kubernetes/claude-readonly ANTHROPIC_API_KEY=<key>
# or
vault kv put secret/kubernetes/claude-readonly CLAUDE_CODE_OAUTH_TOKEN=<token>
```

The `external-secrets` policy already reads `secret/data/kubernetes/*`, so no
Vault policy change is needed. Then enable the ExternalSecret and push:

```
git mv kubernetes/claude-readonly/manifests/credentials-externalsecret.yaml.example \
       kubernetes/claude-readonly/manifests/credentials-externalsecret.yaml
git commit -m "Enable Claude credentials for claude-readonly" && git push
```

Check that it synced:

```
kubectl get externalsecret -n claude-readonly claude-readonly-credentials   # SecretSynced
```

All keys of the Vault path become env vars in the pod. To rotate, `vault kv put`
the new value; External Secrets picks it up within `refreshInterval` (60m), or
annotate the ExternalSecret with `force-sync=$(date +%s)` to refresh at once. To
remove access, delete the key in Vault and rename the file back to `.example`.

The pod also needs outbound HTTPS to `api.anthropic.com`.

**3. Run a check** (with your admin kubeconfig):

```
# default question: overall cluster health
kubectl create job claude-check-$(date +%s) -n claude-readonly --from=cronjob/claude-readonly

# your own question
JOB=claude-check-$(date +%s)
kubectl create job $JOB -n claude-readonly --from=cronjob/claude-readonly --dry-run=client -o yaml \
  | kubectl set env --local -f - PROMPT="Why is the keycloak app degraded?" -o yaml \
  | kubectl apply -f -

kubectl logs -n claude-readonly -f job/$JOB
```

A run stops after 15 minutes (`activeDeadlineSeconds`), and finished Jobs are
deleted after a day. Only read-only kubectl commands (plus `grep`, `jq` and similar)
may run (`--allowedTools` in `cronjob.yaml`); RBAC blocks everything else anyway.

### On your PC (local subagent)

`.claude/agents/k8s-readonly.md` runs only when you ask for it in Claude Code
("use k8s-readonly to check why keycloak is degraded"). It uses your own Claude
login, plus a kubeconfig for the ServiceAccount. Create it once, with your admin
access, after the app has synced (Git Bash; the token never goes into git):

```
API=https://<api-server>:6443
OUT=~/.kube/claude-readonly.config
NS=claude-readonly
kubectl -n $NS get secret claude-readonly-token -o jsonpath='{.data.ca\.crt}' | base64 -d > /tmp/claude-ca.crt
TOKEN=$(kubectl -n $NS get secret claude-readonly-token -o jsonpath='{.data.token}' | base64 -d)
kubectl --kubeconfig $OUT config set-cluster k8s --server=$API --certificate-authority=/tmp/claude-ca.crt --embed-certs=true
kubectl --kubeconfig $OUT config set-credentials claude-readonly --token=$TOKEN
kubectl --kubeconfig $OUT config set-context claude-readonly --cluster=k8s --user=claude-readonly
kubectl --kubeconfig $OUT config use-context claude-readonly
rm /tmp/claude-ca.crt

kubectl --kubeconfig $OUT auth can-i list pods -A          # yes
kubectl --kubeconfig $OUT auth can-i get secrets -A        # no
kubectl --kubeconfig $OUT auth can-i delete pods -A        # no
```

To rotate the token, delete the `claude-readonly-token` Secret (Argo CD recreates
it) and run the commands again. To cut access off, delete
`~/.kube/claude-readonly.config` or disable the app.

## Vault

No secrets are stored in git. Everything comes from Vault
(`https://vault-01.example.com:8200`), mostly through External Secrets.

### Engine and auth

| What | Setting | Used by |
|---|---|---|
| KV v2 engine | mounted at `secret/` | everything below |
| Kubernetes auth | mount `kubernetes-external-secret`, role `external-secrets-role`, service account `external-secrets/external-secrets`, audience `vault` | `ClusterSecretStore vault-backend-cluster` (`kubernetes/jenkins/manifests/clustersecretstore.yaml`) |
| Kubernetes auth | mount `kubernetes-kc`, role `crossplane`, service account `crossplane-system/vault-reviewer`, audience `vault` | `SecretStore vault` in `crossplane-system` (`kubernetes/crossplane/manifests/crossplane-proxmox.yaml`) |
| AppRole | mount `approle`; role ID and secret ID stored in `kubernetes/jenkins-new/vault-approle` | Jenkins (`kubernetes/jenkins/config/casc_configs/020-credentials.yaml`) |

Example setup for the External Secrets role (the other two follow the same pattern):

```
vault secrets enable -path=secret kv-v2

vault policy write external-secrets - <<EOF
path "secret/data/kubernetes/*"     { capabilities = ["read"] }
path "secret/metadata/kubernetes/*" { capabilities = ["read", "list"] }
EOF

vault auth enable -path=kubernetes-external-secret kubernetes
vault write auth/kubernetes-external-secret/config \
  kubernetes_host=https://<api-server>:6443 \
  kubernetes_ca_cert=@ca.crt \
  token_reviewer_jwt=<reviewer token>
vault write auth/kubernetes-external-secret/role/external-secrets-role \
  bound_service_account_names=external-secrets \
  bound_service_account_namespaces=external-secrets \
  audience=vault policies=external-secrets ttl=1h
```

- **crossplane** role: policy needs read on `secret/data/kubernetes/proxmox-wc`.
  The reviewer token comes from the `vault-reviewer-token` Secret in
  `crossplane-proxmox.yaml`.
- **Jenkins AppRole**: policy needs read on `secret/data/jenkins/*`. Create the
  role, then store its IDs in Vault so External Secrets can hand them to Jenkins:
  ```
  vault write auth/approle/role/jenkins token_policies=jenkins
  vault read  auth/approle/role/jenkins/role-id
  vault write -f auth/approle/role/jenkins/secret-id
  vault kv put secret/kubernetes/jenkins-new/vault-approle role_id=<...> secret_id=<...>
  ```

### Secrets read by External Secrets

Paths are relative to `secret/` (`vault kv put secret/<path> key=value ...`).

| Vault path | Keys | Kubernetes Secret |
|---|---|---|
| `kubernetes/ca-key-pair` | `tls.crt`, `tls.key` | `cert-manager/internal-ca`, `headlamp/ca-key-pair`, `jenkins/ca-key-pair`, `opensearch/ca-key-pair` |
| `kubernetes/argocd-keycloak` | `clientSecret` | `argocd/argocd-secret` (key `oidc.keycloak.clientSecret` merged in) |
| `kubernetes/headlamp` | `OIDC_CLIENT_ID`, `OIDC_CLIENT_SECRET`, `OIDC_ISSUER_URL`, `OIDC_SCOPES` (all keys are imported) | `headlamp/headlamp-oidc` |
| `kubernetes/jenkins-new/admin` | `username`, `password` | `jenkins/jenkins-credentials` |
| `kubernetes/jenkins-new/oidc` | `oidc-client-secret` | `jenkins/jenkins-credentials` |
| `kubernetes/jenkins-new/vault-approle` | `role_id`, `secret_id` | `jenkins/jenkins-credentials` |
| `kubernetes/keycloak/pg` | `username`, `password` | `keycloak/keycloak-db-user` |
| `kubernetes/claude-readonly` | `ANTHROPIC_API_KEY` or `CLAUDE_CODE_OAUTH_TOKEN` (all keys are imported; optional, ExternalSecret is disabled until you add it) | `claude-readonly/claude-readonly-credentials` |
| `kubernetes/monitoring/etcd-client-cert` | `ca.crt`, `client.crt`, `client.key` | `monitoring/etcd-client-cert` |
| `kubernetes/monitoring/grafana-keycloak` | `client_secret` | `monitoring/grafana-keycloak` |
| `kubernetes/monitoring/rocketchat` | `token`, `token_id` | `monitoring/rocketchat-credentials` |
| `kubernetes/nautobot/ldap` | `username`, `password` | `jenkins/nautobot-ldap-credentials` |
| `kubernetes/nautobot/mariadb` | `username`, `password` | `jenkins/nautobot-mariadb-secret` |
| `kubernetes/nautobot/redis` | `secret` | `jenkins/nautobot-redis-credentials` |
| `kubernetes/nautobot/secretkey` | `NAUTOBOT_SECRET_KEY` | `jenkins/nautobot-secretkey` |
| `kubernetes/nutanix-csi/prism-central` | `endpoint`, `port`, `username`, `password` | `ntnx-system/ntnx-pc-secret` |
| `kubernetes/nutanix-csi/prism-element` | `endpoint`, `port`, `username`, `password` | `ntnx-system/ntnx-secret` |
| `kubernetes/opensearch/admin-user` | `username`, `password` | `opensearch/admin-credentials-secret` |
| `kubernetes/opensearch/cerebro` | `secret` (Play application secret, 64+ random chars) | `opensearch/cerebro-secret` |
| `kubernetes/opensearch/fluentbit` | `username`, `password` | `opensearch/fluentbit-credentials-secret` |
| `kubernetes/opensearch/security` | `action_groups.yml`, `config.yml`, `internal_users.yml`, `nodes_dn.yml`, `roles.yml`, `roles_mapping.yml`, `tenants.yml` | `opensearch/securityconfig-secret` |
| `kubernetes/proxmox-wc` | `endpoint`, `api_token`, `insecure` | `crossplane-system/proxmox-wc-credentials` |

### Secrets read by Jenkins directly

Jenkins logs in with the AppRole above and reads these SSH credentials
(`kubernetes/jenkins/config/casc_configs/020-credentials.yaml`):

| Vault path | Keys | Jenkins credential ID |
|---|---|---|
| `jenkins/gitlab/ssh` | `username`, `private_key`, `passphrase` | `gitlab_vault` |
| `jenkins/slave` | `username`, `private_key`, `passphrase` | `slave_user` |
| `jenkins/mikrotik` | `username`, `private_key`, `passphrase` | `jenkins-mikrotik` |

To check that everything resolved:

```
kubectl get externalsecrets -A        # STATUS should be SecretSynced
kubectl get clustersecretstore,secretstore -A
```

## Check status

```
kubectl get applications -n argocd
kubectl get externalsecrets -A
kubectl get pods -n crossplane-system
kubectl get providers
```

## Proxmox resources (example, disabled)

`argocd/apps/proxmox-wc.yaml.example` shows how to manage a Proxmox VE cluster
from git with Crossplane. It deploys `infra/proxmox-wc`:

| File | Creates | State |
|---|---|---|
| `firewall/webaccess.yaml` | firewall rules for node `pm-01`: allow listed sources, drop everything else | deployed with the app |
| `network/vmbr1.yaml.example` | bridge `vmbr1` on `bond1`, VLAN 88 on it | example |
| `network/test-vlan-99.yaml.example` | VLAN 99 on `vmbr0` | example |
| `vms/test-vm-01.yaml.example` | VM with 2 cores, 2 GB RAM, 10 GB disk on `vmbr1`, VLAN 88 | example |

The Proxmox provider and its credentials are not part of the example: the
`crossplane-proxmox` app (`argocd/apps/crossplane.yaml`) deploys them.

To enable it:

1. Store the Proxmox API access in Vault:
   ```
   vault kv put secret/kubernetes/proxmox-wc \
     endpoint=https://<proxmox-host>:8006/ api_token='<user>@<realm>!<token-name>=<secret>' insecure=false
   ```
2. Replace the node name, addresses, bridge and datastore with your own. Check
   `firewall/webaccess.yaml` first: its last rule drops all other inbound
   traffic, so a wrong source address can lock you out of the node.
3. Rename the resource files you want from `.yaml.example` to `.yaml`, then
   `argocd/apps/proxmox-wc.yaml.example` to `proxmox-wc.yaml`, and push.

All resources use `deletionPolicy: Orphan`: deleting them in Kubernetes leaves
the real VM, network or firewall rules in Proxmox.

```
kubectl get managed                    # SYNCED and READY: True
kubectl get providers.pkg.crossplane.io
```

## AWS network (disabled)

`argocd/apps/infra-aws-vpc.yaml.example` and `infra-aws-ec2.yaml.example` are
disabled. Rename them to `.yaml` to deploy them; they also need the Crossplane
AWS providers and an AWS credentials Secret, which are no longer in this repo.

`infra/aws/vpc` creates VPC `10.0.0.0/20` in `eu-west-1`:

| Subnet  | CIDR          | Internet           | Inbound                     |
|---------|---------------|--------------------|-----------------------------|
| public  | 10.0.0.0/22   | via internet gw    | TCP 22, 443 from anywhere   |
| private | 10.0.4.0/22   | none               | only from the bastion       |
| db      | 10.0.8.0/22   | none               | only from the bastion       |

`10.0.12.0/22` is left free. The bastion runs in the public subnet with
`public-sg` and `bastion-sg`; `private-sg` and `db-sg` allow traffic only
from `bastion-sg`.
