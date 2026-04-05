---
name: github-clone
description: >-
  Clone or download GitHub repositories with automatic mirror acceleration for
  unreliable networks (especially in China). Use when the user asks to clone a
  GitHub repo, download GitHub source code, or encounters git clone errors like
  HTTP/2 stream failures, connection timeouts, or RPC failures.
---

# GitHub Clone with Mirror Acceleration

## When to Use

- User asks to `git clone` a GitHub repository
- Clone fails with HTTP/2, timeout, or RPC errors
- User is on a network where GitHub is slow or blocked

## Workflow

### Step 1: Probe Network & Pick Strategy

Run the helper script to test connectivity and find a working mirror:

```bash
bash "$(dirname "$(readlink -f "$0" 2>/dev/null || echo "$0")")/scripts/ghclone.sh" probe
```

Or if you know the script location:

```bash
bash <SKILL_DIR>/github-clone/scripts/ghclone.sh probe
```

The script tests direct GitHub access and known mirrors, then reports which are reachable.

### Step 2: Clone

Based on probe results, use one of these strategies (in priority order):

**Strategy A — Mirror git clone (preferred, preserves full history)**

```bash
# Shallow clone via mirror
git clone --depth 1 <MIRROR_PREFIX>https://github.com/<owner>/<repo>.git <target>

# Fetch full history (also via mirror)
cd <target>
git fetch --unshallow

# Restore original remote URL
git remote set-url origin https://github.com/<owner>/<repo>.git
```

**Strategy B — Tarball download (fallback, no git history)**

Use when all git clone attempts fail but HTTP file downloads work:

```bash
curl -L --connect-timeout 30 -o /tmp/repo.tar.gz \
  <MIRROR_PREFIX>https://github.com/<owner>/<repo>/archive/refs/heads/<branch>.tar.gz

mkdir -p <target>
tar xzf /tmp/repo.tar.gz -C <target> --strip-components=1
rm /tmp/repo.tar.gz

# Initialize local git
cd <target>
git init && git add -A && git commit -m "Initial from <owner>/<repo> <branch>"
git remote add origin https://github.com/<owner>/<repo>.git
```

**Strategy C — Direct clone (good network)**

```bash
git clone https://github.com/<owner>/<repo>.git <target>
```

### Step 3: Verify

```bash
cd <target> && git log --oneline -3 && git remote -v
```

Confirm remote URL points to the original GitHub URL (not mirror).

## Known Mirrors

| Mirror | Prefix | Best For |
|--------|--------|----------|
| ghfast.top | `https://ghfast.top/` | git clone, tarball |
| ghproxy.net | `https://ghproxy.net/` | tarball download |
| githubproxy.cc | `https://githubproxy.cc/` | git clone, tarball |

Mirrors change frequently. Always probe before using.

## Error Recovery

| Error | Fix |
|-------|-----|
| `curl 92 HTTP/2 stream not closed cleanly` | Use mirror (Strategy A) or set `git config --global http.version HTTP/1.1` |
| `Failed to connect / Operation timed out` | Must use mirror or proxy |
| `Empty reply from server` | Must use mirror or proxy |
| `.git/shallow.lock: File exists` | `rm -f .git/shallow.lock` then retry |
| `RPC failed` | Increase buffer: `git config --global http.postBuffer 524288000` |

Always clean up temporary git config changes after cloning:

```bash
git config --global --unset http.version 2>/dev/null
git config --global --unset http.postBuffer 2>/dev/null
```

## Important

- **Always restore remote URL** after mirror clone — otherwise push will fail.
- **Prefer shallow clone + unshallow** over full clone to reduce transfer size.
- **Tarball loses git history** — only use as last resort. Note this in commit message.
- When user provides a GitHub URL, extract `<owner>`, `<repo>`, and `<branch>` (default `main` or `master`) automatically.
