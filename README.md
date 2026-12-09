# NordVPN for OpenWrt — LuCI Extras

Manage NordVPN on your OpenWrt router from the LuCI web interface: sign in
once, pick where you want to appear, and decide which devices, networks or
websites go through the VPN. The router keeps the tunnel healthy by itself.

![NordVPN overview with multiple instances, live protection status and connection settings](docs/screenshots/overview.jpg)

> **Unofficial.** This project is not affiliated with, endorsed by, or supported
> by Nord Security. "NordVPN" and "NordLynx" are trademarks of their respective
> owners. You need your own NordVPN subscription and access token.

## What it's for

NordVPN's own apps run on phones and computers, one device at a time. Running
the VPN **on the router** covers everything behind it: smart TVs, consoles,
IoT gadgets and guests, none of which need an app. Doing that by hand on
OpenWrt means generating WireGuard configs, finding working servers, writing
policy-routing rules and firewall zones, and fixing things when a server dies.

This project does all of that from one LuCI page:

- **Easy setup.** Paste a NordVPN access token, choose countries, press
  *Save*. There are no config files to edit and no keys to copy
  around.
- **Choose what goes through the VPN.** Send the whole LAN, only some
  networks, only some devices, or only some websites.
- **It maintains itself.** It verifies servers before using them, rotates
  them on a schedule, and replaces a dead tunnel automatically.
- **Power-user features.** Several VPN tunnels at once, each in a different
  country, with Double VPN, Onion over VPN, a kill switch and IPv6 leak
  protection.
- **No LuCI required.** The backend works from the command line and over
  ubus too, so scripts and headless routers can use it.

Extra features developed for this project are marked **(fork)** below.

## Features

Screenshots captured from LuCI on October 28, 2026 (backend 1.8.0-r1).
The hop-mode and rotation screenshots preview unsaved options; they do not
indicate an active Tor connection or an enabled rotation schedule.

### Connecting

- **One-time sign-in.** Your NordVPN token is exchanged for a WireGuard key
  once and is **never stored**. The browser never sees the token or the key.

  ![Add named credentials with a one-time NordVPN access token](docs/screenshots/credentials-dialog.jpg)

- **Location sets.** Pick whole countries or specific cities. The first
  connection and every rotation choose from this set.

  ![Search countries in the location picker](docs/screenshots/locations.jpg)

  ![Choose a whole country or individual cities](docs/screenshots/cities.jpg)

- **Server picker.** It's grouped by country and sorted by load, with a
  one-click *Lowest load*, or you can leave it on *Automatic*. Pinning a
  server locks the tunnel to it.

  ![Server picker with automatic selection, lowest load, P2P tags and the current server](docs/screenshots/server-picker.jpg)

- **Hop modes.** *Single hop*, *Multihop* (Double VPN: enter in one country
  and exit in another), or *Onion over VPN* (exit through Tor). Tor servers
  are never picked unless you choose that mode.

  ![Single hop, Multihop and Onion over VPN controls, with the Onion option previewed](docs/screenshots/hop-modes.jpg)

- **Load-aware server choice (fork).** Automatic connects and rotations
  prefer lightly loaded servers but still spread out, so several routers or
  tunnels don't all land on the same one. You can also choose *Lowest load
  first* or plain *Random*.
- **P2P servers only (fork).** Limit a tunnel to NordVPN's servers optimised
  for file sharing. Dedicated IP servers are never picked automatically, but
  they're tagged in the picker so you can pin your own.

### Staying connected

- **Handshake-verified servers.** NordVPN's list includes dead endpoints, so
  every candidate server must complete a real WireGuard handshake before it
  is used. If none do, the last working server is restored.
- **Scheduled rotation.** Rotate every N minutes or at a set time of day. The
  page shows when the next rotation will happen.

  ![Automatic rotation schedule controls previewing an unsaved six-hour interval](docs/screenshots/rotation.jpg)

- **Watchdog.** It automatically switches servers when a tunnel goes stale,
  with backoff so a bad day doesn't hammer the servers.
- **Internet check.** It pings through the tunnel to catch a server that
  answers handshakes but forwards no traffic.
- **Live status.** The page shows the real connected city, the public IP seen
  through the tunnel, uptime, traffic and throughput, and the recent events
  (connects, rotations, recoveries) for each tunnel.
- **Protection check (fork).** NordVPN itself confirms that it sees the tunnel
  as protected, with the exit city and ISP. For a *Route all LAN traffic*
  tunnel set up by an older version that still runs on the main table, it
  also checks the path your devices take, and warns if their traffic is
  leaving through your ISP although the tunnel is up. A DNS line says whether
  lookups go to NordVPN or to your ISP's resolver.

  ![Live tunnel status with traffic, internet check, NordVPN protection and DNS](docs/screenshots/status.jpg)

- **Status page card (fork).** Every tunnel's state, location, server, uptime
  and traffic also appear on LuCI's main **Status → Overview** page.

### Choosing what goes through the VPN

- **Whole LAN.** Every network of the LAN firewall zone goes through the
  tunnel, using the tunnel's own routing table. Networks in other zones (a
  guest network, for example) and the router itself keep your normal
  connection, and the WAN default route is never modified, so a dead tunnel
  never takes anyone else offline.
