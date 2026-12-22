# Playing online co-op

The online menu is opened with **F2** in game. While it is open the game does not receive gameplay input.

## Supported platforms

| Platform | Status | How to play |
|---|---|---|
| **Windows 10/11 x64** | **Supported** | The portable Windows x64 release launches `Rayman Origins Co-op.exe` directly; no WSL is needed. The source wizard can also run the game inside **WSL2 + WSLg**. Tested on Windows 11. |
| **Linux x86-64** | **Supported** | Run the native build (`./private/build/rayman`) with Vulkan 1.1. |
| **Native Windows x64** | **Supported** | Launch the portable `Rayman Origins Co-op.exe`, `private\build-win\Rayman Origins Co-op.exe`, or `%RAYMAN_NATIVE_EXE%` through the wizard, or directly with the game folder as its argument. WSL is not involved. |
| **Android** | **Not supported by this mod** | The menu and session re-exec flow target the Linux/WSL PC build only. |
| **macOS** | **Not supported** | Neither the upstream PC recomp nor this mod targets macOS. |

## Host a room

1. Launch the game: `Rayman-Co-Op.bat play` on Windows (portable exe first, then a source-built native exe, then
   the WSL build), or `./private/build/rayman` on Linux/WSL.
2. Press **F2**, select **CREATE ROOM**.
3. The room panel shows `ADDRESS <ip> PORT 7777`. Share that address with the other players.
4. As players connect, they appear in the four roster slots. The host is always slot 1.
5. When at least one other player is in the room, select **START GAME**.

The host's game sends the start command; every game restarts together into the same online session. The host also
owns the starting state and the virtual clock.

## Join a room

1. Run the game and press **F2**.
2. Select **JOIN A ROOM** to see rooms discovered on the local network, or **ENTER ADDRESS** to type the host's IP
   or hostname.
3. Select a discovered room, or type the address and choose **CONNECT**.
4. Wait in the room panel until the host selects **START GAME**.

The menu buttons:

| Screen | Rows |
|---|---|
| Main | CREATE ROOM · JOIN A ROOM · CLOSE |
| Room (host) | START GAME · CLOSE ROOM |
| Rooms nearby | discovered rooms · ENTER ADDRESS · BACK |
| Host address | CONNECT · BACK |
| Joined room | LEAVE ROOM |
| Online session | LEAVE SESSION · CLOSE |

A room has four slots including the host. A fifth player trying to join gets **ROOM FULL** on the host side.

## In game

- **F2** opens or closes the menu.
- In a session, **F2** shows the four player slots; use **LEAVE SESSION** to drop back to single player, or
  **CLOSE** to return to the game.
- For the first ten seconds of a session, a small `ONLINE:` strip at the top shows the player numbers and names.

## Network ports

| Port | Protocol | Purpose |
|---|---|---|
| `7777` | TCP | Room lobby, session setup/control, save transfer and the direct-connect address |
| `7777` | UDP | Session input packets and ping/pong (required once the game starts) |
| `7778` | UDP | LAN discovery beacon (LAN only; not used when joining by address) |

On the host firewall, allow inbound **TCP `7777`** and **UDP `7777`**. Also allow UDP `7778` if you want automatic
LAN discovery. Guest PCs only need outbound access to the host.

### Same LAN

Discovery should work automatically. Some guest Wi-Fi networks block broadcast or client-to-client traffic; in that
case use **ENTER ADDRESS** with the host's LAN IP, which bypasses discovery.

### Virtual LAN / mesh VPN (no port forwarding)

If the host cannot open router ports (CGNAT, locked router, mobile internet), every player can join a private
virtual LAN instead: **Tailscale** (same tailnet), **ZeroTier** (same network ID), **Radmin VPN** or **Hamachi**.
No public IP or router rule is needed.

1. Every player installs and joins the same virtual network. For the host's address:
   - Tailscale: `tailscale ip -4` (usually `100.x.y.z`).
   - ZeroTier: the host's Managed IP in ZeroTier Central, or `zerotier-cli listnetworks`.
   - Radmin VPN / Hamachi: the host's VPN IPv4 address in the app.
2. If Play uses the WSL fallback, install and run the VPN **inside WSL** (or verify with `ip addr` inside WSL that it
   can see the virtual adapter). The game inside WSL must reach the VPN interface there. For the native Windows exe,
   install and run the VPN on Windows as usual.
3. Host: **F2 -> CREATE ROOM** and share the **virtual IP**, not the private IP shown in the room panel and not a
   public IP.
4. Guests: **F2 -> ENTER ADDRESS**, type the host's virtual IP, choose **CONNECT**. The host waits until everyone
   is in the roster, then chooses **START GAME**.

