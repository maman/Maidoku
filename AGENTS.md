# Repository guidance

## Scope and project identity

- This file applies to the entire repository. Follow any more specific `AGENTS.md` in the area being changed.
- This is the Maidoku fork of Aidoku, a manga reader for Apple platforms. Read `README.md` for upstream contribution and licensing information and `docs/FORK.md` for fork maintenance details.
- Keep changes focused on the requested task. Preserve existing local edits and avoid unrelated formatting, refactoring, dependency updates, or project configuration changes.
- Preserve upstream attribution and shared Git history. The documented remotes are `origin` (Maidoku) and `upstream` (Aidoku); consult `docs/FORK.md` before syncing.

## Repository map

- `Aidoku/App/`: app and scene lifecycle, navigation, root UI, shared UIKit/SwiftUI/Texture components, and resources.
- `Aidoku/Features/`: feature screens and view models, including library, browse, sources, manga details, reader, dictionary, history, and settings.
- `Aidoku/Core/`: shared services and models for sources, downloads, tracking, Core Data, backups, settings, dictionary lookup, and reading statistics.
- `Aidoku/Extensions/`: extensions grouped by framework or dependency.
- `AidokuTests/`: Swift Testing unit tests; `Support/` contains test helpers.
- `Aidoku.xcodeproj/`: Xcode project, shared `Aidoku` scheme, and Swift Package Manager resolution.
- `.swiftlint.yml`: authoritative lint configuration; `.github/workflows/`: lint and release automation; `ci_scripts/`: Xcode Cloud scripts.
- Xcode Cloud is configured for this repository. The workflow (start conditions, actions, and TestFlight post-actions) lives in App Store Connect, not in Git; `Aidoku.xcodeproj/xcshareddata/xcodecloud/manifest.json` only records the product and target IDs, and `ci_scripts/ci_post_clone.sh` prepares package plugin execution after cloning. See `docs/XCODE_CLOUD.md` before changing build or release automation.
- `Aidoku/Aidoku.xcconfig`, `Aidoku/Info.plist`, and `Aidoku/Aidoku.entitlements`: build identity, application metadata, and capabilities.

## Working with Xcode

- Open `Aidoku.xcodeproj` and use the shared `Aidoku` scheme. This is an Xcode application project, not a standalone Swift package; do not assume `swift build` or `swift test` applies.
- When Xcode integration tools are available, prefer `XcodeLS`, `XcodeGlob`, `XcodeGrep`, and `XcodeRead` for project exploration, `XcodeRefreshCodeIssuesInFile` for quick diagnostics, and `BuildProject` for builds.
- Xcode tool paths are workspace-relative and may include an extra `Aidoku/` prefix compared with filesystem paths. Do not assume the two path forms are interchangeable.
- App and test sources use filesystem-synchronized groups. Avoid manually adding source references to `project.pbxproj` unless target membership or build configuration requires it.
- Resolve Swift package dependencies in Xcode before building. The build's lint script uses the SwiftLint binary from the resolved `SwiftLintPlugins` package and fails if that artifact is missing.
- The app currently targets iOS 18, while `AidokuTests` targets iOS 26 (with additional platform settings). Use a compatible test destination and check the project settings before choosing an SDK. The project uses Swift 5 language mode.
- Do not change signing teams, bundle IDs, iCloud identifiers, entitlements, or `CANONICAL_BUILD` to work around a local build issue without task-specific need.

## Implementation conventions

- Match nearby code and existing architecture. The app intentionally mixes UIKit, SwiftUI, and Texture (`AsyncDisplayKit`); do not migrate frameworks as part of an unrelated change.
- Use four spaces, PascalCase for types, and camelCase for methods and properties. Prefer constants, strong types, and safe optional handling over force unwraps.
- Prefer async/await for new asynchronous work over introducing Combine. Respect actor isolation and keep UI updates on the main actor.
- For SwiftUI state owned by a view, use private state properties and follow the surrounding ownership pattern. Keep service and persistence logic out of view bodies.
- Reuse shared components in `App/Common`, services in `Core`, and framework extensions before adding parallel implementations.
- Add settings through the existing `Core/Settings` abstractions and `AppSettings` registration patterns.
- Preserve persisted data and compatibility when changing Core Data, backups, downloads, source identifiers, or reading progress. Inspect existing model versions and migration paths first.
- Look up unfamiliar or recently introduced Apple APIs with Xcode's `DocumentationSearch`, especially SwiftUI and Liquid Glass. Guard newer APIs when needed for the deployment target.
- Follow `.swiftlint.yml`: line lengths warn at 150 and error at 200 (comments and URLs excluded); comments begin with whitespace; avoid redundant `.0` on numeric literals. Do not disable rules merely to hide new issues.

## Resources and localization

- User-facing localized strings live in `Aidoku/App/Resources/Localization/Localizable.strings` language directories. Follow existing localization keys and helper usage rather than adding hard-coded UI text.
- Upstream translations are managed through Weblate, as described in `README.md`. Avoid bulk edits to unrelated translations.
- Reuse existing asset catalogs and preserve accessibility labels, Dynamic Type behavior, and supported appearance modes when changing UI.

## Validation

- Choose validation proportional to the change. Documentation-only edits do not require an app build.
- For code changes, check diagnostics in edited Swift files and build the `Aidoku` scheme. Run relevant `AidokuTests` for behavior changes; add focused regression coverage when appropriate.
- Write new unit tests using `Testing`, `@Test`, and `#expect`, following existing examples. Use XCUIAutomation for UI tests if the task requires them.
- Run `swiftlint lint` when a local SwiftLint executable is available; CI uses `swiftlint lint --reporter github-actions-logging`. The Xcode build also runs the packaged lint binary.
- For reader or UI changes, exercise the affected flow on a simulator or device when available, including relevant reading modes, rotation, or text sizing.
- Report what was checked and any blockers. Do not claim successful builds, tests, or runtime verification without results.

## Commit message standards

Follow the Conventional Commits style used in recent repository history:

```text
type: short description
type(scope): short description
```

- Use the established types: `fix` for bug fixes, `feat` for new behavior, `refactor` for restructuring, `chore` for maintenance/build/localization updates, and `docs` for documentation.
- Keep the type and optional scope lowercase. Most commits omit a scope; add one when it clarifies the affected area, such as `reader`, `kavita`, or `bangumi`.
- Write a concise, action-oriented subject, usually lowercase, without a trailing period. Preserve the spelling of proper names and identifiers, such as `iCloud` or `ContentBuilder`.
- Describe the concrete change or resulting behavior. Keep each commit focused on one coherent change.
- Existing merged PR subjects often end with `(#1234)`. Include only an actual associated PR number; do not invent a number or placeholder.

Examples from the repository history:

```text
fix: preserve webtoon state across rotation (#1097)
feat: search sources by url
fix(kavita): reuse date formatters across requests (#1122)
refactor: switch to ContentBuilder result builder
docs: document fork sync and credential safeguards
chore: bump build version
```

## Change hygiene

- Inspect `git status` before editing and review the final diff. Do not revert pre-existing changes or commit generated build products, personal Xcode state, credentials, or signing material.
- Keep package resolution changes intentional; do not update dependencies incidentally.
- Do not print secret values during investigation. `docs/FORK.md` records inherited credential findings; consult that document rather than copying credentials into documentation or logs.
- App code is GPLv3 and translations are Apache 2.0 according to `README.md`; upstream contributions also require the documented CLA. Preserve license notices.
