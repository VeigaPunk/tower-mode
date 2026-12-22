# Tower Mode for Claude Code

Tower turns one Claude Code session into a coordinator. It splits a goal into
assignments that do not share files, gives each parallel writer its own Git worktree
and branch, then reads the diffs, merges them one at a time and runs your project's
checks. Swarm sends one wave of subagents over a list of independent, same-shaped tasks.

## Use

```
/tower-mode:tower Port the three API clients to the new HTTP layer
/tower-mode:swarm Summarize each file in docs/ in two sentences
/tower-mode:swarm on
/tower-mode:swarm off
```

You can also ask in your own words, for example "use tower to split this work".

## Install

```
/plugin marketplace add VeigaPunk/ds4cc-marketplace
/plugin install tower-mode@ds4cc
```

## What it does on your machine

The plugin is two Markdown skills. It has no hooks, scripts, servers or network access,
and collects no data. Following the skills, Claude:

- starts subagents, which use your normal Claude usage; large waves use more;
- creates worktrees under `.claude/worktrees/` and branches named `tower/…` in your
  repository, and adds that folder to `.git/info/exclude`;
- removes a worktree only when it is merged and clean, and never with `--force`.

Your permission settings still apply to every command.

## Credit

Adapted from the Tower and Swarm features of
[Kimi Code CLI](https://github.com/MoonshotAI/kimi-code) by Moonshot AI (MIT). It
contains no Kimi source code and is not affiliated with Moonshot AI. See [NOTICE](NOTICE).
The original edition for OMP is in the
[tower-mode repository](https://github.com/VeigaPunk/tower-mode).

MIT © 2026 VeigaPunk
