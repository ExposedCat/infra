# Server service configuration

These files configure LAN discovery on the Fedora host named `server`.
They belong to the host, independently of the containers in `compose.yml`.

From the infrastructure checkout **on the server**, install with:

```bash
./setup.sh
```

The installer requests sudo, backs up changed files under
`/var/tmp/infra-host-config.*`, installs root-owned copies under `/etc`,
restores SELinux labels, and enables Avahi at boot. It restarts discovery
when needed and checks that Avahi finishes registering `server.local`.
If installation or registration fails, it restores the previous files.
The installed files remain in effect across reboots; rerun the installer
after changing the tracked configuration.

To check for configuration drift and verify local registration:

```bash
./setup.sh check
```

Verify resolution and SSH **from another machine on the LAN**:

```bash
getent ahostsv4 server.local
ssh kitkat@server.local
```

## Configuration

- `avahi/avahi-daemon.conf` pins the advertised base name to `server` and
  publishes IPv4 records over IPv4 mDNS. IPv6 networking remains enabled.
- `systemd/resolved.conf.d/60-mdns.conf` leaves mDNS publication to Avahi
  while allowing systemd-resolved to resolve other local names.

On November 9, 2026, repeated Ethernet link reconnects and IPv6 address changes
coincided with Avahi renaming its advertisement to `server-2.local`.
This matches the upstream [spurious name conflict bug](https://github.com/avahi/avahi/issues/117).
IPv4-only advertisement avoids that IPv6 trigger; it is a workaround rather
than a guarantee against every possible discovery failure. A real device
claiming `server.local` can still cause a name conflict.

For a stable name independent of multicast discovery, configure a DHCP
reservation for the server's Ethernet MAC `D8:9E:F3:79:20:43` and an internal
DNS record such as `server.home.arpa` on the LAN DNS server. Clients must
use that DNS server. Do not put unicast DNS records under `.local`, which
is reserved for mDNS. The router configuration is separate from these files.
