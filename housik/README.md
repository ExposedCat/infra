# Housik

The `housik` service builds [Chipi-Chapa-Corp/housik](https://github.com/Chipi-Chapa-Corp/housik)
at commit `feab1a726883b7d01203218c4184cb77bcbb6c1c` directly from its Git build
context. Podman uses the upstream `Containerfile`; a separate server checkout
is unnecessary. To update, change both the commit in `build.context` and the
image tag in `compose.yml`, then commit, push, and deploy with
`pm3 restart infra -d`.

The app binds to `127.0.0.1:4827`. The [Funnel configuration](../tailscale/config/serve.json)
publishes it at the HTTPS root of `server-infra.<tailnet>.ts.net` after
[Tailscale login and Funnel enablement](../tailscale/README.md).

`PROTOCOL_HEADER`, `HOST_HEADER`, and `ADDRESS_HEADER` use the headers that
Tailscale's proxy sets. This lets Housik derive the HTTPS origin for secure
cookies and form checks, and use the visitor's IP for rate limits. No fixed
`ORIGIN` is set. Keep the backend bound to loopback because these headers are
trusted. See [SvelteKit's proxy settings](https://svelte.dev/docs/kit/adapter-node#Environment-variables-PROTOCOL_HEADER-HOST_HEADER-and-PORT_HEADER).

SQLite and receipts persist in the `infra-housik-data` volume. The upstream
image runs as the non-root `node` user. Do not remove this volume during
updates; it contains production data. Back up the SQLite database using its
backup API, or stop Housik before copying the database and receipts together.

Receipt scanning is optional. To enable it, set `HOUSIK_OPENAI_API_KEY` in
the server's ignored `.env` through your secret provisioning process before
recreating the app. `HOUSIK_OPENAI_MODEL` defaults to `gpt-4.1-mini`. Normal
trip and expense functionality works without a key.

Check the running service on the server:

```bash
podman healthcheck run infra-housik
curl -fsS http://127.0.0.1:4827/ > /dev/null
pm3 logs infra housik --once --lines 50
```

Account creation happens on first sign-in with a new username and password.
Trip data remains scoped to its owner and invited usernames.
