export DOTFILES_HOME="$HOME/.dotfiles"
if [[ "$(uname)" == "Darwin" ]]; then
  export APPLE_SSH_ADD_BEHAVIOR="macos"
fi
# ===== OH MY ZSH =====
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="robbyrussell"

CASE_SENSITIVE="true"

plugins=(git zsh-autosuggestions)

source $ZSH/oh-my-zsh.sh

export EDITOR='code -w'

# ===== ALIAS =====
alias tf='terraform'

_agent-compose() {
  local project_id
  project_id=$(printf '%s' "$PWD" | shasum | cut -c1-12)

  PROJECT_DIR="$PWD" docker compose \
    -f "$HOME/.dotfiles/docker/agentic/compose.yaml" \
    -p "agent-$project_id" \
    "$@"
}

agent-dev() (
  trap '_agent-compose down' EXIT
  _agent-compose run --rm agent "$@"
)

agent-dev-monorepo() (
  trap '_agent-compose down' EXIT
  local -a args=() dirs=(node_modules)
  local p v project_id mount_id

  project_id=$(printf '%s' "$PWD" | shasum | cut -c1-12)

  # (N) allows apps/ or packages/ to be absent in zsh.
  for p in apps/*/(N) packages/*/(N); do
    [[ -f "${p}package.json" ]] &&
      dirs+=("${p%/}/node_modules")
  done

  ## cache node_modules volumes
  for p in "${dirs[@]}"; do
    mount_id=$(printf '%s' "$p" | shasum | cut -c1-12)
    v="agent-${project_id}-nm-${mount_id}"
    args+=(-v "$v:/workspace/$p")

    if ! docker volume inspect "$v" >/dev/null 2>&1; then
      docker run --rm \
          --user root \
          --cap-drop ALL --cap-add CHOWN \
          --security-opt no-new-privileges:true \
          --network none \
          --entrypoint chown \
          -v "$v:/d" \
          opencode-agent-dev developer:developer /d || exit
    fi
  done
  _agent-compose run --rm "${args[@]}" agent "$@"
)

