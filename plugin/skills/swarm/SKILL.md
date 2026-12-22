---
name: swarm
description: >
  Sends one bounded wave of parallel subagents over a list of independent,
  same-shaped tasks. Use when the user asks for a swarm, turns swarm on or off,
  or asks for the same operation on many separate items.
argument-hint: "on | off | <task>"
license: MIT
---

# Swarm

- `on`: for this conversation, consider a wave whenever the work fits. Confirm it.
- `off`: stop doing that. Confirm it.
- `<task>`: run that task as a wave.
- Nothing: explain these options and ask for a task.

The switch lasts for this conversation only. Do not write it to any settings file.

## When a wave fits

There are many items, each gets the same kind of work, no item needs another's
result, and no two write to the same file. Otherwise work directly or use ordinary
delegation. Never invent items or split one task to make a wave larger.

## Check before sending

Write the prompt once with an `{{item}}` placeholder, then expand it for each item.
Do not send the wave until all of these are true:

- the list is not empty, and every expanded prompt and lane name is different;
- each lane has one role, such as scout, reviewer, executor or scribe;
- a lane that writes has its own files, and its own Git worktree if it writes to a
  repository, as the `tower` skill describes; every other lane is read-only;
- the wave has at most 16 lanes. Send more items in further waves, one after
  another. Tell the user the number of lanes before a wave of more than 8.

## Send

Put every Agent call of the wave in one response. Each prompt stands on its own: the
item, the context it needs, the allowed files, the expected result, and the working
posture (name what you are optimizing, try cheap moves in parallel, keep only those
that help and harm nothing, do not stall on questions). Lanes do not start other
agents. Use the default model unless the user names one.

## Collect

Match every result to its item. Check results yourself where they matter; a lane's
report is advice, not a verdict. Retry a failed lane once with the reason added.
Then give one combined result that lists the items that failed or were skipped.
