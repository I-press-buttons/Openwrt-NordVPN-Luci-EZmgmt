# CLAUDE.md

Manages NordVPN on an OpenWrt router from the LuCI web interface. `README.md` is the full reference
for features and options. The main branch is `master`.

- `nordvpn-wireguard/`: the backend, in ucode. It handles credentials, the server cache, WireGuard,
  routing, rotation and status, and works without LuCI.
- `luci-app-nordvpn/`: the web page. It only calls the backend over ubus and does nothing privileged.
- `docs/development/`: how the harder parts work (routing transactions, locking, background jobs).
  Read the matching page before changing one of them.

## Commands

```sh
sh nordvpn-wireguard/tests/run.sh             # backend; exits 2 and skips if ucode is missing
node luci-app-nordvpn/tests/overview.test.js  # page; prints nothing when it passes
npx eslint luci-app-nordvpn
```

`.github/workflows/build.yml` shows how to build a minimal `ucode` and which ESLint packages to
install. Offline tests don't prove a change works on a router, so say when it wasn't tried on one.

## Shipping

**Pushing a branch merges it.** CI checks the branch, squash-merges it to `master` and deletes it. If
`master` changed, a nightly release goes out at 06:17 UTC and routers can install it. So:

- Push only finished work.
- Open the pull request yourself, right with the push. CI can't create one in this repo, and its
  merge step fails without it. Re-running the failed job once the pull request exists fixes that.
- Don't push straight to `master`.

## Constraints

- A mistake can cut off someone's internet or leak traffic outside the VPN. Fail closed: when the
  tunnel is down, protected traffic stays blocked.
- Every backend fix gets an offline test that fails without it.
- Scripts run on the router's BusyBox `sh`. No bash features.
- Upgrades must keep the user's existing `/etc/config/nordvpn`.
- This repo is public. No real credentials, keys or network details in code, tests or docs.
