# Maidoku fork

This repository is a fork of [Aidoku/Aidoku](https://github.com/Aidoku/Aidoku).
Keep the shared Git history and GitHub fork relationship when syncing.

Local remotes:

- `origin`: https://github.com/maman/Maidoku.git (default fetch and push)
- `upstream`: https://github.com/Aidoku/Aidoku.git (upstream sync)

To sync upstream changes into the fork:

```sh
git fetch upstream
git switch main
git merge upstream/main
git push origin main
```

Resolve any merge conflicts and validate the build before pushing.

## Credential audit — 2026-12-04

Gitleaks 8.30.1 scanned all 1,442 locally reachable commits and the current
`Aidoku` source directory, with secret values redacted. The local changes after
`40e3311a` had no scanner findings. No tracked environment files, private-key
files, signing certificates, or provisioning profiles matched the filename check.

Two generic API-key findings remain in the current source and upstream history:

- `Aidoku/Core/Tracking/Trackers/bangumi/BangumiApi.swift`: OAuth client secret.
- `Aidoku/Core/Tracking/Trackers/shikimori/ShikimoriApi.swift`: OAuth client secret.

Both files were identical to the fork's existing `main` at `40e3311a` before this
push. These are inherited application credentials, not newly added user tokens.
Their validity was not tested. They remain unchanged to preserve tracker behavior;
this audit does not certify the repository as secret-free. Do not use these shared
values as private credentials for a new application registration. Removing them
from the latest source would not remove them from the shared Git history.

The Xcode development-team ID, bundle identifier, and iCloud container identifier
are identifiers, not signing private keys. Local credential and signing files are
ignored by Git as a precaution; ignore rules do not protect already tracked files.

No upstream attribution, URLs, or commit history were removed or rewritten.
