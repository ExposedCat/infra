# Tailscale public access

The `tailscale` service runs with the `infra` Compose stack under pm3.
It uses userspace networking, without `/dev/net/tun`, extra capabilities,
or a host Tailscale installation. Host networking lets its HTTP proxy reach
services published on `127.0.0.1`, including apps in other pm3 projects.
Targets must have a host-published port; container DNS names from other
Compose networks are not available here.

The `infra-tailscale-state` volume preserves the node's identity across
container recreation. The socket stays inside the container. DNS acceptance
is disabled. Public routes live in [`config/serve.json`](config/serve.json).
The current route publishes [Housik](../housik/README.md) from local port
`4827` at the public HTTPS root.

## First deployment and login

After committing and pushing the configuration, deploy when ready:

```bash
ssh kitkat@server.local 'pm3 restart infra -d'
ssh kitkat@server.local 'pm3 logs infra tailscale --once --lines 50'
```

Open the login URL printed in the logs and authorize `server-infra` in your
Tailscale account. No auth key is stored in the repository. The container
allows ten minutes for initial login before restarting and trying again.
Subsequent starts reuse the persisted login.

Check the node on the server:

```bash
podman exec infra-tailscale tailscale status
podman exec infra-tailscale tailscale funnel status
```

## Publish an HTTP service

Enable MagicDNS, HTTPS certificates, and Funnel permission for this node
in your Tailscale account. See the [Funnel requirements](https://tailscale.com/docs/features/tailscale-funnel).

For example, to publish a local HTTP service on port `3000`, replace
`config/serve.json` locally with:

```json
{
  "TCP": {
    "443": { "HTTPS": true }
  },
  "Web": {
    "${TS_CERT_DOMAIN}:443": {
      "Handlers": {
        "/": { "Proxy": "http://127.0.0.1:3000" }
      }
    }
  },
  "AllowFunnel": {
    "${TS_CERT_DOMAIN}:443": true
  }
}
```

Commit, push, and deploy the change with pm3. Tailscale substitutes
`${TS_CERT_DOMAIN}` with this node's HTTPS hostname. Visitors can then reach
the app at `https://server-infra.<tailnet>.ts.net` without a Tailscale client.
Keep the app's authentication enabled where access should require login.

Additional apps can use path handlers if they support a URL prefix, or
separate HTTPS listeners on Funnel's other supported ports (`8443` and
`10000`). Funnel uses the tailnet's `*.ts.net` names and has bandwidth limits.

Edit the JSON in this repo to manage routes: the mounted configuration is
authoritative and reapplied on startup, so CLI route changes are temporary.
Deploying `{}` again removes all Serve/Funnel routes from this node.

Container settings follow the [Tailscale container documentation](https://tailscale.com/docs/features/containers/docker/docker-params).
