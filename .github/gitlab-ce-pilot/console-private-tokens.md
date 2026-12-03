# Console private GitLab API

Configure `GITLAB_CONSOLE_PRIVATE_TOKEN_SOURCES` in the GitLab Rails
environment as a JSON object. Keys are the GitLab user IDs dedicated to
Console, encoded as strings. Each value is the SHA-256 hex digest of a random
32-byte secret encoded as a lowercase hex string. The private gateway uses the
hex string itself. Use a separate secret for each gateway identity.

The private listener accepts client certificates from the designated workload
identity. It sets `X-GitLab-Console-Origin-Secret` on proxied requests after
authenticating the client, replacing any incoming value. All public listeners
strip this header. Keep the gateway private with a ClusterIP Service and a
NetworkPolicy for the authorized workload. Store the origin secret and TLS
keys in Kubernetes Secrets and omit the origin header from logs and traces.
Traffic to the upstream must stay on loopback or an authenticated private link.

The guard permits PAT authentication for the configured user IDs on private
REST v4 requests. Existing GitLab scopes, expiry, revocation and project
permissions still apply. Use fresh service identities and limit their project
membership. On the Console deploy client, set the private `GITLAB_URL`,
`GITLAB_CLIENT_TLS_CERT_FILE`, `GITLAB_CLIENT_TLS_KEY_FILE`, and different
`GITLAB_TOKEN` and `GITLAB_WRITE_TOKEN` values. Trust the private server CA
through `NODE_EXTRA_CA_CERTS` when required.

Keep pilot credentials and pilot data isolated. Verify private read, approved
write, public rejection of both PATs, rejection with the wrong mTLS identity,
and continued access through the existing build path. Verify merge, retry,
deploy, and the return webhook before switching shared traffic. Revoke
superseded credentials after the new route is verified and the old
credentials have no active callers.
