English | [简体中文](README.zh-CN.md)

# omnipowers

A collection of skills that improve coding effectiveness for AI coding agents.

## Skills

| Skill | Use when |
| --- | --- |
| [using-omnipowers](skills/en/using-omnipowers/SKILL.md) | Starting any task or conversation — how omnipowers skills work; check for and invoke any applicable skill before responding |
| [fixing-bugs](skills/en/fixing-bugs/SKILL.md) | Any bug, crash, test failure, regression, or unexpected behavior — you MUST reproduce it red and name the root cause before changing production code |
| [honoring-user-requirements](skills/en/honoring-user-requirements/SKILL.md) | Standing project rules, rulings, or multi-constraint work — record exact user words in ledgers before acting (skipping work-ledger files only for single-round instructions that contain no rule) and verify with evidence before claiming completion |
| [verification-before-completion](skills/en/verification-before-completion/SKILL.md) | About to claim work is complete/fixed/passing — run the proving check on the current tree, preserve its real exit code, and inspect concise summaries rather than dumping passing logs |
| [code-auditing](skills/en/code-auditing/SKILL.md) | Completed milestones about to merge/PR/release, or explicit audit requests — run one independent read-only `merge-base..HEAD` review reporting actionable `file:line` findings |
| [brainstorming](skills/en/brainstorming/SKILL.md) | Before building — state the goal and its delivery criteria in one line, and settle with the user the goal, any technical approach with more than one viable option, a blocker, a serious risk, or a disagreement. Order, timing, and execution are the agent's, by best practice and for efficiency |
| [writing-plans](skills/en/writing-plans/SKILL.md) | Multi-module specs or executing a written `plan.md` — lock exact paths, module contracts, and acceptance checks with zero placeholders; execute independent modules in parallel and verify at milestone end |
| [keeping-work-in-flight](skills/en/keeping-work-in-flight/SKILL.md) | Long-running commands, background jobs, subagents, task returns, and round ends — count what is running, dispatch one tracked call per idle scope, check running tasks for stalls, and never leave work whose completion cannot wake you |
| [continuous-work-mode](skills/en/continuous-work-mode/SKILL.md) | Explicitly started continuous work mode — install a stop-time command gate checking the queue and open acceptance items before round end, and never pausing to ask whether to continue |
| [managed-mode](skills/en/managed-mode/SKILL.md) | Explicitly started time-boxed managed mode — arm `continuous-work-mode`, decide every user-owned ruling through primary-source research instead of asking, defer irreversible outward actions, then continue in `continuous-work-mode` and replay recorded rulings one by one |
| [using-git-worktrees](skills/en/using-git-worktrees/SKILL.md) | Two pieces of work conflicting in one checkout, dirty checkouts, or requested isolation — detect existing isolation and set up a worktree without nested trees or redundant cold builds |
| [finishing-a-development-branch](skills/en/finishing-a-development-branch/SKILL.md) | Completed branch or worktree ready to land — integrate into the target branch without asking (skipping duplicate test runs on fast-forward merges) and prune merged worktrees |
| [writing-skills](skills/en/writing-skills/SKILL.md) | Creating or editing a skill — you MUST develop it test-first (watch an agent fail without it first); conforms to `AGENTS.md` |
| [confirming-with-the-user](skills/en/confirming-with-the-user/SKILL.md) | Any decision the user owns (a goal, a technical approach, review findings, a trade-off) — owns which decisions are the user's and which questions are never asked; present plain-language options with each option's impact and your recommendation, one decision per message |
| [domain-modeling](skills/en/domain-modeling/SKILL.md) | Building the project's language — a root `CONTEXT.md` glossary with banned synonyms, and ADRs gated by a three-part test; resolutions recorded the moment they land |
| [designing-deep-modules](skills/en/designing-deep-modules/SKILL.md) | Designing a module or interface — depth as the target: the deletion test kills pass-throughs, the two-adapter rule kills speculative abstraction |
| [prototyping](skills/en/prototyping/SKILL.md) | A design question only running code can answer — a throwaway artifact the user drives; the verdict is the user's observation, captured into the spec |
| [researching](skills/en/researching/SKILL.md) | Investigating authoritative facts or options — trace every claim to the primary source that owns it, cited inline in the reply for single-round lookups or delivered as a cited findings file |
| [resolving-merge-conflicts](skills/en/resolving-merge-conflicts/SKILL.md) | An in-progress merge or rebase with conflicts — per-hunk intent archaeology; never invent behavior in a conflict hunk, never `--abort` to escape |
| [writing-handoffs](skills/en/writing-handoffs/SKILL.md) | The user asks to hand off the session — merge the work back, then compact it into an evidence-cited, pointer-not-copy document a zero-context agent can resume from |
| [committing-work](skills/en/committing-work/SKILL.md) | Milestone commits — stage and commit one coherent verified change by explicit paths with zero tool attribution, and push the working branch before the round ends |
| [writing-documentation](skills/en/writing-documentation/SKILL.md) | Creating or restructuring durable documentation — one entrypoint per set that routes a reader by task to exact files, updated in the same change |
| [optimizing-context](skills/en/optimizing-context/SKILL.md) | Explicitly asked to slim context, slim the knowledge base, or optimize input size — inventory real runtime load, eliminate tool-enforced bloat, preserve verbatim rulings, seed-test byte/reachability gates, and prove applicable rules still fire |
| [reviewing-architecture](skills/en/reviewing-architecture/SKILL.md) | Explicitly asked for a deep architecture review — map whole-project topology read-only, evaluate seven orthogonal falsifiable lenses (First Principles, Occam's Razor, KISS, anti-ceremony DDD, copy-paste/shotgun duplication, industry best practices, and module cohesion, physical isolation, and test layering) with exact `file:line` evidence, and emit a deduplicated `AR-<NN>` report directly consumable by `overhauling-codebase` |
| [overhauling-codebase](skills/en/overhauling-codebase/SKILL.md) | Explicitly asked for deep architecture refactoring or batch issue fixing — require a written review report and an explicit backward-compatibility ruling, building and verifying an isolated contract skeleton serially, writing modules in parallel with each tested against its contract, then converging on integration tests on a refactor-only integration branch before merging to the mainline |

## Install

### Quick install (no clone needed)

Install straight from GitHub with the [skills.sh](https://skills.sh) installer —
it auto-discovers every skill in this repo and installs into the agents you pick
(Claude Code, Codex, Antigravity, Gemini CLI, Cursor, and more):

```bash
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/en
```

The URL selects the locale: `skills/en` installs English skills, `skills/zh-CN` installs Simplified Chinese skills.

Useful variants:

```bash
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/en -g                                        # user-level install
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/en -a claude-code -a codex -a antigravity    # pick agents
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/en --skill brainstorming                     # pick skills
npx skills update                                            # update later
```

### From a clone (development)

For hacking on the skills themselves, clone this repo and install by **symlink**,
so your edits auto-apply without reinstalling:

```bash
make dev                         # analyze host status, then install for configured hosts
make dev LOCALE=zh-CN            # install the Chinese locale
make dev TARGETS="codex agy"     # install only for chosen hosts (claude | codex | antigravity/agy)
make dev FORCE=1                 # re-link even if already installed
make status                      # show what is installed
make uninstall                   # remove symlinks for configured hosts
make uninstall TARGETS="codex agy" # remove symlinks only for chosen hosts
```

The untracked `.install.conf` stores `targets=claude codex antigravity` and `locale=en` as
key=value lines. Selection precedence is CLI / make variables (`TARGETS`, `LOCALE`),
then environment (`OMNIPOWERS_TARGETS`, `OMNIPOWERS_LOCALE`), then `.install.conf`,
then defaults (all three hosts, English). `make status LOCALE=zh-CN` previews that locale;
`make dev` switches this repo's existing links to the selected locale.

Skills are discovered at:

| Tool | Path |
| --- | --- |
| Claude Code | `~/.claude/skills/<name>/` |
| Codex / Gemini CLI | `~/.agents/skills/<name>/` |
| Antigravity | `~/.gemini/config/skills/<name>/` |

Because skills are symlinked, editing a skill's `SKILL.md` takes effect **without
reinstalling**: Claude Code hot-reloads it live in the session; Codex and Antigravity
pick up the change automatically (start a new conversation or restart if an update
does not show). Re-run `make dev` only when you add a new skill or switch locales.

## Where skills put things

Skills produce files — a design, a plan, an audit report, a debug harness. Each
one is filed under a **role**, and your project decides where that role lives:

| role | what it holds |
|---|---|
| `design-docs` | approved designs, decision records, research worth keeping |
| `work-state` | the plan, progress, blockers, next action, handoffs |
| `records` | audit reports and other one-off write-ups |
| `scratch` | debug harnesses, captured diffs, resume caches |
| `standards` | your project's own review checklist / coding standards |

Declare the mapping once, in the file your agents already read (`AGENTS.md`,
`CLAUDE.md`, or `GEMINI.md`). Every row is optional:

```markdown
## Omnipowers

| role | location |
|---|---|
| design-docs | docs/design/ |
| work-state  | docs/planning/ |
| standards   | CONTRIBUTING.md |

- write-authority: <who may write where; how to get authorization otherwise>
- vcs: <your commit, staging, and message convention>
- isolation: <branch or worktree; paths that stay on the mainline>
- continuation: <how work that outlives one round is carried on>
```

**Declare nothing and the skills still work.** They fall back to sensible
defaults — durable documents to `docs/`, and in-flight or throwaway state to a
`.omnipowers/` directory at your project root. Ephemeral workbench files under
`.omnipowers/` write without asking, while durable repository roles
(`design-docs`, `standards`) confirm their directory once on first write when no
`## Omnipowers` section declares them.

`.omnipowers/` is a **workbench, not an archive**: only in-flight and throwaway
state goes there, and `finishing-a-development-branch` empties it when the work
lands — promoting anything durable into your design documents and deleting the
rest. Gitignore it if you would rather it never enter version control.

## Developing skills

This repo ships tooling to test and improve the skills. It operates on the skills
here and is **not** part of what downstream projects install.

```bash
make test                                  # content checks on every skill (free)
make optimize SKILL=all BACKEND=claude     # optimize ALL skills -> staged proposals
make optimize SKILL=a,b,c BACKEND=codex    # only these skills
make optimize SKILL=a BACKEND=claude DRY=1 # report only, no staging
make optimize-status SKILL=a               # review a staged proposal
make optimize-adopt  SKILL=a               # apply it (a backup is kept)
make optimize-list                         # skills + eval/config/staged state
```

`make optimize` defaults to `skills/en/` (pass `LOCALE=zh-CN` for `skills/zh-CN/`).

`make optimize` uses [SkillOpt-Sleep](https://github.com/microsoft/SkillOpt) — an
external dependency; set `SKILLOPT_HOME` to a local clone. For each skill it
replays tasks, proposes bounded edits, gates them on a held-out split, and
**stages** a proposal under `.skillopt-sleep/` (gitignored). It never edits a skill
until you `optimize-adopt`. A backend is **required** (`claude` or `codex`; both
call real models). Tasks come from an optional `<eval-root>/<skill>/tasks.json`
(set `OMNIPOWERS_EVAL_ROOT`); with no eval set, SkillOpt auto-discovers them from
your agent transcripts. An optional `<eval-root>/<skill>/config.json` sets per-skill
knobs (model, gate, edit budget).

## Credits

omnipowers is inspired by [Superpowers](https://github.com/obra/superpowers) by
Jesse Vincent, and absorbs ideas from [mattpocock/skills](https://github.com/mattpocock/skills)
by Matt Pocock.

## License

MIT — see [LICENSE](LICENSE).
