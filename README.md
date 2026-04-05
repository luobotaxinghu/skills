# Skills

Reusable AI agent skills for [skills.sh](https://skills.sh) ecosystem.

## Available Skills

### github-clone

Clone or download GitHub repositories with **automatic mirror acceleration** for unreliable networks (especially in China).

**Features:**
- Auto-detect network connectivity and find working mirrors
- Three-tier fallback: mirror git clone → tarball download → direct clone
- Error recovery table for common failures (HTTP/2, timeout, RPC, lock files)
- Helper script `ghclone.sh` for one-command clone with mirror detection

**Install:**

```bash
npx skills add luobotaxinghu/skills@github-clone
```

**Standalone script usage:**

```bash
# Test connectivity
bash github-clone/scripts/ghclone.sh probe

# Clone with auto mirror
bash github-clone/scripts/ghclone.sh clone https://github.com/user/repo.git ./target
```

## Supported Agents

- [Claude Code](https://code.claude.com/) (`.claude/skills/`)
- [Codex](https://openai.com/codex) (`.codex/skills/`)
- [Cursor](https://cursor.com/) (`.cursor/skills/`)

## License

MIT
