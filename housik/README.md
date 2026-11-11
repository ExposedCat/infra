# Housik forwarding

Housik runs as its own pm3 project, `housik`, from
`/home/kitkat/housik` on the server. Its app container and persistent data
are managed by [Chipi-Chapa-Corp/housik](https://github.com/Chipi-Chapa-Corp/housik).
See that repository's [deployment guide](https://github.com/Chipi-Chapa-Corp/housik/blob/main/DEPLOYMENT.md).

Infra runs the project's dedicated Tailscale container and
[Funnel route](../tailscale/config/serve.json). The route forwards public
HTTPS requests to `http://127.0.0.1:4827`. Tailscale's host networking reaches
this port across pm3 projects; there is no shared Compose lifecycle or
dependency on Housik's container name.

After pushing app changes, redeploy Housik independently:

```bash
ssh kitkat@server.local 'pm3 restart housik -d'
ssh kitkat@server.local 'pm3 view housik'
ssh kitkat@server.local 'pm3 logs housik --once --lines 50'
```

App deployments leave Tailscale and SigNoz running. The public endpoint is
<https://housik.mercat-pumpkinseed.ts.net/>.
