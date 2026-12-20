# Playing online co-op

The online menu is opened with **F2** in game. While it is open the game does not receive gameplay input.

## Host a room

1. Run `./private/build/rayman` on the PC that will host.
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
| `7777` | TCP | Room lobby and session control; also the direct-connect address |
| `7778` | UDP | Broadcast beacon that lets other PCs discover rooms |

On the host firewall, allow inbound TCP `7777` and UDP `7778`. Guest PCs only need outbound access to the host.

- **Same network:** discovery should work automatically. Some guest Wi-Fi networks block broadcast or client-to-client
  traffic; in that case use **ENTER ADDRESS** with the host's LAN IP, which bypasses discovery.
- **Across the internet:** there is no matchmaking or relay. You can try **ENTER ADDRESS** with the host's public
  address and forward TCP `7777` on the host router; both sides should have low latency and a stable connection.
  The input transport uses UDP for gameplay packets and falls back to TCP for control.

## Saves and versions

- Every player must run the same game version with the same game data. Mixing versions can desync or fail to start.
- The online start state comes from the host's session start; the upstream implementation uses a copy of the host's
  saves. Keep a backup of your own saves before experimenting.
- The mod does not transfer save files between players.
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
| `COULD NOT CONNECT` | The host refused the TCP connection or was unreachable |
| `ROOM FULL` | All four slots were filled when this player tried to join |
| `HOST CLOSED THE ROOM` | The host left or the room was cancelled |
| `TYPE AN ADDRESS` | CONNECT was chosen with an empty address field |
| `RESTART FAILED` | The game could not relaunch into the online session |

## Not supported

- Android (the re-exec/session flow and this menu are Linux/WSL PC only)
- Matchmaking, lobbies over the internet without sharing an address, or relays
- More than four players or multiple local players per PC in one session
- Mixing mods or game versions
