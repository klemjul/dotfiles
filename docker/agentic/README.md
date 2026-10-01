# opencode Agent Development Environment

A Docker image for running the [opencode](https://opencode.ai) agent locally with a pre-configured shell, dotfiles, and global agent skills.

## Building

```sh
docker build -t opencode-agent-dev .
```

## Environment variables

| Variable           | Description                      |
| ------------------ | -------------------------------- |
| `OPENCODE_API_KEY` | API key used by the opencode CLI |

## Build arguments

| Argument       | Default     | Description                                 |
| -------------- | ----------- | ------------------------------------------- |
| `USERNAME`     | `developer` | Non-root user created in the container      |
| `UID`          | `10001`     | User ID for the non-root user               |
| `GID`          | `10001`     | Group ID for the non-root user              |
| `DOTFILES_REF` | `master`    | Git ref to checkout from `klemjul/dotfiles` |

Example with a pinned dotfiles commit:

```sh
docker build --build-arg DOTFILES_REF=abc1234 -t opencode-agent-dev .
```

## Running

### Compose sandbox with persistent agent logins

Claude/Codex state lives in `~/.agent-sandbox`, separate from your personal configuration.

Initialize once (safe to rerun):

```sh
mkdir -p "$HOME/.agent-sandbox/codex" "$HOME/.agent-sandbox/claude"
chmod 700 "$HOME/.agent-sandbox" "$HOME/.agent-sandbox/codex" "$HOME/.agent-sandbox/claude"

[ -f "$HOME/.agent-sandbox/claude.json" ] ||
  printf '{}\n' > "$HOME/.agent-sandbox/claude.json"
```

**Docker Desktop (recommended):** add the bind-mounted host paths under
**Settings → Resources → File sharing**, then click **Apply & restart**:

Paths under your home directory are usually shared by default, but listing them explicitly avoids `mounts denied` / `path is not shared` errors when Compose starts.

For normal use, mount the project you want to work on:

```sh
PROJECT_DIR=/absolute/path/to/project docker compose run --rm agent
```

> **Linux users:** append `--add-host=host.docker.internal:host-gateway` to `docker run` commands so the container can reach services on the host (e.g., Ollama). This is automatic on macOS and Windows Docker Desktop.

### Interactive TUI on the current directory

https://opencode.ai/docs/fr/tui/

```sh
docker run -it --rm \
  -e OPENCODE_API_KEY="$OPENCODE_API_KEY" \
  -v "$(pwd):/workspace" \
  -w /workspace \
  opencode-agent-dev \
  opencode
```

### Start a shell

```sh
docker run -it --rm \
  -v "$(pwd):/workspace" \
  -w /workspace \
  opencode-agent-dev
```

### opencode web

https://opencode.ai/docs/web/

The image exposes port `4096` for the opencode web interface:

```sh
docker run -d \
  --name opencode-agent-dev \
  -p 4096:4096 \
  -e OPENCODE_API_KEY="$OPENCODE_API_KEY" \
  -e OPENCODE_SERVER_PASSWORD="$OPENCODE_SERVER_PASSWORD" \
  -v "$(pwd):/workspace" \
  -w /workspace \
  opencode-agent-dev \
  opencode web --hostname 0.0.0.0
```

### Attach TUI to the web server

https://opencode.ai/docs/web/#attacher-un-terminal

```sh
docker exec -it opencode-agent-dev sh -c 'opencode attach localhost:4096'
```

## Ollama support

Ollama is pre-configured in `opencode.json` to reach the host at `http://host.docker.internal:11434`. To use it:

1. **Expose Ollama on the host** so it accepts connections from Docker. By default Ollama binds to `127.0.0.1` only.

2. **Run opencode with an Ollama model:**
   ```sh
   docker run -it --rm \
     -v "$(pwd):/workspace" \
     -w /workspace \
     opencode-agent-dev \
     opencode --model ollama/qwen3-coder:30b
   ```
