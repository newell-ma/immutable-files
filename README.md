# immutable-files

Enforce file immutability through layered git hooks. Mark a file with the literal text `@immutable` inside a **native comment** for its language, and every subsequent attempt to modify, rename, or delete that file is blocked.

## Defence in depth

| # | Layer | Where it runs | Bypassable with |
|---|-------|---------------|-----------------|
| 1 | `pre-commit` hook | Local (`git commit`) | `git commit --no-verify` |
| 2 | `pre-push` hook   | Local (`git push`)   | `git push --no-verify`   |
| 3 | GitHub Actions    | Server-side, on PR + push to `main` | Repo admin disables CI |
| 4 | Branch protection | GitHub setting on `main` | Repo admin disables it   |

Each layer catches what the layer above it failed to. A developer who skips `--no-verify` twice still hits CI; CI cannot be bypassed without admin rights once branch protection requires it.

## The marker

Put the marker `@immutable` at the **start of a comment line, within the first 5 lines** of the file. The comment syntax is **whatever is native to that file type**, so the file remains valid:

| File type | Comment | Example marker line |
|-----------|---------|----------------------|
| SQL       | `--`           | `-- @immutable` |
| C#, Java, JS, TS, Go, C, C++, Rust | `//` | `// @immutable` |
| Python, Shell, PowerShell, YAML, TOML | `#` | `# @immutable` |
| HTML, XML, Markdown | `<!-- -->` | `<!-- @immutable -->` |
| CSS       | `/* */`        | `/* @immutable */` |

Specifically the hook matches the regex `^\s*(--|//|#|<!--|/\*)\s+@immutable\b` against each of the first 5 lines of the blob. That means:

- A shebang or copyright banner can precede the marker on lines 1–4 — the marker still counts as long as it's within the top 5 lines.
- Documentation that mentions `@immutable` in **prose** (like this README) doesn't trigger the lock — the marker has to follow a native comment delimiter at the very start of a line.
- The marker can be customised with the `IMMUTABLE_MARKER` env var. Scan depth: `IMMUTABLE_SCAN_LINES` (default 5).

> **First-commit rule:** a file may be *added* with the marker. Once committed, future Modify / Delete / Rename operations are blocked.

## One-time setup (per clone)

`core.hooksPath` is a per-clone setting; new clones don't pick it up automatically. Each contributor runs the bootstrap once:

```bash
# bash / WSL / macOS / Linux
./scripts/enable-hooks.sh
```

```powershell
# Windows / PowerShell
./scripts/enable-hooks.ps1
```

Verify:

```bash
git config core.hooksPath
# .githooks
```

## How it triggers

Try to edit `samples/locked.sql` and commit:

```bash
echo "-- evil change" >> samples/locked.sql
git add samples/locked.sql
git commit -m "tamper"
# Commit blocked: immutable file(s) modified.
#   M  samples/locked.sql
```

## Legitimate updates to an immutable file

Once the marker is in `HEAD`, every layer will refuse modifications. To make a legitimate change you need an authorised bypass — there are two patterns:

### Pattern A — bypass actor (recommended for live use)

The ruleset on `main` lists **bypass actors** in `pull_request` mode. Currently:

| Role  | Bypass mode    |
|-------|----------------|
| Admin | `pull_request` |
| Maintain | `pull_request` |

Flow:

1. A contributor (any role) opens a PR that modifies a `@immutable` file. The required check **fails**, normal contributors cannot merge.
2. An Admin or Maintain collaborator reviews the PR. If the change is legitimate, they use GitHub's "Merge without waiting for requirements (bypass)" button on the PR. The bypass is **recorded against the PR timeline** as an attributable, auditable event.

`pull_request` mode means bypassers **cannot** push directly to `main` to skip the check — the override only works at PR merge time, so every override leaves a reviewable artefact.

To grant a specific person bypass rights: invite them as a collaborator with the `Maintain` role (Repository Settings → Collaborators).

### Pattern B — remove-then-edit (when nobody has bypass)

Two commits, both audited:

1. Remove the `@immutable` marker. CI will block this on its own — so it must be merged via Pattern A (a bypasser approves it). **This commit is the audit gate.**
2. Make the actual change in a second commit. Re-add the marker afterwards if the file should become immutable again.

In practice, Pattern A subsumes B — if you have a bypasser they can just approve the substantive change in one PR.

## GitHub setup (when you push this to GitHub)

1. Push the repo and open a PR to `main`. Confirm the **Immutable file check** workflow runs.
2. **Settings → Branches → Add classic branch protection rule** (or **Rulesets**) for `main`:
   - Require a pull request before merging.
   - Require status checks to pass before merging → select **Reject changes to @immutable files**.
   - Do not allow bypassing the above settings.
   - (Optional) Require signed commits.
3. (Optional) Add a `CODEOWNERS` entry covering immutable files so a human reviewer must approve any PR that *removes* a marker.

## Customising the marker

Set `IMMUTABLE_MARKER` in the environment (hooks honour it). You can also adjust the scan depth with `IMMUTABLE_SCAN_LINES` (default 5):

```bash
IMMUTABLE_MARKER='@locked' git commit -m "..."
IMMUTABLE_SCAN_LINES=10 git commit -m "..."
```

For CI to honour the same values, mirror them into the workflow's `env:` block (`MARKER` and `SCAN_LINES`).

## Layout

```
.githooks/              # in-repo hooks (referenced via core.hooksPath)
  _lib.sh
  pre-commit
  pre-push
.github/workflows/
  immutable-check.yml   # server-side enforcement
scripts/
  enable-hooks.sh
  enable-hooks.ps1
samples/                # demo files with native-comment markers
  locked.sql
  Locked.cs
  locked.ps1
  locked.html
  editable.sql          # control: not marked, edits allowed
```

## Known limitations

- `git commit --no-verify` / `git push --no-verify` bypass layers 1 and 2. That is exactly why layer 3 (CI + branch protection) exists.
- Hooks only run on local clones that have run `enable-hooks.sh`. Treat layers 1–2 as ergonomics; layer 3 is the real enforcement.
- A force-push that rewrites history to remove the marker before the change can defeat CI on push-to-main. Branch protection should forbid force pushes to `main`.
