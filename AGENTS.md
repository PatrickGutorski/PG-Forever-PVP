# Project instructions

After completing and verifying work on this project, commit the completed changes
and push them to this repository's configured GitHub remote. The user has authorized
this workflow; do not ask for confirmation for routine commits and pushes.

Use a separate branch for each thread working on this project. Use an isolated
worktree when needed to keep concurrent threads' changes separate.

Before each commit on a thread's branch, fetch the remote's latest `main` and
rebase the thread's branch onto it. Preserve any uncommitted work safely during
the rebase and resolve conflicts before committing.

Push completed, verified changes from the thread's branch to the remote `main`
branch using a normal fast-forward push (for example, `git push origin HEAD:main`).
If `main` advances before the push, fetch and rebase onto it again, verify the
result, and retry. Never force-push `main`.

After every completed change, update the user's local WoW Forever addon from
the verified files on the latest pushed `main`. Copy the contents of `PGPvPArsenal/`
into `/Applications/World of Warcraft/_forever_/Interface/AddOns/PGPvPArsenal/`,
including media and the manifest. Verify the installed files match the source.
Preserve saved settings, the client's `WTF` folder, and unrelated files. The user
has authorized routine local addon updates without further confirmation. Report
any installation or verification failure separately from the Git push status.

Create or publish a GitHub release only when the user explicitly asks for a release
in chat. Ordinary changes, commits, pushes, and addon version changes do not authorize
a release. Continue committing and pushing completed work as described above.

Use the GitHub CLI (`gh`) directly for this project's release workflow, including
release checks, publishing, asset uploads and download verification. This is the
user's preferred release tool. Skip connector capability checks and routine
tool-selection notices. Report actual failures and any action the user needs to take.

When the addon version changes, keep `CHANGELOG.md` up to date. When the user asks
for a release, rebuild `PvPArsenal.zip` from the completed addon files and verify
that it matches the version and includes all required addon assets. After pushing
the changes to `main`, create a GitHub release tagged `v<version>` at that commit
and attach the latest `PvPArsenal.zip`. Include concise release notes and verify
that the release is published and the ZIP is available to download. An explicit
release request authorizes this workflow without an additional confirmation.

Keep unrelated or unfinished changes out of the commit. If verification, committing,
or pushing is blocked, report the blocker and the local and remote state accurately.

Published stable GitHub releases trigger .github/workflows/curseforge.yml for
PG PvP Arsenal (CurseForge project 1929959). Attach PvPArsenal.zip before
publication using gh release create with the asset, or publish a prepared draft.
Check the CurseForge Actions run and report its file ID separately from moderation
status. Check for an existing upload before retrying a failed submission.
Manual workflow dispatch only validates the latest stable release. When the
Forever client changes, update the workflow's interface and game version together.
