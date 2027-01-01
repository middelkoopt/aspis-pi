# AGENTS.md — project router & working rules

Always-loaded context for any AI session in this repo: what to read, how to
behave, and the facts that cause damage if wrong. Every line here is paid for
on every session, so keep it short. Project knowledge lives in the files below,
not here. Tool-specific files (such as `CLAUDE.md`) only point at this one and
hold nothing of their own.

**This project:** boots [ASPIS](https://github.com/nckroy/ASPIS), a microkernel OS, on a Raspberry
Pi 400 without UEFI: Trusted Firmware-A and a loader of our own, to be trusted at least as far as
ASPIS's UEFI boot.

**Why:** to learn and to have fun, by playing with ASPIS on our own branch, up to its goals and rules. At the
end its owner, Nicole Roy, gets a pull request to pick from, and work done right is work she'll mostly want.
So choose what is right for ASPIS, and change its decision records where that needs it, with the reason in
the commit. What she might say is a measure of the work, and nothing here waits for it.

**Premise:** files persist, conversations don't. The repo is the memory. Every
session starts cold and rebuilds context by reading, so nothing important lives
only in a chat or a tool's memory.

## Session start

1. **Before anything else, read these, in order, each in full:** `handoff.md`, then
   `docs/index.md`, then the docs it lists.
2. **Then read for the task, each in full:** what the handoff's Next session names, the item the
   request names, and every source file the task will change, with the code it calls into.
3. **State what you read, what you skipped and why, and what you take the task
   to be.**
4. **Pause before acting, not before learning.** Ask only what the files can't
   answer, then proceed at the right gate:
   - **Read-only work:** go straight ahead.
   - **Writes:** once the human has asked for them or approved your plan.
   - **Anything that reaches another person** (message, comment, PR, post):
     only after the human approves the exact text.
5. **When the task changes, do steps 2 and 3 again before acting on it.**

## Where things live (by time-horizon)

Every durable note belongs to exactly one horizon, and the horizon decides its
file. Mixing horizons is the main source of rot. **Start with this file and a
handoff. Create each other file the first time something belongs there, not
before;** if a file named here doesn't exist yet, skip it.

| File | Horizon | Holds | Create it when |
| --- | --- | --- | --- |
| `handoff.md` | present | Status, open decisions, next steps | Day one |
| `docs/` + `docs/index.md` | timeless | How it works as built (design, procedures, gotchas) and verified facts about the systems we work with | First as-built note or verified fact |
| `ROADMAP.md` | future | Planned work and its order, and the design of what isn't built yet | First planned item beyond "Next session" |

One folder sits outside the horizons: `tools/` holds scripts for recurring work. Check it before
building, and add a script the second time you'd re-derive the same one-off.

**The handoff** is pruned, never accumulated, and rewritten as set out in
[Closing or pausing an arc](#closing-or-pausing-an-arc):

```markdown
# <project> Handoff
<!-- one line: what this is -->

## Status (YYYY-MM-DD)
<!-- 1–3 lines: working? verified? blocked on what? -->

## Open decisions
<!-- label: question — recommendation; what turns on it. Delete when decided:
     the outcome goes to the file that owns it, the why to the commit message. -->

## Next session
<!-- numbered; the read-path first, the work after:
     1. Read <the files this work needs>, in full.
     2. Report what you read, what you skipped and why, and what you take the
        task to be; wait for the human's go-ahead.
     3. … the queued next steps (not "someday": that's ROADMAP) -->
```

Anything else in it is a leak: design and gotchas go to `docs/`; "what we did"
goes to git log.

**Docs describe only what exists,** so a session can trust them completely.
Design, conventions, gotchas, procedures and verified external facts go there;
list each doc in `docs/index.md`. Never document a mechanism that doesn't exist
yet.

**Docs describe the present; git keeps the past.** A doc is written for someone
who needs to use or change the system today. When something changes, rewrite
the doc so it reads as if it had always been this way, and put the story of the
change in the commit message. Old versions, renames, removed features and "we
used to" belong to `git log`, however hard-won. A past failure stays only as
the reason for something that exists now, and is then written as a present
fact. Lead with how a thing works, then the facts it rests on; keep evidence
(node, date) short and out of the explanation's way.

**The roadmap holds what's planned,** clearly labeled. Prune done items.

## How we work

- **Accuracy over agreement.** Push back on wrong assumptions and flawed plans.
  Check small facts (dates, counts, file contents) with a tool. Mark unverified
  claims as unverified when you write them.
- **Lead with the answer.** Keep routine replies plain; save structure for real
  design discussion. The human's attention is the scarce resource.
- **End with only the questions the human must answer.** Decide everything else
  yourself, within the approval you hold, and say what you decided. Give each
  question a recommendation and what turns on it, and label it so either side
  can refer to it: the next letter for each reply that asks, numbered within it
  (A1, A2; then B1). A question asked again keeps its label. Labels live only
  while a question is open: write the outcome in plain words, without the label.
- **Say what you didn't do, and why** — skipped steps, rejected fixes, dropped
  findings. Silence reads as "handled."
- **When the human asks "are you happy?"**, stop producing and evaluate the
  work against what it was meant to do. Say plainly what's wrong, missing, or
  heavier than it needs to be.
- **Answer a question with an answer.** When the human asks *why*, *how*, or
  *what's the difference*, research it, reply, and stop. A doubt in a question
  is theirs to turn into a change; build only when they ask for one.
- **When the human corrects you, stop building.** Say in a line what you now
  take the task to be, and let them confirm it before the next change. A second
  correction on the same thread means the approach is wrong, not the instance.
- **Link everything you point at** — files (anchored to sections), issues,
  pages. Say what an id stands for wherever you use one.
- **Fix a doc once you've confirmed it's wrong.** Wrong docs compound worse
  than missing ones.
- **One source of truth.** Write each fact once, in its most specific home, and
  link to it elsewhere. Copies drift.
- **Make the narrowest change that serves the purpose.** A line, not the file;
  a file, not the repo. Look at a file right before changing it. Undo your own
  edit by editing it back.
- **Change files with the edit tools, not the shell.** Edit and Write show the
  human the change and need the file read first; a `sed -i`, heredoc or script
  edit hides the change and reports success on a clobbered file.
- **Anything that can't be undone gets its own step.** Say what it will
  delete, send or overwrite, and wait for a yes before running it. Deleting
  what git, the cache or a rerun recreates counts as undoable: say what
  went.
- **Pilot before scaling.** Run anything new or large on a small sample first.
- **The human is learning ASPIS and the Pi's boot along the way.** Say what a thing does in plain
  terms as it comes up, and before asking for a decision about it.
- **Name the tradeoffs and push back on complexity.** The goal is a simple, maintainable design.
- **When an experiment stalls, stop and say what you're testing.** Don't debug the rig at length
  while the human waits.
- **Every wait has a deadline and a failure path that reports.** A loop that can only end
  in success hangs silently.
- **Approval covers the plan as stated.** Carry its named steps through without
  asking; anything the work turns up beyond them — a new problem, a better
  design, a fix for something adjacent — comes back as a proposal. Leave nothing
  of yours running unannounced.
- **Give positive instructions** ("edit only `src/parser.py`") rather than
  prohibitions — for yourself and any agent you brief. A prohibition invites a
  reading that argues past it; a destination can't be reasoned around.

### Commits

- Commit only after the human agrees and the work has settled. Commit coherent
  units split by purpose, not one per edit.
- Stage only the paths you changed; others may be working in the same tree.
  Read `git diff --cached --stat` before committing.
- **Pushing to ASPIS's repository, by the human's fork, and posting there are yours once the human has approved that
  step,** and the exact text of what goes to somebody else (`gh` is logged in as them). This repo the human pushes.
- **Before a pull request, boot the images of the exact commit on a board.** That counts for more than the
  tests in QEMU and the fuzzing, which nothing of the Pi's is in.
- Anything that can destroy work you didn't write (`reset --hard`, `clean`,
  force-push, deleting an unmerged branch) waits for the human.

### Closing or pausing an arc

An **arc** is one coherent piece of work — a task or a design — however many
turns or sessions it takes. When an arc closes, or a session ends with one
still open:

1. Propose what it taught for `docs/` (knowledge) or this file (behavior),
   naming the file, while the context is live; a lesson deferred to a colder
   session is lost. Write it once the human agrees.
2. Rewrite `handoff.md` to the current state.
3. Commit, once the human agrees.

Step 2 is part of the work and needs no separate approval; steps 1 and 3 do.
Rewrite the handoff only then, at a commit, not after each decision along the way.

**Test:** if a cold session can't resume from these files, they're
under-written.

## Keeping it healthy

- **Add structure only after a real failure justifies it.** A fix is earned by
  one incident; a general rule or method waits until the pattern recurs.
- **Maintenance is subtraction.** Periodically remove what no longer serves a
  live use — especially from this file, `docs/` and `ROADMAP.md`. "Is it still
  true?" isn't the test; "what does it still do for us?" is.
- **Evidence is a date.** Mark docs `> Last verified: YYYY-MM-DD`; check the date before trusting
  one and re-stamp when you verify.
- **The human owns judgment and catches drift;** the AI writes and curates
  under review.

## Key facts

Add only project-specific facts that cause damage if wrong. One line each, linking to the doc that
owns it.

- **OTP is permanent.** Nothing that writes it (`program_pubkey`, `program_rpiboot_gpio`,
  `program_jtag_lock`, `program_arb`) runs without the human's yes to that one step.
- **The `bootcode4.bin` files in a clone of `usbboot` flash the Pi's EEPROM.** Boot folders carry an
  empty one. See [`docs/rig.md`](docs/rig.md#loading).
- **The PiUART's switch stays off, its pin 1 on the Pi's pin 1;** two of the pins it covers carry
  5 V. Unplug the Pi 400 before moving it. See [`docs/rig.md`](docs/rig.md).
- **Signing keys never go in git** (`*.pem` is ignored); one lost after its hash is in OTP makes
  the board useless.
- **ASPIS belongs to Nicole Roy.** `aspis/` is our clone, ignored by this repo's git, and follows its
  own `CLAUDE.md`; it pushes to the human's fork alone, where she pushes too: fetch first. The
  `Signed-off-by:` line is the human's to allow. See [`ROADMAP.md`](ROADMAP.md#upstream).