- Use **ENTER ADDRESS**, not **JOIN A ROOM**: VPNs usually do not forward LAN discovery broadcasts (UDP `7778`).
- The VPN must carry **both TCP `7777` and UDP `7777`**. If the room fills but START GAME stalls, UDP is blocked;
  enable the VPN's relay/direct-UDP option or try another service.
- **PacketRaft / game accelerator VPNs** are not virtual LANs. They route your traffic through a remote server to
  reduce ping or bypass restrictions, but they do not give players a shared LAN or accept inbound connections for
  you. Use port forwarding or a peer-to-peer virtual LAN for co-op.

### Across the internet (different cities)

Direct IP play works across the internet. There is no account, matchmaking or relay; the host only has to make both
ports reach their game. A full walkthrough for the router page, firewalls, CGNAT and WSL2 is in
[PORT_FORWARDING.md](PORT_FORWARDING.md).

1. On the host router, forward **TCP `7777`** and **UDP `7777`** to the host machine's LAN IP. Both protocols are
   required: TCP gets players into the room, and UDP carries inputs after **START GAME**. With only TCP forwarded the
   room fills normally and then stalls when the session begins.
2. Find the host's public IP (a "what is my IP" page, or `curl -s https://api.ipify.org`). Do not use the `ADDRESS`
   shown in the room panel for this: on WSL or a multi-interface PC it can be a private IP.
3. Host: press **F2 -> CREATE ROOM**. Guests in other cities: **F2 -> ENTER ADDRESS**, type the public IP, choose
   **CONNECT**. Once everyone is in the roster, the host chooses **START GAME**.
4. If your ISP uses CGNAT (the WAN address on the router is not the public IP), incoming port forwards will not work.
   Install a mesh VPN such as Tailscale or ZeroTier on both sides, join the same network, and enter the host's mesh IP
   in **ENTER ADDRESS** instead.

**WSL2 fallback:** when Play uses the WSL build, the default WSL2 network is NATed behind Windows, so forwarding a
router port only to Windows does not reach the game inside the WSL distro. Either enable mirrored networking
(`[wsl2]` / `networkingMode=mirrored` in `C:\Users\<you>\.wslconfig`) so WSL shares the Windows network interfaces,
or install the mesh VPN inside the WSL distro. On the Windows Firewall, allow both TCP and UDP `7777`. The native
Windows exe is not NATed by WSL: forward to the Windows LAN IP and allow both ports on the Windows Firewall.

Lockstep needs a stable connection; wired Ethernet or good Wi-Fi is much better than a weak mobile link.

## Saves and versions

- Every player must run the same game version with the same game data and the same mod build. Mixing versions or
  editions can desync or fail to start. **Tested configuration: `Rayman.Origins.v1.0.32504-GOG`** (GOG DRM-free).
  Steam `1.0.32504` and GOG/Steam mixed rooms are not tested here; use the GOG copy on every PC if possible.
- The host's save files are sent to each client for the session and written under that client's own
  `<data>/netplay/` folder, so the client's normal saves are not overwritten. Keep a backup of your saves before
  experimenting anyway.
- If the game starts alone after **START GAME**, check the host's log (`private/build/...` or the terminal running
  `./private/build/rayman`) for connection errors.

## Diagnosing connection problems

Run the game with `USF_NETDBG=1` to print netplay packet traces to stderr:

```sh
USF_NETDBG=1 ./private/build/rayman
```

Leave it unset for normal play. Use `USF_LOG=1` for the more verbose Windows API log if a guest cannot reach the
room at all.

## Status messages

| Message | Meaning |
|---|---|
| `PORT 7777 IN USE` | Another process is already listening on the room port |
| `WAIT FOR SOMEONE TO JOIN` | The host tried to start with only itself in the room |
| `CANNOT SEARCH FOR ROOMS` | The discovery socket could not bind UDP 7778 |
| `INVALID ADDRESS` | The hostname or IP typed in the address field could not be resolved |
| `COULD NOT CONNECT` | The host refused the TCP connection or was unreachable; check the IP and TCP 7777 forwarding |
| `ROOM FULL` | All four slots were filled when this player tried to join |
| `HOST CLOSED THE ROOM` | The host left or the room was cancelled |
| `TYPE AN ADDRESS` | CONNECT was chosen with an empty address field |
| `RESTART FAILED` | The game could not relaunch into the online session |

If the room fills but the session stalls or never starts after **START GAME**, TCP reached the host but UDP `7777`
did not. Forward UDP `7777` as well and check the host firewall.

## Not supported

- Android and macOS
- Matchmaking, automatic NAT traversal or relay servers (internet play needs a direct IP plus host port forwarding, or a virtual LAN/mesh VPN)
- More than four players or multiple local players per PC in one session
- Mixing mods, game versions or game data/editions
