# CCCodroid Cloud (experimental)

This runs the **original CCCodroid web interface and gateway** in a private GitHub Codespace. It is an experimental Linux adaptation, not a public multi-user hosting service.

## Start

1. Open this repository on GitHub.
2. Choose **Code → Codespaces → Create codespace on main**.
3. Wait for the container setup to finish. The startup hook installs the official Claude Code CLI and starts the gateway plus a private reverse proxy.
4. Open the forwarded port named **CCCodroid Web** (port 8080). Keep its visibility set to **Private**.

The proxy rewrites the forwarded request origin to the loopback origin expected by CCCodroid. It also performs the first-page token exchange server-side, so the gateway token is not placed in the browser URL.

## Provider sign-in

The UI retains CCCodroid's provider selector. Claude account sign-in and third-party providers still require their own account, authentication and applicable usage quota. Codespaces does not provide free model tokens. Do not paste API keys into source files or commit them.

## Data and limits

- The Codespace stores settings, credentials, sessions and workspace files in its home directory.
- Stop the Codespace when finished. GitHub Codespaces has plan-dependent included usage and storage limits; this is not guaranteed to run continuously for free.
- Keep port 8080 **Private**. Do not change it to Public: the gateway can run shell commands and edit files.
- This is a first cloud-runtime port. Some Android-only tools (Shizuku, APK/device integrations, Termux toolchain modules) are not available in Linux.
- The gateway's original access checks remain enabled. The proxy is the only public-facing listener, and the Codespaces private-port authentication is an additional access layer.

## Troubleshooting

- Gateway log: `~/.cccodroid/gateway-cloud.log`
- Proxy log: `~/.cccodroid/proxy-cloud.log`
- Restart both by running `bash cloud/start.sh` in the Codespaces terminal.
