NASty = Unraid OS server (user_machines.md), `ssh nasty` → root@nasty.home.arpa (alias in `~/.ssh/config`).

- Claude's shell can't reach user's SSH agent; no key files on disk → `ssh nasty` works only via user's open ControlMaster socket (`ControlPersist 600`). Never `-o ControlPath=none` (auth fails). No socket / after NASty reboot → ask user to run `! ssh nasty true`, then proceed.
- Sandbox blocks control socket + DNS → `dangerouslyDisableSandbox`.
- Unraid runs separate dhcpcd `-4`/`-6` on br0. Plain `dhcpcd -n br0` spawns a third daemon racing on `/etc/resolv.conf` (2026-12-08 incident, fixed by reboot). Refresh: `dhcpcd -4 -n br0` + `dhcpcd -6 -n br0`, or `/etc/rc.d/rc.inet1 restart`.

**Why:** a failed SSH check misreported NASty as down after its reboot; a DNS refresh broke DNS.
