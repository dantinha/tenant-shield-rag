#!/usr/bin/env bash
set -euo pipefail

SUPABASE_CLI_VERSION="3.8.0"
GITLEAKS_VERSION="8.30.1"
LOCAL_BIN="$HOME/.local/bin"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p "$LOCAL_BIN"

# Strip non-interactive early-return guard in ~/.bashrc so BASH_ENV exports PATH
touch "$HOME/.bashrc"
sed -i '/case \$- in/,/esac/d' "$HOME/.bashrc" 2>/dev/null || true
grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.bashrc" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
export PATH="$LOCAL_BIN:$PATH"

arch="$(uname -m)"
case "$arch" in
  x86_64|amd64)
    sb_arch="amd64"
    gl_arch="x64"
    ;;
  aarch64|arm64)
    sb_arch="arm64"
    gl_arch="arm64"
    ;;
  *)
    echo "Unsupported CPU architecture: $arch" >&2
    exit 1
    ;;
esac

# 1. PostgreSQL 16 client tools (psql, pg_isready, pg_dump)
if ! command -v psql >/dev/null 2>&1; then
  sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends postgresql-client
fi

# 2. Supabase CLI for local Postgres 16 + pgvector + RLS migrations
if ! command -v supabase >/dev/null 2>&1; then
  tmp_dir="$(mktemp -d)"
  curl -fsSL "https://github.com/supabase/cli/releases/download/v${SUPABASE_CLI_VERSION}/supabase_${SUPABASE_CLI_VERSION}_linux_${sb_arch}.tar.gz" \
    | tar -xz -C "$tmp_dir"
  sb_bin="$(find "$tmp_dir" -type f -name supabase | head -n 1)"
  test -n "$sb_bin"
  install -m 0755 "$sb_bin" "$LOCAL_BIN/supabase"
  rm -rf "$tmp_dir"
fi

# 3. Gitleaks for secret-scanning guard & CI quality gate
if ! command -v gitleaks >/dev/null 2>&1; then
  tmp_dir="$(mktemp -d)"
  curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_linux_${gl_arch}.tar.gz" \
    | tar -xz -C "$tmp_dir"
  gl_bin="$(find "$tmp_dir" -type f -name gitleaks | head -n 1)"
  test -n "$gl_bin"
  install -m 0755 "$gl_bin" "$LOCAL_BIN/gitleaks"
  rm -rf "$tmp_dir"
fi

# 4. Install Node/TypeScript project dependencies once package.json exists
if [ -f "$REPO_DIR/pnpm-lock.yaml" ]; then
  (cd "$REPO_DIR" && pnpm install --frozen-lockfile)
elif [ -f "$REPO_DIR/package-lock.json" ]; then
  (cd "$REPO_DIR" && npm ci --no-audit --no-fund)
elif [ -f "$REPO_DIR/yarn.lock" ]; then
  (cd "$REPO_DIR" && yarn install --frozen-lockfile)
elif [ -f "$REPO_DIR/package.json" ]; then
  (cd "$REPO_DIR" && npm install --no-audit --no-fund)
fi
