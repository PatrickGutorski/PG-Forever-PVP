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

When the addon version changes, keep `CHANGELOG.md` up to date.

## Stable releases on GitHub and CurseForge

An explicit stable release request covers both GitHub publication and submission
to the existing PG PvP Arsenal CurseForge project (ID 1929959) without another
confirmation. If the user requests GitHub only, use a prerelease or draft with
their agreement because publishing a stable release automatically submits it.

1. Rebuild `PvPArsenal.zip` from the completed addon files. Verify the manifest
   version and required assets. When the Forever client changes, update the
   interface and game version together in `.github/workflows/curseforge.yml`.
2. Push to `main` and tag the verified commit as `v<version>`. Use
   `gh release create` with `PvPArsenal.zip` and concise release notes, or
   attach the ZIP to a draft before publishing. Verify the published release
   and compare the downloaded asset with the verified ZIP.
3. Follow the CurseForge workflow triggered by that publication. Use
   `gh run list --workflow curseforge.yml --event release --commit <sha>`
   to identify the matching tag and commit, then `gh run watch <run-id> --exit-status`.
   Confirm the version and CurseForge file ID in `gh run view <run-id> --log`.
4. Report the GitHub release URL, Actions run URL and CurseForge file ID.
   Distinguish submission from moderation approval and public availability.
   If the run is missing, fails or lacks a file ID, report the CurseForge
   update as unverified. Check for an existing upload before any retry.
   If no file was accepted, fix the cause and rerun the original release job
   when appropriate. Manual dispatch only validates the latest stable release.

Keep unrelated or unfinished changes out of the commit. If verification, committing,
or pushing is blocked, report the blocker and the local and remote state accurately.
