#!/usr/bin/env bash
set -euo pipefail

MIRRORS=(
  "https://ghfast.top/"
  "https://ghproxy.net/"
  "https://githubproxy.cc/"
  "https://mirror.ghproxy.com/"
)
TIMEOUT=10

probe() {
  echo "=== GitHub Connectivity Probe ==="
  echo ""

  printf "%-40s " "Direct (github.com)..."
  code=$(curl -s --max-time "$TIMEOUT" https://github.com -o /dev/null -w "%{http_code}" 2>/dev/null || echo "000")
  if [ "$code" = "200" ]; then
    echo "✅ OK ($code)"
  else
    echo "❌ FAIL ($code)"
  fi

  echo ""
  echo "Mirrors:"
  for mirror in "${MIRRORS[@]}"; do
    printf "%-40s " "  $mirror..."
    code=$(curl -s --max-time "$TIMEOUT" "${mirror}" -o /dev/null -w "%{http_code}" 2>/dev/null || echo "000")
    if [ "$code" = "200" ] || [ "$code" = "301" ] || [ "$code" = "302" ]; then
      echo "✅ OK ($code)"
    else
      echo "❌ FAIL ($code)"
    fi
  done
  echo ""
  echo "=== Done ==="
}

find_mirror() {
  for mirror in "${MIRRORS[@]}"; do
    code=$(curl -s --max-time "$TIMEOUT" "${mirror}" -o /dev/null -w "%{http_code}" 2>/dev/null || echo "000")
    if [ "$code" = "200" ] || [ "$code" = "301" ] || [ "$code" = "302" ]; then
      echo "$mirror"
      return 0
    fi
  done
  return 1
}

clone() {
  local repo_url="$1"
  local target="${2:-.}"
  local mirror_prefix=""

  direct=$(curl -s --max-time "$TIMEOUT" https://github.com -o /dev/null -w "%{http_code}" 2>/dev/null || echo "000")

  if [ "$direct" != "200" ]; then
    echo "Direct GitHub access unavailable, searching for working mirror..."
    mirror_prefix=$(find_mirror) || {
      echo "ERROR: No working mirror found. Check your network or proxy."
      exit 1
    }
    echo "Using mirror: $mirror_prefix"
  fi

  echo "Shallow cloning..."
  if ! git clone --depth 1 "${mirror_prefix}${repo_url}" "$target"; then
    echo "Shallow clone failed. Trying tarball download..."
    local owner repo branch
    owner=$(echo "$repo_url" | sed -n 's|.*github\.com/\([^/]*\)/.*|\1|p')
    repo=$(echo "$repo_url" | sed -n 's|.*github\.com/[^/]*/\([^/.]*\).*|\1|p')

    for branch in main master; do
      local tarball_url="${mirror_prefix}https://github.com/${owner}/${repo}/archive/refs/heads/${branch}.tar.gz"
      echo "Trying branch: $branch ..."
      if curl -L --connect-timeout 30 --fail -o /tmp/_ghclone_tmp.tar.gz "$tarball_url" 2>/dev/null; then
        mkdir -p "$target"
        tar xzf /tmp/_ghclone_tmp.tar.gz -C "$target" --strip-components=1
        rm -f /tmp/_ghclone_tmp.tar.gz
        (cd "$target" && git init && git add -A && git commit -m "Initial from ${owner}/${repo} ${branch}")
        (cd "$target" && git remote add origin "$repo_url")
        echo ""
        echo "✅ Clone complete (via tarball, no git history): $target"
        return 0
      fi
    done
    echo "ERROR: All clone methods failed."
    exit 1
  fi

  echo "Fetching full history..."
  (cd "$target" && git fetch --unshallow 2>/dev/null || true)

  if [ -n "$mirror_prefix" ]; then
    echo "Restoring original remote URL..."
    (cd "$target" && git remote set-url origin "$repo_url")
  fi

  echo ""
  echo "✅ Clone complete: $target"
  (cd "$target" && git log --oneline -3 && echo "" && git remote -v)
}

case "${1:-help}" in
  probe)
    probe
    ;;
  clone)
    if [ -z "${2:-}" ]; then
      echo "Usage: ghclone.sh clone <github-url> [target-dir]"
      exit 1
    fi
    clone "$2" "${3:-.}"
    ;;
  *)
    echo "GitHub Clone with Mirror Acceleration"
    echo ""
    echo "Usage:"
    echo "  ghclone.sh probe              Test GitHub & mirror connectivity"
    echo "  ghclone.sh clone <url> [dir]   Clone repo with auto mirror detection"
    echo ""
    echo "Examples:"
    echo "  ghclone.sh probe"
    echo "  ghclone.sh clone https://github.com/user/repo.git ./my-repo"
    ;;
esac
