# Xcode Cloud

Xcode Cloud builds the `Aidoku` target. Only the product/target mapping is
stored in this repository
(`Aidoku.xcodeproj/xcshareddata/xcodecloud/manifest.json`). The workflow
itself — start conditions, actions, and post-actions — lives in App Store
Connect and is not versioned here. The enabled workflow is named
`Testflight Internal`; the disabled `Default` workflow is not used.

## Internal TestFlight workflow

Use the workflow that archives and distributes to internal TestFlight
(currently `Testflight Internal`) with the settings below. It builds every
change that can affect the app and uploads the archive to an internal
TestFlight group; documentation-only changes do not start a build.

### General

- Repository: `maman/Maidoku`
- Project: `Aidoku.xcodeproj`
- Scheme: `Aidoku`
- Platform: iOS
- Xcode: `27.3 beta 2`
- macOS: `27.3 beta 2`

### Start condition

- Type: **Branch Changes**
- Branches: **Custom Branches** → `main`
- **Auto-cancel builds**: on
- **Files and Folders**: **Custom Conditions**
- Mode: **Start a build**

Add these conditions (and apply the same rule to any Pull Request Changes or
Tag Changes condition on the workflow, or remove those conditions):

| Match | Value |
| --- | --- |
| Any File | `Aidoku` folder |
| Any File | `AidokuTests` folder |
| Any File | `Aidoku.xcodeproj` folder |
| Any File | `ci_scripts` folder |
| Filename | `.swiftlint.yml` in any folder |

Xcode Cloud monitors a selected folder recursively. Leave `README.md`,
`docs`, `LICENSE`, `AGENTS.md`, and `.github` out; changes to those paths alone
must not start a build. A Manual Start condition still lets you build any
commit on purpose. Because this is an allowlist, add any new top-level build
input to it so its changes are not silently skipped.

With this rule:

- A README/docs-only push produces no build run.
- A push that changes app code, tests, project/package resolution, Xcode Cloud
  scripts, or the lint configuration starts a build.
- A push that mixes documentation and code starts a build.

To skip a build for an exceptional commit, put `[ci skip]` in the commit
message instead of changing the workflow.

If the folder picker will not accept `Aidoku.xcodeproj` as a folder, replace
that one condition with **Filename** matchers for `project.pbxproj` and
`Package.resolved` in any folder, plus a **File Extension** matcher for
`xcscheme` in any folder.

### Archive action

- Action: **Archive**
- Scheme: `Aidoku`
- Platform: iOS
- Deployment Preparation: **TestFlight (Internal Testing Only)**

### Post-action

- Type: **TestFlight Internal Testing**
- Artifact: the iOS archive from the archive action
- Groups: the internal TestFlight group that should receive every build

Internal testers do not require Beta App Review. Create the group under
TestFlight → Internal Testing in App Store Connect before selecting it in the
workflow.

### Xcode 27.3 workaround

The workflow uses **Xcode 27.3 beta 2** with **macOS 27.3 beta 2**.

Xcode 27.0–27.2 in Xcode Cloud fail the archive export for apps that use
`com.apple.developer.user-fonts` with `app-usage`:

```text
Automatic signing cannot update bundle identifier "app.aidoku.Aidoku-m".
Automatic signing cannot update your registered bundle identifier to enable
Font Enumeration.
```

This happens even when the App ID has the Fonts capability enabled; no
additional App ID checkbox is required. Xcode 27.3 beta 2 completed the export
successfully in this repository. Xcode 26.6 cannot compile the project because
it uses `ContentBuilder` and newer Swift language features.

Keep the workflow on Xcode 27.3 beta 2, or a later Xcode 27.3+ release, until
Apple fixes the 27.2 export path. When a stable 27.3 or later is available,
switch to it, run a source-change build, and confirm the TestFlight build is
`VALID` and `IN_BETA_TESTING`. If you must return to 27.2, request the Font
Enumeration entitlement for the App ID from Apple, or temporarily remove
`app-usage` from `Aidoku/Aidoku.entitlements`; removing it disables listing
user-installed fonts.

## Apply the settings

The current `Testflight Internal` workflow already has the start condition, the
internal-only archive action, and the Xcode 27.3 beta 2 environment. Use these
steps when recreating it, and confirm the TestFlight post-action and group in
the editor.

In App Store Connect:

1. Open the Maidoku app, select the **Xcode Cloud** tab, then **Manage
   Workflows**.
2. Open the workflow that handles internal TestFlight (or create it if it does
   not exist).
3. Update **General**, **Start Conditions**, **Actions**, and **Post-Actions**
   using the values above.
4. Save the workflow.

In Xcode, the same editor is available from the Report navigator: open the
**Cloud** tab, Control-click the workflow, and choose **Manage Workflows**.

## Verify

1. Push a commit that only edits `README.md` or `docs/`. Confirm the workflow
   creates no new build run.
2. Push a commit that changes a file under `Aidoku/`. Confirm Xcode Cloud
   archives the app, the internal TestFlight group receives the build, and the
   build appears in TestFlight as `VALID` / `IN_BETA_TESTING`.
3. If the archive succeeds but TestFlight does not receive the build, check
   the post-action and the internal tester group in App Store Connect.

## Automate the start condition (optional)

The App Store Connect API can read and update workflows, but it does not
expose TestFlight post-actions; those must be set in Xcode or App Store
Connect.

1. `GET /v1/ciProducts` and then `GET /v1/ciProducts/{id}/workflows` to find
   the workflow.
2. `GET /v1/ciWorkflows/{id}` and keep the existing `source` and `autoCancel`
   values.
3. `PATCH /v1/ciWorkflows/{id}` with the updated branch condition:

```json
{
  "data": {
    "type": "ciWorkflows",
    "id": "<workflow-id>",
    "attributes": {
      "branchStartCondition": {
        "source": {
          "isAllMatch": false,
          "patterns": [{ "pattern": "main", "isPrefix": false }]
        },
        "autoCancel": true,
        "filesAndFoldersRule": {
          "mode": "START_IF_ANY_FILE_MATCHES",
          "matchers": [
            { "directory": "Aidoku" },
            { "directory": "AidokuTests" },
            { "directory": "Aidoku.xcodeproj" },
            { "directory": "ci_scripts" },
            { "fileName": ".swiftlint.yml" }
          ]
        }
      }
    }
  }
}
```

`START_IF_ANY_FILE_MATCHES` starts a build when any changed file matches one
of the matchers. The other mode, `DO_NOT_START_IF_ALL_FILES_MATCH`, skips a
build only when every changed file matches and is the better choice if the
rule later becomes a documentation denylist.
