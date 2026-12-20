# Port forwarding for internet play

To play with someone in another city, the host must make two ports reach the host's game:

| Port | Protocol | What it is for |
|---|---|---|
| `7777` | **TCP** | Room lobby, session setup/control and save transfer |
| `7777` | **UDP** | In-game inputs (required; without it the session stalls after START GAME) |

You do **not** need to forward `7778` for internet play. That port is only the LAN discovery beacon.

> Only the host needs port forwarding. Guests just need normal internet access and the host's public IP in
> **ENTER ADDRESS**.

## 1. Find the host PC's LAN IP

The host's game must be reachable at this address from the router.

- **Windows with WSL mirrored networking:** use the Windows Wi-Fi/Ethernet IPv4 address (`ipconfig`).
- **Native Linux:** use the Linux PC's LAN IPv4 address (`hostname -I` or `ip -4 addr`).
- **Windows with default WSL2 NAT:** see [WSL2](#wsl2-default-nat) below first. Forwarding to the Windows IP alone
  will not reach a game running inside a NATed WSL2 distro.

Example: `192.168.1.104`.

It is a good idea to give the host PC a **DHCP reservation** (static lease) in the router so this IP does not change.
If it changes, the port-forward rule points to the wrong machine.

## 2. Add the rule on the router

1. Find the router's admin address. It is usually the "Default Gateway" in `ipconfig` / `ip route`, often
   `192.168.1.1` or `192.168.0.1`. The router label also has the login details.
2. Log in and look for **Port Forwarding**. Depending on the router brand it may be called **Virtual Server**,
   **NAT Forwarding**, **Port Mapping**, **Gaming** or **Applications & Gaming**.
3. Create a rule (or two rules if the router does not offer a combined TCP+UDP protocol):

| Field | Value |
|---|---|
| Name | `Rayman Co-op` |
| Protocol | `TCP + UDP` (or `Both`; otherwise one TCP rule and one UDP rule) |
| External / WAN port | `7777` |
| Internal / LAN port | `7777` |
| Internal / Private IP | the host PC's LAN IP, e.g. `192.168.1.104` |
| Enabled | yes |

Save/apply the rule. Do not use DMZ unless you understand the risk; a single port-forward rule is enough.

## 3. Allow the ports in the host firewall

**Windows (PowerShell as Administrator):**

```powershell
New-NetFirewallRule -DisplayName "Rayman Co-op TCP 7777" -Direction Inbound -Protocol TCP -LocalPort 7777 -Action Allow
New-NetFirewallRule -DisplayName "Rayman Co-op UDP 7777" -Direction Inbound -Protocol UDP -LocalPort 7777 -Action Allow
```

**Native Linux (ufw):**

```sh
sudo ufw allow 7777/tcp
sudo ufw allow 7777/udp
```

If another firewall is installed, allow the same two ports there.

## 4. Get the public IP and check for CGNAT

Find the public IP from the host network, for example:

```sh
curl -s https://api.ipify.org
```

Compare that with the **WAN / Internet IP** shown on the router's status page.

- **They match:** share the public IP with the guests. They type it in **ENTER ADDRESS**.
- **They differ, or the router WAN IP is `100.64.x.x`–`100.127.x.x`:** the ISP is using CGNAT. Incoming port
  forwards will not work. Use a mesh VPN instead (see below), or ask the ISP for a public IPv4 address.

## 5. Test it

1. Host: launch the game, press **F2**, choose **CREATE ROOM**.
2. A friend on a **different network** (for example, their phone hotspot) presses **F2**, chooses
   **ENTER ADDRESS**, types the host's **public IP** and chooses **CONNECT**.
3. The host sees them in the roster, then chooses **START GAME**.

Diagnosis:

- **`COULD NOT CONNECT`** -> the public IP is wrong, the router rule is missing/wrong, or TCP `7777` is blocked.
- **Room fills, but the game stalls or never loads after START GAME** -> TCP works and UDP `7777` does not.
  Fix the UDP forward and firewall rule.
- **Works on the same Wi-Fi but not from outside** -> you are probably on CGNAT or testing with a hairpin-NAT
  limitation; test from a real different network.

While the room is open you can also test TCP `7777` with an online port checker, but the real test is a friend
joining from outside. There is no reliable generic online UDP port checker for this.

## WSL2 default NAT

By default WSL2 runs behind its own NAT, so the game's sockets live inside the WSL VM, not on the Windows LAN
interface. Router forwarding to the Windows IP will not reach the game, and `netsh interface portproxy` only forwards
TCP (not the UDP `7777` the session needs).

Inside WSL, check the mode:

```sh
wslinfo --networking-mode
```

- **`mirrored`:** WSL shares the Windows network interfaces. Use the Windows LAN IP as the internal IP in the router
  rule and add the Windows Firewall rules above. (On Windows 11 22H2+ you can enable this in
  `C:\Users\<you>\.wslconfig` with the snippet below.)
- **`nat`:** switch to mirrored networking if your Windows/WSL version supports it:

  ```ini
  [wsl2]
  networkingMode=mirrored
  ```

  Then run `wsl --shutdown` from Windows and start WSL and the game again. Check that `hostname -I` inside WSL and
  `ipconfig` on Windows now show the same LAN IP.
- **Still on NAT / can't change it:** use a mesh VPN inside the WSL distro (see below), or run the game on a native
  Linux machine.

## Alternative: no router changes (mesh VPN)

If port forwarding is blocked (CGNAT, locked router, mobile internet), use a mesh VPN such as **Tailscale** or
**ZeroTier** on every player's machine:

1. Install and sign in to the same mesh network on every PC (inside the WSL distro if the game runs there).
2. Get the host's mesh IP, e.g. `tailscale ip -4` (usually `100.x.y.z`).
3. Host creates the room; guests choose **ENTER ADDRESS** and type that mesh IP.

The game does not include a VPN, relay or NAT-traversal service itself; this is just using the direct-IP menu over a
private mesh network.

## Security note

The room has no password. Anyone who can reach the host's IP on TCP `7777` while a room is open can attempt to join.
Share the address only with your friends, close the room when done, and remove the port-forward rule if you no longer
use it.
