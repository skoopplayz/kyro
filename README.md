# Kyro

A black, minimal Ottaplay cloud gaming catalog for the web.
Kyro loads the Ottaplay game list, makes a new Ottaplay account for each launch, and opens the game stream in the browser.
It runs a 20 minute timer for each session and cleans up the session when you exit or when time runs out.

Tor is used only for account signup, so each new account gets a fresh exit IP.
A small temporary mail API (`malq`) supplies the email address and the verification code for each signup.
The game stream and game API calls stay direct and never use Tor.

Based on Kyro-Cloud by algebra2day (https://github.com/algebra2day/Kyro-Cloud).

## Feature list

- Clean black games catalog with search
- Game list caching so it loads faster
- Launch cloud gaming sessions (one fresh Ottaplay account per launch)
- Stream games through WebRTC
- Control games from the browser (mouse and keyboard)
- Change streaming quality (Speed, Standard, High, Very-High, Top)
- 20 minute session timer with automatic clean up of old sessions
- REST API for managing sessions
- Works on a Linux VPS or container host

## Login configuration

Kyro builds the Ottaplay login/signup flow inside the server during each launch.
The Ottaplay endpoints and settings are in `server.js`:

| Setting | Default | Purpose |
| --- | --- | --- |
| `LOGIN_URL` | `https://www.ottaplay.com/login?...` | Ottaplay login page used for signup |
| `OTTAPLAY` | `https://www.ottaplay.com` | Ottaplay site and API base |
| `OTTA_MAIL_HOST` | `http://127.0.0.1:4400` | Temporary mail API for the signup email and code |
| `OTTA_TOR_SOCKS` | `socks5://127.0.0.1:9050` | Tor SOCKS proxy for signup only |
| `OTTA_TOR_CONTROL_PORT` | `9051` | Tor control port for new exit IP |
| `OTTA_TOR_COOKIE` | `/var/lib/tor/otta_control_auth_cookie` | Tor control cookie file |
| `OTTA_CHROME` | Playwright Chromium | Path to the Chromium or Chrome binary |

## Project structure

```
kyro/
├── server.js         # Node server: static files, account signup, sessions, signaling relay
├── public/
│   ├── launcher.html # Games catalog page
│   ├── launcher.css  # Styles
│   └── launcher.js   # Game list, launch flow, WebRTC stream, input, quality
├── package.json
├── Dockerfile        # Container image for Render, Fly.io, etc.
├── render.yaml       # Render blueprint
├── fly.toml          # Fly.io config
├── Caddyfile         # Reverse proxy template for HTTPS
├── install.sh        # One-command installer for Ubuntu/Debian
├── setup-tor.sh      # Installs Tor and adds the settings from torrc
├── setup-mail.sh     # Installs Bun, malq and starts kyro-mail.service
├── torrc
├── malq.patch
└── README.md
```

## Run on a Linux VPS (recommended for full features)

Requirements: Ubuntu 22.04+ or Debian 12+, Node.js 18+, root access, and internet access.

```bash
git clone https://github.com/skoopplayz/kyro.git /opt/kyro
cd /opt/kyro
KYRO_DOMAIN=launcher.example.com bash install.sh
```

Point the DNS A record for the domain at the VPS IP before running the command.
Caddy then gets a free HTTPS certificate.
When the script finishes, open:

```text
https://launcher.example.com/
```

The page is also at `/kyro/launcher.html`.

Without a domain:

```bash
bash install.sh
```

Then open `http://127.0.0.1:3012/` on the server.

## Run locally

```bash
npm install
npx playwright-core install chromium
node server.js
```

Open `http://127.0.0.1:3012/`.
The signup flow needs Tor (port 9050/9051) and the temporary mail API on port 4400.
On the VPS, `setup-tor.sh` and `setup-mail.sh` set both up.

## Hosting options

| Platform | Works? | Notes |
| --- | --- | --- |
| Linux VPS (Hetzner, DigitalOcean, OVH) + Caddy | Best | `install.sh` sets up Node, Tor, mail API, systemd and HTTPS. |
| Fly.io (Docker) | Good | Uses `fly.toml`. Keep one machine running. |
| Render (Docker) | Good | Uses `render.yaml`. Use the Standard plan or higher. |
| Railway (Docker) | Good | Detects the `Dockerfile`. |
| Vercel / Netlify / Cloudflare Pages | No | No long-running Node process, Tor or WebSocket relay. |

The container image runs Tor and the mail API inside one container.
Port 3012 must be the public HTTP port.
WebSocket upgrades for `/otta/v1/signal/*` must be forwarded.

## Settings

| Variable | Default | Purpose |
| --- | --- | --- |
| `OTTA_PORT` | `3012` | Port of the Node server |
| `OTTA_HOST` | `127.0.0.1` | Listen address |
| `OTTA_MAIL_HOST` | `http://127.0.0.1:4400` | Temporary mail API |
| `OTTA_CHROME` | Playwright Chromium | Path to the Chromium or Chrome binary |
| `OTTA_QUALITY` | `7` | Default stream quality: `6` Speed, `7` Standard, `8` High, `9` Very-High, `10` Top |
| `OTTA_TOR_SOCKS` | `socks5://127.0.0.1:9050` | Tor SOCKS proxy for signup |
| `OTTA_TOR_CONTROL_PORT` | `9051` | Tor control port |
| `OTTA_TOR_COOKIE` | `/var/lib/tor/otta_control_auth_cookie` | Tor control cookie file |
| `KYRO_DOMAIN` | empty | Domain used by `install.sh` for Caddy and HTTPS |

`KYRO_PORT`, `KYRO_HOST`, `KYRO_MAIL_HOST` and `KYRO_CHROME` are also accepted.

## API endpoints

| Endpoint | Description |
| --- | --- |
| `GET /otta/v1/health` | Check if the server is running |
| `GET /otta/v1/games` | Get the game list |
| `POST /otta/v1/createSession` | Create a session (new account for the game) |
| `POST /otta/v1/startGame` | Start a game |
| `POST /otta/v1/pingSession` | Keep a session alive |
| `POST /otta/v1/setQuality` | Change stream quality |
| `POST /otta/v1/quitSession` | End a session |
| `WS /otta/v1/signal/:id` | WebRTC signaling |

## Notes

- Stream quality defaults to Standard (`7`). Speed (`6`) uses less bandwidth. Higher levels are refused by Ottaplay for new accounts.
- The stream uses WebRTC directly between the browser and the Ottaplay game server. Never route it through Tor.
- The 20 minute timer starts when the stream opens.
- `games-cache.json` is created on first run. Do not commit it.
- The server relays the browser WebSocket to the Ottaplay signaling server at `/otta/v1/signal/:id`.