- **Steered networks.** Only selected networks (for example a *media* or
  *guest* VLAN) use the tunnel. Local subnets stay reachable. The WAN side
  is not local: the upstream network (a modem's or hotspot's subnet) and any
  routes its DHCP server pushes go through the tunnel too, so a hostile
  hotspot cannot route traffic around it. Add an excluded address (for
  example a modem's `192.168.100.1`) to reach a device out there directly.

  ![Routing selected networks, devices, domains and addresses with exclusions](docs/screenshots/traffic-routing.jpg)

- **Steered devices.** Pick single devices from a searchable list of known
  clients. They're matched by MAC address, so they stay on the VPN after a
  new DHCP lease.
- **Steered domains (fork).** Send only traffic to chosen websites (and
  their subdomains) through the VPN, for example one streaming service,
  while everything else uses your normal connection.
- **Steered addresses (fork).** Like GL.iNet's *domain or IP* policy: send
  traffic to chosen IPv4 addresses or networks (for example `198.51.100.0/24`)
  through the VPN. Unlike domains, this needs neither dnsmasq-full nor clients
  that use the router's DNS. Excluded addresses work the same way.
- **Exceptions (fork).** Exclude devices (a TV, a console, a work laptop) or
  websites (a bank or a streaming service that blocks VPNs) from the VPN,
  with *Route all LAN traffic* or with steering. Excluded traffic always uses
  your normal connection, even while the kill switch blocks the rest.
- **Kill switch and IPv6 leak block.** When the tunnel is down, steered
  traffic is blocked rather than leaking out through the WAN.
- **IP masquerading (fork).** Like GL.iNet's option of the same name, NAT on
  the VPN zone is on by default and can be switched off per tunnel.
- **NordVPN DNS.** Optionally use NordVPN's resolvers, or Threat Protection,
  which blocks ads and malware at the DNS level. With *Route all LAN
  traffic*, the router's resolver uses them through the tunnel, no lookup
  falls back to your provider's resolver, and excluded devices keep your
  provider's DNS. When steering, only the steered devices and networks use
  them (their DNS is redirected through the tunnel); every other client keeps
  the router's normal DNS. See [Preventing leaks](#preventing-leaks).
  Or choose **custom DNS servers (fork)**, such as Quad9 or your own Pi-hole; they
  are reached through the tunnel and get the same DNS lock and kill switch.

  ![Kill switch, IP masquerading, IPv6 leak block and NordVPN DNS](docs/screenshots/leak-protection.jpg)

- **Leaves your own setup alone.** If you already route traffic by hand, the
  app detects it and doesn't touch it. Everything it creates is tagged and
  removed cleanly.

### Several tunnels at once

- **Multiple instances.** Run tunnels side by side, for example the main
  LAN through Germany and a media network through Serbia. Each has its own
  locations, schedule and routing. All tunnels share the *Default*
  credentials, so you paste a token once; add more named credentials to the
  bank if some tunnels should use another account. Earlier versions gave
  every tunnel its own token because NordVPN was reported to lock a key used
  from several places at once. If a tunnel's key stops working while others
  use it, give that tunnel its own entry with a separate token.

  ![Connected and disabled VPN instances with independent controls](docs/screenshots/instances.jpg)

  ![Named credential bank shared between VPN instances](docs/screenshots/credentials.jpg)

- **Advanced settings.** MTU (with a recommendation calculated from your WAN),
  connection timeout, server attempts, cache location and more.

  ![Advanced interface, MTU, server selection, watchdog, internet check and cache settings](docs/screenshots/advanced.jpg)

### Package updates

Update both packages from LuCI using the latest GitHub release, or select a
specific version. The page shows the installed backend version and provides a
reload button after installation.

![Package update controls for latest releases or a specific version](docs/screenshots/package-updates.jpg)

## How it works

```mermaid
flowchart LR
    UI["LuCI page<br/>(luci-app-nordvpn)"] -- ubus --> RPC["rpcd object 'nordvpn'"]
    CLI["CLI / scripts"] -- ubus --> RPC
    RPC --> BE["nordvpn-wireguard<br/>ucode backend"]
    D["nordvpn-service daemon<br/>(rotation, watchdog, cache)"] --> BE
    BE -- "servers, credentials" --> API[("NordVPN API")]
    BE -- "WireGuard interface + peer" --> NET["/etc/config/network"]
    BE -- "zones, rules, marks" --> FW["/etc/config/firewall"]
    BE -- "domain → nft set" --> DNS["/etc/config/dhcp (dnsmasq)"]
```

The project ships as **two packages**:

- **`nordvpn-wireguard`**, the backend (ucode, procd and an rpcd/ubus
  object). It handles credentials, the server-list cache, WireGuard setup,
  verification, rotation, routing and status. It works without LuCI.
- **`luci-app-nordvpn`**, the web page. It's a thin JavaScript view that only
  calls the backend over ubus and does nothing privileged itself.

## Installation

Supported: **OpenWrt snapshots** and **OpenWrt 25.12** (both use `apk`).

### Prebuilt packages from this fork

A nightly build publishes the day's changes to `master` on the
[Releases page](https://github.com/I-press-buttons/Openwrt-NordVPN-Luci-EZmgmt/releases/latest),
at most once a day and only when something was merged. It is tagged
`v<version>-r<date>` (for example `v1.7.0-r20260930`), and the packages carry
the same version, so `apk upgrade` picks up each new nightly. Download both
architecture-independent `.apk` files from the newest release.
To build packages on demand, run the CI workflow manually; its
`nordvpn-packages` artifact is available on the
[Actions page](https://github.com/I-press-buttons/Openwrt-NordVPN-Luci-EZmgmt/actions).
Then, on the router:

```sh
apk add --allow-untrusted ./nordvpn-wireguard-*.apk ./luci-app-nordvpn-*.apk
```

Each release also includes stable aliases for unattended updates:
`nordvpn-wireguard-latest.apk` and `luci-app-nordvpn-latest.apk`.
GitHub's `releases/latest/download/` URLs always redirect to the newest release:

```sh
wget -O /tmp/nordvpn-wireguard.apk \
  https://github.com/I-press-buttons/Openwrt-NordVPN-Luci-EZmgmt/releases/latest/download/nordvpn-wireguard-latest.apk
wget -O /tmp/luci-app-nordvpn.apk \
  https://github.com/I-press-buttons/Openwrt-NordVPN-Luci-EZmgmt/releases/latest/download/luci-app-nordvpn-latest.apk
apk add --allow-untrusted /tmp/nordvpn-wireguard.apk /tmp/luci-app-nordvpn.apk
```

After installing a release containing the updater, run either command as root:

```sh
nordvpn-update                 # latest GitHub release
nordvpn-update 1.8.0           # a specific release (v prefix optional)
nordvpn-update v1.8.0-r20261015 # a specific nightly
```

Under **VPN → NordVPN → Package updates**, select **Latest release** or
**Specific version**, enter the version/tag if needed, and click **Update
packages**. Save or discard pending configuration edits first. Progress and errors
appear on the page, including when returning to an update already in progress.
The updater downloads both APKs from the same release before installing either,
prevents concurrent updates, and removes temporary downloads afterward. A failed
download leaves installed packages untouched. Specific versions may downgrade;
the selected release must contain both `-latest.apk` assets. Installation uses
`apk add --allow-untrusted`, as above, over verified HTTPS; release APKs are
unsigned. If installation fails, inspect the reported error and installed package
versions before retrying. After success, rpcd restarts to load the updated backend;
wait a few seconds and reload the page. VPN configuration is retained by apk.

Use **HTTPS** for LuCI before entering your router password or NordVPN token.
The credentials dialog refuses token entry and submission on HTTP. Verify the
router certificate before trusting it. On routers with HTTPS already working,
you can redirect HTTP by setting `uhttpd.main.redirect_https` to `1` and
reloading uhttpd; keep SSH available while changing access settings.

Log out of LuCI and back in, then open **VPN → NordVPN**. Installing only
`nordvpn-wireguard` gives you a headless CLI/ubus service.

### Build from source

Build with the OpenWrt SDK for your target:

```bash
# backend (packages feed style)
cp -r nordvpn-wireguard "$SDK/package/nordvpn-wireguard"
cd "$SDK" && ./scripts/feeds update -a && ./scripts/feeds install -a
make defconfig
make package/nordvpn-wireguard/compile

# frontend (from an openwrt/luci checkout)
cp -r luci-app-nordvpn openwrt-luci/applications/luci-app-nordvpn
# build via the luci feed as usual
```

### Optional: domain steering

Steered domains need a dnsmasq that can fill nftables sets. Replace the
stock one with the full build. Download it first, because removing dnsmasq
also stops the router's own DNS:

```sh
cd /tmp && apk update && apk fetch dnsmasq-full
apk del dnsmasq && apk add ./dnsmasq-full-*.apk
```

## Quick start

1. Open LuCI → **VPN → NordVPN**.
2. Under **Credentials**, click **Set token** on *Default* and paste your
   64-character access token. Every tunnel uses *Default* unless you add
   more credentials and pick them per instance. To get a token, go to
   <https://my.nordaccount.com/dashboard/nordvpn/manual-configuration/> →
   **Generate new token** (a non-expiring token is fine).
3. Choose a **Hop mode** and add one or more **Locations**.
4. Leave **Server** on *Automatic*, or pin a specific server.
5. Optionally turn on **Automatic rotation** and choose what to route under
   **Traffic routing**.
6. Click **Save**. Routing and policy changes apply without reconnecting;
   selecting a different server or changing a tunnel setting reconnects.
   **Disable all VPNs** turns off every tunnel and kill switch, so LAN traffic
   routes to the WAN.

Changing only what is routed (steered or excluded devices, networks and
websites, the kill switch, IPv6 blocking, VPN DNS, the routing table) or the
rotation, watchdog, server-order and internet-check options updates the rules
in place without reconnecting, so traffic already on the VPN is not
interrupted. Addresses already resolved for steered and excluded websites are
kept across the update, so connections to them keep their path too.

Location, hop mode, server, MTU, credential and interface changes go through
a full apply. It keeps the server the tunnel is on whenever that server still
matches the new selection: if nothing the tunnel itself is built from
changed (adding a country to the locations, say), the tunnel is not even
restarted. Only a server that no longer fits (or **Reconnect**, which picks
afresh) moves the tunnel to another server. Rotation and the watchdog are
the other things that change servers; an apply and a rotation of the same
instance never run at the same time.

The page shows *configured* and *connected* as separate states: it only
reports *Connected* once a real WireGuard handshake has happened.

## Preventing leaks

A leak is anything that reveals what you do online to your provider (or to
whoever runs the network upstream of the router) while you think it is going
through the VPN. There are four kinds: **traffic** leaving through the WAN
instead of the tunnel, **DNS** lookups sent to your provider's resolver,
**IPv6** traffic (NordLynx tunnels carry IPv4 only), and anything that slips
out **while the tunnel is down**. This section covers what the router does
about each, what it cannot do, and how to check.

The strongest setup is: *Route all LAN traffic* on one instance, **Kill
switch** and **Block direct IPv6** on, and a **NordVPN DNS** option chosen.
*Route all LAN traffic* always uses a routing table of its own (named after
the interface unless you set one under Advanced settings).

### What the router does

| Leak | Protection | How |
| --- | --- | --- |
| Traffic while the tunnel is down | **Kill switch** | `prohibit` rules (priority 21000) behind the tunnel's lookup, for the routed networks and devices only, so their traffic is dropped when the tunnel's table is empty while everyone else keeps their connection. Each instance owns its rules; changing another instance never removes them. (A tunnel set up by an older version may still have a firewall REJECT rule from the LAN zone to the WAN zone until its next save.) |
| IPv6 | **Block direct IPv6** | The same mechanism, for IPv6. Keep it on: the tunnel has no IPv6, so without it IPv6-capable sites are reached directly over your provider. |
| DNS to your provider | **NordVPN DNS** + DNS lock | dnsmasq, the router's resolver, is locked to NordVPN's resolvers (`noresolv` plus its own `server` entries). Without the lock, dnsmasq also knows the WAN's resolvers and keeps probing all of them, so some lookups go there. Only the instance with *Route all LAN traffic* sets the lock. |
| The router's lookups to NordVPN's resolvers | Policy rules | They are sent into the tunnel's table (priority 19500) and, with the lock on, blocked when the tunnel is down (19501) rather than going out of the WAN. Both rules match only the router's own traffic (`in loopback`), so a device off the VPN that uses the same public resolver itself is neither pulled into the tunnel nor blocked. |
| Steered devices' and networks' DNS | DNAT | With a NordVPN DNS option on a steered instance, their plain IPv4 DNS (to the router or anywhere else) is redirected to the chosen resolver, and their steering carries it through the tunnel. The router's resolver, which every other client uses, is left alone. |
| DNS while the tunnel is down | DNS lock | Lookups fail instead of falling back to your provider. The one exception is `nordvpn.com` names, which go to the WAN's resolver, so the router can still find a server to reconnect to. This only shows that you use NordVPN, which your provider can see from the traffic anyway. |
| Excluded devices using NordVPN's DNS | DHCP option + DNAT | Excluded devices are meant to look like normal traffic, including their DNS. DHCP hands them the WAN's IPv4 resolvers (option 6, one tag per device). A firewall DNAT sends any plain DNS they still send, such as manually set DNS or a lease that has not been renewed yet, to the WAN's resolver. |

Everything is stamped (`nordvpn_managed`, `nordvpn_role`, `nordvpn_iface`)
and reverted when you turn the option off, disable or delete the instance.
Your own dnsmasq `server` entries and `noresolv` setting are kept.

### What it cannot do

- **IPv6 DNS from excluded devices.** The router also advertises itself as
  an IPv6 DNS server. An excluded device that asks over IPv6 reaches dnsmasq
  and gets NordVPN's resolvers. To avoid that, stop advertising the router as
  an IPv6 DNS server. Devices then use its IPv4 address, which gives VPN
  devices NordVPN DNS and excluded devices their DHCP-assigned resolver:
  ```sh
  uci set dhcp.lan.dns_service='0'   # LuCI: Interfaces → lan → DHCP Server → IPv6 Settings → Local IPv6 DNS server
  uci commit dhcp && /etc/init.d/odhcpd restart
  ```
- **DNS inside apps and browsers.** Chrome's *Secure DNS*, Firefox's DNS over
  HTTPS and Android's *Private DNS* use their own resolver. On VPN devices
  that traffic still goes through the tunnel, just to a third-party resolver.
  **iCloud Private Relay** sends Safari traffic through Apple's relays instead
  of the VPN; turn it off on devices that should use NordVPN.
- **Steered instances.** The DNS lock is only set by the instance that routes
  all LAN traffic. An instance that steers only some networks or devices
  redirects their IPv4 DNS instead, but a steered device that asks the router
  over IPv6 still gets the router's normal resolver. Steered websites and
  addresses use the router's resolver too (it is what fills the website
  sets).
- **The router's own traffic.** Package updates, time sync, the NordVPN API
  and the server-list download leave through the WAN. That is by design;
  only your devices' traffic is routed.
- **The router's own lookups while the tunnel is down.** The router resolves
  names through dnsmasq too, so with the DNS lock on and a routing table set,
  it can only resolve `nordvpn.com` names until the tunnel is back:
  reconnecting and rotating keep working, but time sync by hostname,
  package updates and other lookups fail in the meantime. If you need them
  then, turn the lock off by choosing no NordVPN DNS, or give the router an
  NTP server by IP address.
- **A changed WAN resolver.** The lock, the `nordvpn.com` exception and the
  excluded devices' DNS use the WAN's resolvers as they were at the last save
  or reconnect. If your provider changes them, save once.

### Checking for leaks

On a device that should use the VPN:

1. **Public IP.** <https://nordvpn.com/what-is-my-ip> should show a NordVPN
   address in the chosen country. The status band's protection check says the
   same from NordVPN's side.
2. **DNS.** Run the *Extended test* at <https://www.dnsleaktest.com> (or
   <https://browserleaks.com/dns>) two or three times. Every server should
   belong to NordVPN or its hosting providers; your provider's name must not
   appear. Turn off Secure DNS and Private Relay first, or they hide the
   result.
3. **IPv6.** <https://test-ipv6.com> should report no IPv6 connectivity with
   *Block direct IPv6* on.

On an excluded device, the same tests should show your normal IP and your
provider's (or upstream router's) resolver.

On the router:

```sh
# DNS leaving through the WAN: only nordvpn.com names should appear
tcpdump -ni "$(ubus call network.interface.wan status | jsonfilter -e '@.l3_device')" port 53

# The DNS lock
uci show dhcp.@dnsmasq[0] | grep -E "noresolv|server|nordvpn"

# Kill switch, IPv6 block and DNS rules
ip rule; ip -6 rule
uci show firewall | grep nordvpn_role

# Excluded devices: marks, DNS redirect and DHCP option (counters show hits)
nft list chain inet fw4 mangle_prerouting
nft list chain inet fw4 dstnat_lan
uci show dhcp | grep -A3 "nordvpn_role='bypass_dhcp_dns'"
```

To test the kill switch, take the tunnel down with `ifdown nordvpn` (use
your instance's interface name). A VPN device should lose internet access
and DNS, an excluded device should keep both, and `nslookup api.nordvpn.com`
on the router should still resolve. Bring it back with `ifup nordvpn`. The
watchdog may reconnect it by itself if it is enabled.

## Reference

<details>
<summary><b>Configuration file (<code>/etc/config/nordvpn</code>)</b></summary>

The backend owns the non-secret settings. A fresh install ships **disabled**.
There's one `config instance` section per tunnel. `main` is the default
instance and also holds the shared cache options.

```
config instance 'main'
	option enabled '0'
	option interface 'nordvpn'
	option routing_table ''
	option mtu ''                     # empty = default 1420; UI recommends WAN-80
	option hop_mode 'single'          # 'multihop' (Double VPN) / 'onion' (via Tor)
	option server_group ''            # '' = any, 'p2p' = P2P servers only (single hop)
	option country_code 'ee'         # legacy single-country fallback, used only
	option city_code 'ee-tallinn'    #   when 'locations' below is empty
	list locations 'ee'              # location set: countries and/or 'cc-city',
	list locations 'nl-amsterdam'    #   drives both the connect and the rotation
	option fixed_server ''            # pin a gateway; disables rotation and watchdog
	option rotation_enabled '0'
	option rotation_mode 'interval'  # or 'time'
	option rotation_interval '360'   # minutes
	option rotation_time '04:30'     # HH:MM, router local time
	option verify_timeout '8'        # seconds to wait for a WG handshake
	option max_retries '10'          # candidate servers per rotation
	option selection 'balanced'      # server order: balanced | least_load | random
	option watchdog '0'              # auto-reconnect a stale tunnel (off when pinned)
	option egress_probe '0'          # ping through the tunnel every 30 s (internet check)
	list probe_target '1.1.1.1'      # IPv4 probe targets; default 1.1.1.1 + 8.8.8.8
	option auto_routing '1'          # route all LAN traffic via the VPN
	list source_network 'media'      # or: steer only these networks
	list source_device 'aa:bb:cc:dd:ee:ff'  # and/or individual devices, by MAC
	list steer_domain 'example.com'  # and/or domains (+ subdomains); needs dnsmasq-full
	list bypass_device 'aa:bb:cc:dd:ee:01'  # exceptions: always the normal connection
	list bypass_domain 'bank.example.com'   #   (excluded domains need dnsmasq-full)
	list steer_ip '198.51.100.0/24'  # destination IPv4 address/network to steer
	list bypass_ip '203.0.113.7'     # destination IPv4 address/network to exclude
	option killswitch '0'            # block steered traffic while VPN is down
	option block_ipv6 '1'            # block direct IPv6 (leak prevention)
	option vpn_dns 'off'             # off | standard | threat | custom
	list custom_dns '9.9.9.9'        # with vpn_dns 'custom': up to 4 IPv4 resolvers
	option cache_dir ''              # empty = /var/run/nordvpn (RAM), shared by all instances; /etc, /usr, /root, /var, /tmp/dnsmasq.d etc. are refused
	option cache_refresh_interval '21600'   # seconds, background refresh
```

The generated WireGuard interface and peer live in `/etc/config/network` and
are owned by the backend. The private key is stored there for netifd, but it
never appears in any status or ubus response.

**MTU** stays at netifd's WireGuard default (1420) unless you set it. The page
recommends `WAN MTU − 80` (for example 1412 on a 1492 PPPoE line) and offers
a one-click **Use recommended**. Lower it if pages hang or throughput is
poor. LTE/5G uplinks often need less. TCP MSS clamping stays on as a
backstop.

</details>

<details>
<summary><b>ubus API</b></summary>

All methods are on the `nordvpn` object. Read methods never change anything,
and secrets are never returned.

```bash
ubus call nordvpn status            # runtime state, location, handshake age
ubus call nordvpn instances         # status of every configured VPN instance
ubus call nordvpn overview          # lightweight per-instance summary (Status page card)
ubus call nordvpn external_ip_status '{"instance":"main"}' # read cached protection/freshness (no HTTP)
ubus call nordvpn external_ip_start '{"instance":"main"}'  # start/deduplicate background check (write access)
ubus call nordvpn external_ip_status '{"instance":"main","id":"<returned-id>"}' # poll that exact check
ubus call nordvpn external_ip       # legacy synchronous compatibility endpoint (may block rpcd for 8–16 seconds)
ubus call nordvpn history '{"instance":"main"}'  # recent events, newest first
ubus call nordvpn disconnect        # take the tunnel down, pause rotation
ubus call nordvpn credentials       # credential bank: names, status, which instances use each
ubus call nordvpn remove_credentials '{"credential":"work"}'  # delete an unused entry ('default' only loses its key)
ubus call nordvpn locations         # cached country/city tree (+ per-city counts)
ubus call nordvpn servers '{"locations":["de","nl-amsterdam"],"hop_mode":"single","server_group":"p2p"}'
ubus call nordvpn refresh_status    # cache-refresh job progress
ubus call nordvpn set_credentials '{"token":"<64-hex-token>"}'                        # replace the Default key
ubus call nordvpn set_credentials '{"token":"<64-hex-token>","name":"Family plan"}'   # add a named entry
ubus call nordvpn apply             # apply the settings; keeps the server if it still fits
ubus call nordvpn apply_routing     # re-apply routing/exceptions without reconnecting
ubus call nordvpn rotate_now        # one-shot rotation (waits for the result)
ubus call nordvpn rotate_start      # the same in the background; poll apply_status
ubus call nordvpn refresh_locations # start an async server-list refresh
```

LuCI uses the asynchronous protection check. Only `state: fresh` carries a current
provider verdict; pending, stale and failed checks remain visible. Read-only users
can inspect cached observations. See [probe API and validation](docs/development/async-probes.md)
for expiry, retry limits and the retained synchronous endpoint's limitations.

`status`, `apply`, `apply_routing`, `rotate_now`, `rotate_start` and
`set_credentials` accept an `instance` argument (default `main`).
`apply_start` and `rotate_start` run the job in a detached worker, one job at
a time, and `apply_status` reports its progress and result; the LuCI page
uses these so that rpcd stays responsive while servers are verified.
`create_instance` and `delete_instance` manage
instances; a new instance starts disabled and uses the Default credentials
unless `create_instance` gets a `credential` entry id. Instance names are
unique regardless of case. An instance's `credential`
option in `/etc/config/nordvpn` picks its bank entry. `nordvpn-rotate <name>`
rotates one instance from the CLI.

`status` reports these states:

- `connected` means a WireGuard handshake happened in the last 3 minutes.
- `degraded` means the interface is up but the handshake went stale.
- `no_egress` means the handshake is fresh but nothing gets through (only
  reported with the internet check on).

It also reports `enabled`, `fixed` (a server is pinned), `rotation.next_run`,
and, while the tunnel is up, `uptime` and `transfer`.

Access is gated by the `luci-app-nordvpn` ACL. A read-only LuCI account can't
call the write methods. The ACL grants only the methods the page uses; the
synchronous `apply`, `rotate_now` and `external_ip`, which hold rpcd (and so
all of LuCI) for seconds to minutes, and `status` and `clear_credentials`
stay available to root through `ubus call`.

</details>

<details>
<summary><b>Server verification, rotation and selection</b></summary>

All WireGuard servers in a country share one public key, so a dead endpoint
still brings the interface "up" without an error. Both **apply** and
**rotation** therefore wait up to `verify_timeout` seconds for a real
handshake (`wg show latest-handshakes`) before accepting a server.

- **Rotation always changes server.** The current server is excluded. Up to
  `max_retries` candidates are tried, and if none completes a handshake the
  last working server is restored. If nothing but the current server
  matches, rotation leaves the working tunnel alone.
- **Try order** comes from `option selection`:
  - `balanced` (the default) is a shuffle weighted by `101 − load`.
  - `least_load` tries servers strictly by load.
  - `random` ignores load.

  Load figures come from the cached server list, so they're at most
  `cache_refresh_interval` (6 h by default) old.
- **Rotation stays within the hop mode.** Multihop rotates among Double VPN
  servers with the same exit country. Onion rotates among onion servers
  only. With `server_group 'p2p'`, single hop rotates among P2P servers only.
  The smaller pools may have only one server in a location, and then there
  is nothing to rotate to.
- **Scheduling.** The rotation clock is saved in
  `/var/run/nordvpn/rotate_state.json`, so a daemon restart neither resets
  the schedule nor triggers an extra rotation.

</details>

<details>
<summary><b>Watchdog and internet check</b></summary>

- **Watchdog** (`option watchdog '1'`) is off by default. If a tunnel stays
  `connecting`, `degraded` or `disconnected` for 60 s, the watchdog rotates
  to another verified server. Retries back off from 120 s, doubling up to
  900 s, and the backoff resets once the tunnel reconnects. It never runs
  while a server is pinned, and it shares a lock with scheduled rotation and
  with a full apply of the same instance, so they never restart the tunnel
  at the same time.
- **Internet check** (`option egress_probe '1'`) pings the probe targets
  through the tunnel device every 30 s. It uses IPv4 literals, so no DNS is
  needed. After 3 failures in a row the state becomes `no_egress`, and the
  watchdog, if it's on, treats that like a stale handshake. The failure count
  starts over whenever the server changes.

</details>

<details>
<summary><b>Traffic routing and firewall details</b></summary>

On every apply the backend first works out which routing mode applies:

- **Manual.** Your own routes or rules reference the VPN interface or its
  table. The app then doesn't touch routing or the firewall: it creates
  nothing, and protections it set up earlier (kill switch, IPv6 block, DNS)
  stay in place until you remove your routes or disable the instance. It
  only warns if IPv6 could leak.
- **Automatic** (*Route all LAN traffic*). The backend sets
  `route_allowed_ips` on the peer, creates a masquerading zone and a
  LAN → VPN forwarding, and adds the DNS override. The tunnel's default route
  lives in the instance's routing table (the one set under Advanced
  settings, otherwise one named after the interface that is not written to
  the config), never in the main table, so it cannot replace the WAN's
  default route. The backend steers every network of the LAN zone into that
  table, as described under *Steered*, including its kill switch and IPv6
  `prohibit` rules. Networks in other zones and the router itself keep the
  WAN. (Older versions put the default route in the main table, where it
  also captured networks outside the LAN zone; such a tunnel moves into its
  table on the next save, without reconnecting.) Only one enabled instance can route
  all LAN traffic: the checkbox is locked on the others, and if the config
  sets it on several anyway, the first one (main first) wins and the rest
  log a note and fall back to their steering. The kill switch and IPv6 rules
  belong to the instance that created them, so applying or deleting another
  instance never removes them. With a NordVPN DNS option on, that instance
  also locks dnsmasq to NordVPN's resolvers; see
  [Preventing leaks](#preventing-leaks).
- **Steered.** Policy rules send only the selected traffic into the
  instance's routing table:
  - **Networks:** `in <network> lookup <table>` at priority 20000.
  - **Devices:** an fw4 MARK rule per MAC, and one `mark … lookup <table>`
    rule at priority 19000. The mark is the table id in the top byte
    (`0xff000000`), which keeps clear of mwan3 and pbr, so the table id must
    be 1–255. The default table gets one automatically. Every MARK rule is
    written as `src <LAN zone>` with `dest '*'`, the only shape fw4 places in
    `mangle_prerouting`, ahead of the routing decision, so devices are
    matched on the LAN zone's networks.
  - **Domains:**
    - dnsmasq resolves the listed domains into an fw4 nft set
      (`nv_<interface>_dom`), using a tagged `config ipset` in
      `/etc/config/dhcp`.
    - One MARK rule gives LAN traffic to those addresses the device mark.
    - This needs `dnsmasq-full`; without it nothing is created and the page
      warns. At most 64 domains per instance, and it only works for clients
      that use the router's DNS (DNS-over-HTTPS bypasses it).
    - The tunnel carries IPv4 only. The domains' IPv6 addresses go into a
      second set (`nv_<interface>_dom6`) with the same mark, so with *Block
      IPv6* on, the mark's IPv6 prohibit rule stops a dual-stack client from
      reaching a steered site over WAN IPv6, and it falls back to IPv4
      through the tunnel. With *Block IPv6* off, that IPv6 traffic uses the
      normal WAN route.
    - A firewall reload empties the sets. After its own changes the backend
      puts the IPv4 addresses back (unless a domain was removed from the
      list) and reloads dnsmasq, which only restarts it when its config
      changed; after anyone else's reload, and for IPv6 always, the sets
      refill as clients look the names up again. Until a client does, its
      traffic to an address it still has cached is not marked and uses the
      normal WAN route.

  - **NordVPN DNS:** an fw4 DNAT per steered device (by MAC) and per local
    subnet of each steered network sends their port-53 traffic to the
    resolver; excluded devices are left out. The router's own resolver is
    not changed, so other clients keep their normal DNS. With *Route all LAN
    traffic* the router's resolver uses NordVPN instead, and
    `iif lo to <resolver>/32 lookup <table>` at priority 19500 sends the
    router's own lookups through the tunnel.

  Prohibit rules (priority 21000) act as the kill switch and IPv6 block.
  They only fire when the tunnel's table can't serve the traffic. Every local
  IPv4 subnet is mirrored into the table so LAN and VLAN traffic stays local.
- **Exceptions.** Excluded devices (an fw4 MARK rule per MAC) and excluded
  domains (a second dnsmasq-filled set, `nv_<interface>_byp`) get the main
  table's id, `0xfe000000`, as their mark. One `mark … lookup main` rule per
  family at priority 18000 comes before every steering and prohibit rule,
  so excluded traffic skips the tunnel and the kill switch and keeps its
  IPv6.

  An excluded domain excludes its **addresses**, for every client. A site
  behind a shared CDN (Cloudflare, Akamai, Fastly and the like) shares those
  addresses with many unrelated sites, so excluding it also sends every
  client's traffic to those other sites over the normal WAN route, with your
  real IP. The set keeps an address until the next firewall reload. Prefer
  excluding a device, or a domain with its own addresses. With *Route all LAN traffic* they rely on its LAN-zone steering
  described under *Automatic*: its kill switch is a set of `prohibit` rules
  that the exception rule comes before.

Everything the app creates is tagged `nordvpn_managed`. Turning a toggle off
removes exactly those objects. User zones, forwardings, routes, rules and
dnsmasq sections are never modified.

</details>

<details>
<summary><b>Services, logs and cache</b></summary>

```bash
service nordvpn status
service nordvpn version        # installed version
logread -e nordvpn
```

One procd-supervised daemon (`nordvpn-service`) re-reads the config every
30 s. It refreshes the server list every `cache_refresh_interval`, counted
from the cache file's own write time, so a restart (every config save
restarts it) does not download a list that is still fresh. It refreshes on
its first tick if the cache is missing, older than 24 h or than the
interval, or was written by an older version. A failed refresh is retried
after 2 min, then 4, 8 and so on, up to the interval. **Refresh server list**
in the UI runs the same worker on demand. Cache writes are atomic and
locked, and a failed refresh keeps the previous cache.

The last 50 events per instance are kept in `/var/run/nordvpn/events*.json`
and are cleared on reboot.

</details>

## Security

- The access token reaches curl only through an anonymous pipe. It never
  appears in argv, environment variables, temp files or logs, and it's never
  saved. Only the derived WireGuard key is kept, in the root-only
  `/etc/config/nordvpn_credentials` (and on each tunnel's interface, where
  netifd needs it).
- External commands are built from argument lists, and every interpolated
  value (interfaces, hostnames, domains, schedules, paths) is validated
  against an allow-list first.
- Every ubus input has a fixed schema and is validated for format and range.
- The browser never receives the token or the WireGuard private key.
- The tunnel endpoint must be a `*.nordvpn.com` server, so a tampered
  server-list cache can't point the tunnel anywhere else.

**What the router connects to.** Nothing listens on the network; the VPN
firewall zone rejects all input and forwarding from the tunnel side.
Outbound:

- `api.nordvpn.com`: the one-time token exchange, the server list (every
  `cache_refresh_interval`, 6 h by default) and, while the LuCI page is open,
  the protection check. That check goes through the tunnel and, with *Route
  all LAN traffic* and no routing table, once more along the path the LAN
  takes.
- The NordVPN WireGuard server you're connected to (UDP 51820).
- Only if you turn them on: NordVPN's DNS resolvers (`vpn_dns`), and pings
  to the `probe_target`s (default `1.1.1.1` and `8.8.8.8`) through the tunnel
  every 30 s for the internet check.

Packages from CI artifacts and Releases are **unsigned**, which is why
installing them needs `--allow-untrusted`. Only install packages you built
yourself or downloaded from this repository over HTTPS.

## Upgrading

*Route all LAN traffic* now always runs on the tunnel's own routing table.
A tunnel set up by an older version keeps working as before until the next
**Save and apply**, which moves it onto its table without reconnecting.

Upgrading from the legacy Lua `luci-app-nordvpn` runs a one-time migration.
It copies your settings, keeps the existing key and tunnel, and removes any
stored token and old cron jobs. Downgrading to the Lua package isn't
supported.

## Related projects

- [**NordVPN Lite**](https://nordvpn.com/blog/nordvpn-for-openwrt-routers/) is
  the official, deliberately minimal OpenWrt client: one NordLynx connection
  with a basic setup.
- [**NordVPN-Easy-OpenWrt**](https://github.com/tis24dev/NordVPN-Easy-OpenWrt)
  is a shell-based community integration with health checks and recovery.
- Config generators such as
  [NordVPN-WireGuard-Config-Generator](https://github.com/mustafachyi/NordVPN-WireGuard-Config-Generator)
  produce static `.conf` files and leave routing, rotation and recovery to
  you.

## Finding settings

The tunnel selector and live VPN status appear first, followed by Recent events.
Per-tunnel settings are grouped into **Connection**, **Routing & protection**,
**Recovery**, and **Advanced** tabs. Tabs preserve unsaved edits. **Recovery**
groups the watchdog and internet checks; scheduled server changes are optional.

**Global settings** holds credentials, the shared server list/cache, package
updates, and instance management. **Manage tunnels** opens that management area.
The sticky Save/Discard bar names the selected tunnel, explains whether saving
reconnects it, and flags shared cache changes. Destructive actions retain their
warnings; disabling all VPNs requires confirmation because it removes kill
switches and releases affected traffic to the WAN.

Detailed field help is expandable; the [options guide](docs/OPTIONS.md) describes
the controls and their effects.

## Development

The offline ucode tests need no account and no network:

```bash
# with ucode + ucode-mod-fs + ucode-mod-math available
sh nordvpn-wireguard/tests/run.sh
```

CI (`.github/workflows/build.yml`) runs shell and JSON checks, ESLint on the
LuCI view, and the ucode tests on every pull request and branch push (except
`gh-pages`). Pushing a feature branch opens a PR to `master`; once those checks
pass, CI squash-merges the exact tested commit and deletes the branch. Failed
checks leave the PR open. GitHub's branch protection and review rules still
apply. Pushes to `master` do not open PRs.

Package builds run only for changed nightlies, deliberate version tags, or a
manual workflow run. A manual run with *nightly* unticked builds both packages
with the snapshot SDK and uploads the `nordvpn-packages` artifact without
publishing a release.

Releases come from two places:

- **Nightly** (06:17 UTC). If `master` changed since the latest release, CI
  builds it with `PKG_RELEASE` set to the date and publishes
  `v<PKG_VERSION>-r<YYYYMMDD>`, with notes generated from the changes merged
  since the previous release. The date is set in CI only; the Makefiles keep
  `PKG_RELEASE:=1`. To publish one right away, run the workflow from the
  Actions page with *nightly* ticked (at most one per day).
- **Versioned releases.** To ship a new version, bump `PKG_VERSION` in both
  Makefiles (for example to `1.8.0`), merge it, and push an annotated `v*` tag
  (`git tag -a v1.8.0 -m "..."`). The tag message becomes the release notes.
  `1.8.0-r1` sorts above every `1.7.0` nightly, so routers upgrade to it.

## Credits and license

Originally created by **Andrey Aleksandrov** ([@Aladex](https://github.com/Aladex))
as [nordvpn-luci](https://github.com/Aladex/nordvpn-luci). This fork, by
**Chris Morris** ([@I-press-buttons](https://github.com/I-press-buttons)), adds
load-aware selection, the P2P server filter, domain steering, exceptions, the
protection check and the Status page card on top.

[MIT](LICENSE). Do whatever you want with it, just keep the copyright notice.
