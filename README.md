# tower-mode

`tower` is a port of two features of
**[Kimi Code CLI](https://github.com/MoonshotAI/kimi-code)** by Moonshot AI:
its experimental Tower mode and its Swarm feature, meshed into one skill
bundle. It was adapted from the Kimi Code CLI substrate to run on the
[OMP](https://github.com/can1357/oh-my-pi) substrate, and it is compatible with
the [Godspeed directive](https://github.com/VeigaPunk/godspeed-directive).

One coordinator plans the work, hands each worker a disjoint set of files in
its own git worktree, then integrates the results and verifies them. The
sub-skill `swarm` covers large batches of independent, same-shaped tasks sent
out in one wave.

This repo shares the bundle exactly as the author runs it: two Markdown files,
`tower/SKILL.md` and `tower/swarm/SKILL.md`, plus a small installer.

## Claude Code

Claude Code has its own edition in [`plugin/`](plugin/), written for its subagents and plain
`git worktree`, with none of the OMP or UFO parts:

```
/plugin marketplace add VeigaPunk/ds4cc-marketplace
/plugin install tower-mode@ds4cc
```

Then use `/tower-mode:tower <goal>` or `/tower-mode:swarm <task>`. The rest of this page is about
the OMP bundle in `tower/`.

## Provenance and credit

All credit for the original design goes to **Kimi Code CLI** by Moonshot AI:
<https://github.com/MoonshotAI/kimi-code> (MIT). This bundle meshes two of its
features:

- **Tower** (experimental in Kimi Code CLI): one coordinator, one branch and
  git worktree per mission, workers in parallel. See Kimi's
  [Tower guide](https://github.com/MoonshotAI/kimi-code/blob/main/docs/en/guides/tower.md).
- **Swarm**: the `AgentSwarm` tool and `/swarm` mode, which launch many
  subagents from one item template.

In Kimi Code CLI these are built-in runtime features: Kimi creates the mission
branches and worktrees, runs the workers and reviewers, gates merges and keeps
state in `.tower/`. This port restates both as a plain skill and rewires every
step onto OMP. No Kimi source code is included. See [NOTICE](NOTICE).

## Wired for OMP

This is the port as the author runs it on the OMP substrate,
[oh-my-pi](https://github.com/can1357/oh-my-pi) (built by
[Stencil Labs](https://stencil.so), <https://omp.sh>), where it works
flawlessly as wired. OMP has no Tower runtime, so every Kimi runtime feature is
mapped onto an OMP primitive and the skill tells the coordinator which one to
use.

| Kimi Code CLI (built in) | Tower on OMP (this skill) |
| --- | --- |
| `/tower on` or `/tower <base-branch>` turns on an experimental mode | `/skill:tower <goal>` loads the skill; there is no mode to switch on |
| Kimi creates a branch and worktree per mission | `omp worktree add -C REPO -b BRANCH PATH [COMMIT]`, one per writer, each worker runs with its cwd in its own tree |
| Tower workers run in the background | Workers are OMP `task` agents. They are not worktree-isolated by default, so the skill requires a real worktree for every concurrent writer |
| `AgentSwarm` launches one subagent per item from a `{{item}}` template | A swarm wave is one batched `task` call (`{context, tasks[]}`) |
| `AgentSwarm` ramps launches: 5 at once, then one every 700 ms | Not ported. The OMP harness queues lanes beyond its own concurrency limit |
| Worker model from `[secondary_model]`; `AgentSwarm` takes a `model` per call | The operator's `m_*` role aliases in global OMP config. Never a per-lane or per-task model |
| Independent reviewers and merge checks before Kimi merges | The coordinator integrates and verifies. One coordinator, no second judge |
| `/tower teardown` removes eligible worktrees | `omp worktree list`, then `omp worktree clear --dry-run`; remove one settled worktree by its own path. Never `omp worktree clear --all` |
| `/swarm on\|off\|<task>`; this sub-skill is `/tower.swarm` in Kimi | `/skill:tower swarm on\|off\|<task>`; the toggle lasts for the conversation only |
| Kimi discovers nested sub-skills | OMP does not, so `tower` reads `swarm/SKILL.md` explicitly before any wave |

Where each row comes from:

- Kimi side: `docs/en/guides/tower.md`, `docs/en/reference/slash-commands.md`,
  `docs/en/reference/tools.md`, `docs/en/configuration/env-vars.md` and
  `packages/agent-core-v2/src/features/swarm/session/agentRunBatch.ts` (the
  5-launch, 700 ms ramp) in the Kimi Code CLI repo. Dotted sub-skill commands
  are in its `apps/kimi-code/CHANGELOG.md` (PR #651).
- OMP side: the two skill files here, `omp worktree --help`, and OMP's
  `docs/skills.md` (skills are found one level under `skills/`, not
  recursively).

A note on invocation. The skill text writes the OMP form as
`/tower swarm on|off|<task>`. OMP registers skills as `/skill:<name>`, so you
type `/skill:tower swarm on`.

## Install for OMP

```sh
d="${XDG_DATA_HOME:-$HOME/.local/share}/tower-mode"
if [ -d "$d/.git" ]; then git -C "$d" pull -q --ff-only; else git clone -q --depth 1 https://github.com/VeigaPunk/tower-mode "$d"; fi && sh "$d/install.sh" omp
```

The clone stays in `~/.local/share/tower-mode`, so pasting the lines again
updates it. The installer writes two skill files:

```
~/.agents/skills/tower/SKILL.md
~/.agents/skills/tower/swarm/SKILL.md
```

It also keeps a receipt of what it installed in
`~/.local/state/tower-mode/receipt` (under `$XDG_STATE_HOME` if you set it).

It prints `created`, `updated` or `unchanged` for each file. `updated` means an
older release that you had not edited was replaced. A file that is not the
installer's, or that you edited, is never touched: it prints
`skipped PATH (differs, left untouched)` on stderr and exits 1. Move that file
away yourself if you want the new one. There are no backups.

```sh
sh "$d/install.sh" --check omp                # compare, write nothing
sh "$d/install.sh" --dry-run omp              # show what would change
sh "$d/install.sh" --uninstall omp            # remove what it installed
```

Exit codes: 0 done, 1 something was skipped or `--check` found a difference,
64 wrong arguments, 75 another run is in progress.

OMP reads `~/.agents/skills` by default through its `agents` skill provider
(setting `skills.enableAgentsUser`, default `true`). A same-named `tower` skill
in OMP's native directories (`~/.omp/agent/skills` or `<project>/.omp/skills`)
outranks it. If you turned the `agents` source off, install into OMP's own
skills directory instead:

```sh
sh "$d/install.sh" omp --skills-dir ~/.omp/agent/skills
```

Use it in a new OMP session:

```
/skill:tower <goal>
/skill:tower swarm on
/skill:tower swarm off
/skill:tower swarm <task>
```

To uninstall, run `install.sh --uninstall` with the same target you installed
with, then delete the clone. Files you edited or added stay.

## How the author uses it

- The bundle lives in `~/.agents/skills/tower/`, which OMP loads by default.
- A session starts with `/skill:tower <goal>`. The coordinator plans, creates
  one worktree per writer with `omp worktree add`, and dispatches through the
  `task` tool.
- Worker models come only from the `m_*` role aliases in the global OMP
  config. Tasks never name a model.
- Every dispatched worker gets the Godspeed posture from a `task` hook (see
  Companion below).
- Cleanup is `omp worktree list` and `omp worktree clear --dry-run` first, then
  removing finished worktrees one by one.

## What is not in this repo

The skill text also refers to tools from the author's separate UFO toolkit,
which is not published here:

- `scripts/ufo-swarm-wave.mjs`: the wave validator that checks a swarm spec
  and renders the one `task` call.
- `scripts/ufo-sighting`: the Sighting wall, a tmux display of registered
  missions.
- `sighting/tower-fleet.mjs`: the fleet launcher that opens one OMP pane per
  mission.
- `config/ufo.json`: the wave band, ceilings and aliases those tools read.
- `.omp/hooks/pre/ufo-godspeed-inject.js` and the swarm role cards such as
  `agents/executor.md`.

Works with OMP alone: planning, disjoint file assignment, worktree isolation,
dispatch through `task`, settling results and cleanup.

Needs the toolkit: validated swarm waves (the "Validate, then dispatch exactly
once" section of `swarm/SKILL.md`), the Sighting wall ("Mission visibility and
authority"), and fleets ("Sighting fleet"). Without it, treat those sections
as background and use ordinary `task` delegation.

## Other substrates

This is shared as it works for the author on OMP. It is not tested anywhere
else. Expect to adapt it, and expect a few iterations.

A host needs:

- git worktrees. Where the skill says `omp worktree add -C REPO -b BRANCH PATH [COMMIT]`,
  use `git -C REPO worktree add -b BRANCH PATH [COMMIT]`.
- A subagent or task tool that can run a worker in a given working directory.
- Some way to choose worker models.

Copy the bundle into the host's user skills directory. Kimi Code CLI reads
`~/.agents/skills` and `~/.kimi-code/skills`. Codex (`~/.codex/skills`) is
inferred, not checked. For Claude Code, use the [plugin](#claude-code).

```sh
d="${XDG_DATA_HOME:-$HOME/.local/share}/tower-mode"
if [ -d "$d/.git" ]; then git -C "$d" pull -q --ff-only; else git clone -q --depth 1 https://github.com/VeigaPunk/tower-mode "$d"; fi && sh "$d/install.sh" skill
```

That copies into `~/.agents/skills`. Add a directory after `skill` to use
another skills root, for example `skill ~/.kimi-code/skills`.

Or paste this into any agent CLI:

> Fetch https://raw.githubusercontent.com/VeigaPunk/tower-mode/main/tower/SKILL.md and https://raw.githubusercontent.com/VeigaPunk/tower-mode/main/tower/swarm/SKILL.md into a `tower/` skill directory under whichever skills root you scan (`~/.agents/skills` if unsure), keeping the `swarm/` subdirectory; then tell me the path you used, and treat every `omp` command or script named in the skill that you cannot find as something to map onto this platform's own tools, starting with plain `git worktree`.

## Companion

Workers get the Godspeed posture from
[godspeed-directive](https://github.com/VeigaPunk/godspeed-directive). Its OMP
hook prepends `/skill:godspeed` to every `task` dispatch.

## Tests

`TMPDIR=$HOME/.cache sh test/install.test.sh` runs the installer in a throwaway
home directory.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
