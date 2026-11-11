# Server infrastructure

This repository owns services and their host configuration on `server`.
PC configuration belongs in `ExposedCat/dotfiles`; PC services belong in
`ExposedCat/local-infra`.

- `compose.yml` and `signoz/`: container infrastructure and observability.
- [`tailscale/`](tailscale/README.md): Tailscale container and public Funnel routes.
- [`housik/`](housik/README.md): forwarding to the standalone Housik pm3 project.
- [`config/`](config/README.md): server service configuration.
- `setup.sh` and `scripts/`: installation and checks on the server.

Run on the server from this checkout:

```bash
./setup.sh
./setup.sh check
```

Setup currently installs the Avahi/systemd-resolved configuration for
`server.local`, enables Avahi at boot, and verifies registration. It requests
sudo for installation. It does not start or redeploy the Compose stack.
