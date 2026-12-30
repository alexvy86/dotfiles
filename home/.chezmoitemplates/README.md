# .chezmoitemplates

Chezmoi templates shared across platforms.

## AGENTS.md

Canonical, cross-agent instructions. It is the single source of truth included by
each agent's native user-level file: `~/.claude/CLAUDE.md` (Claude Code) and
`~/.copilot/copilot-instructions.md` (Copilot CLI). Edit this file to change
guidance for every agent at once.

## skills/

Shared templates for AI skills, organized per skill folder to mirror
`~/.copilot/skills` and `~/.claude/skills`.

## claude-settings.json

The Claude Code settings I want in every machine. `home/dot_claude/modify_settings.json` merges them into
`~/.claude/settings.json` and keeps any other settings already there, so `chezmoi diff` doesn't show those.

## my-cheatsheets.cheat

[Navi](https://github.com/denisidoro/navi) cheatsheets.

### git: Disable lock-verification for Git LFS

```bash
git config lfs.locksverify false
```

GitHub and GitLab store forks together with the parent repository to minimize duplicate files.
For Git LFS, this means usage (bandwidth and storage) is billed to the **parent repository's owner**, not the fork owner.
As a result, you may be unable to push LFS objects from a fork even when the fork is read/write.

Additionally, LFS objects are pushed before Git objects, so the forge can't yet confirm the push is tied to a PR branch
with "allow edits by maintainers" enabled — which creates a billing ambiguity that GitHub has not yet resolved.

Disabling lock verification sidesteps the push failure. References:

- <https://github.com/git-lfs/git-lfs/issues/5001#issuecomment-1122998809>
- <https://github.com/cli/cli/discussions/8794#discussioncomment-8695076>
