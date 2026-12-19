# Custom CA certificates

Put CA certificates here to make the Jenkins image trust them
(Keycloak, Vault, GitLab, registry and other internal hosts).

- PEM format, file extension `.crt` (other files are ignored).
- One file can hold several certificates (a chain or bundle).
- Only public CA certificates: never put private keys here.

At build time every certificate is added to the system trust store
(`update-ca-certificates`, used by curl and git) and to the Java truststore
(`cacerts`, used by Jenkins) with the alias `custom-<file name>-<n>`.

Example:

```
certs/
  internal-ca.crt
  vault-ca.crt
```

Build from `kubernetes/jenkins/config/`:

```
docker build -t registry.example.com/platform/jenkins/jenkins-cert:<tag> .
```
