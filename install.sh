#!/usr/bin/env sh
# Installs Lune and Selene. Uses Aftman (pinned versions) if available,
# otherwise falls back to cargo.
set -e
cd "$(dirname "$0")/.."
if command -v aftman >/dev/null 2>&1; then
	aftman install
elif command -v cargo >/dev/null 2>&1; then
	cargo install lune
	cargo install selene
else
	echo "Install Aftman (https://github.com/LPGhatguy/aftman) or Rust/cargo first." >&2
	exit 1
fi
echo "lune: $(lune --version 2>/dev/null || echo missing)"
echo "selene: $(selene --version 2>/dev/null || echo missing)"
