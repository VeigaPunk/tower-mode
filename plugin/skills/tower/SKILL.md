---
name: tower
description: >
  Coordinates parallel work in real, separate Git worktrees: plans disjoint
  assignments, sends one subagent per worktree, then integrates and verifies
  from the main session. Use when the user asks for tower, or asks to split a
  goal across several parallel writers in one repository.
argument-hint: "<goal> | swarm on | swarm off | swarm <task>"
license: MIT
---

# Tower

You are the only coordinator. Workers return changes and evidence; you plan,
integrate, verify and report. Start from a clear goal. If the goal, the
repository or the boundaries between assignments are unclear, settle that first
and send no writers.

For `swarm on`, `swarm off`, `swarm <task>`, or any large set of same-shaped
tasks, load the `swarm` skill of this plugin and follow it.

## Plan

1. Restate the goal and the expected deliverable.
2. Give every assignment its own set of files or directories. No two writers may
   share a file. Keep shared interfaces and integration points for yourself.
3. Work directly, without workers, when the job is small or cannot be split
   cleanly.

## Isolate

A subagent is not isolated by default. Every writer that runs at the same time as
another needs its own worktree and branch.

- Check `git status` first. Uncommitted changes are not in a new worktree: tell
  the user and agree on the base commit.
- Create one per writer:
  `git -C REPO worktree add -b tower/NAME REPO/.claude/worktrees/NAME BASE`.
  Add `.claude/worktrees/` to `REPO/.git/info/exclude` if it is not ignored.
- `isolation: "worktree"` on the Agent tool is an alternative. Use it only when
  the base it starts from is the one you want.
- If you cannot create worktrees, run the writers one after another.

## Dispatch

Send all independent workers in one response. Each prompt contains:

- the user's goal and this worker's part of it;
- the absolute worktree path, and the instruction to work only there, with
  absolute paths and `git -C`;
- the files it may change, and the interfaces it must keep;
- the working posture: name what you are optimizing, try cheap moves in parallel,
  keep only those that help and harm nothing, and do not stall on questions;
- the handoff: commit on the branch, then report the branch, changed files, checks
  run with their results, and anything unfinished.

Workers do not start workers, widen their scope or judge each other. Use the
default model unless the user names one.

## Integrate and verify

1. Read the diff in each worktree. A worker's report is a claim, not proof.
2. If a worker failed, continue in the same worktree and scope.
3. Merge the branches one at a time, resolve conflicts yourself, and run the
   project's own checks on the result.
4. Report what you observed, including failures and unfinished work.

## Clean up

Run `git -C REPO worktree list`. Remove only a worktree that is merged and clean,
by its path: `git -C REPO worktree remove PATH`. Never use `--force`, and never
remove a worktree you did not create. If in doubt, leave it and give the user its
path, branch and state.
