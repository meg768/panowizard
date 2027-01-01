# PanoWizard — Current Project Context

Last reviewed: 2026-12-28.

This file contains current decisions, working conventions and unresolved issues.
Earlier investigations, build logs and superseded decisions remain in Git history.
The full pre-condensation version is available at commit `f27e785`.
Write project documentation in English; communicate with Magnus in Swedish.
Follow the current task and applicable AGENTS.md instructions for general rules.
Update existing sections instead of appending a narrative after each work session.
Keep this file around 250 lines; retain evidence and uncertainty for open issues.

Approval requirement (Magnus, 2026-11-19): discuss the solution first. Do not
generate or modify code, including prototypes/diagnostic code, before Magnus
explicitly approves implementation. Questions and feedback are not approval.
This is also saved in the global AGENTS.md instructions.

## Project and architecture

- Repository: https://github.com/meg768/panowizard; normal branch: `main`.
- Local checkout: `/Users/magnus/Documents/GitHub/panowizard` (2026-12-02).
- Magnus chose local `~/Documents/GitHub` for working repositories because NAS
  storage was too slow. Use the local checkout; old NAS copies are not the
  working source. This checkout was cloned from GitHub main (`e4adab4`).
- Native macOS app: SwiftUI/AppKit, Swift 6, Xcode 26.5, macOS 26.5 minimum.
- Xcode project: `PanoWizard/PanoWizard.xcodeproj`; shared scheme: `PanoWizard`.
- Bundle ID: `se.egelberg.panowizard`; developer team: `52A6FA9VB5`.
- Deliberately Apple Silicon/arm64-only. Do not add Intel/universal support or
  rebuild/replace the pinned OpenCV binaries without an explicit task.
- One in-process C++17/OpenCV engine behind a C bridge; no external stitcher.
- `PanoWizard/Vendor/OpenCV` contains the pinned OpenCV 5 headers and 11 dylibs.
  Xcode embeds/signs the libraries; no system OpenCV installation is required.
- SFTP uses Citadel 0.12.1 and pinned transitive packages in `Package.resolved`.
  Preserve package versions during unrelated builds; licenses are in Resources.
- App Sandbox and Hardened Runtime stay enabled. User-selected read/write,
  app-scoped bookmarks and outgoing network access are required.

Source map:

- `PanoWizard/PanoWizard/Application`: app/document lifecycle and menus.
- `Models`: project format, sources, masks, patches and adjustments.
- `ViewModels/AppModel.swift`: application state and workflows.
- `Services`: import, file access, stitching, retouch, export and publishing.
- `Views`: SwiftUI/AppKit UI and panorama viewers.
- `PanoWizard/OpenCVBridge/PanoramaBridge.cpp`: geometry, radiometry and blending.
- `PanoWizard/PanoWizardTests`: native hosted Swift Testing suites.
- `README.md`: product overview, build commands and repository layout.
- `docs/`: illustrated user help; avoid duplicating its full feature descriptions.

## Build, installation and distribution

Release 1.6 (Magnus, 2026-12-24): approved verification, check-in and upload,
then explicitly approved App Review submission. Submitted macOS 1.6
(202612242114) at 22:15 Stockholm time; App Store Connect confirmed
"1 Item Submitted" and "Waiting for Review". Submission ID:
`b9ad4e4b-c923-44b3-b4f9-55d7e0923284`. Magnus then explicitly requested
automatic publication upon approval. Changed to "Automatically release this
version" and saved on 2026-12-24 at 22:21 Stockholm time. Reloading confirmed
automatic release selected, manual release off, no scheduled date, and release
to all users immediately. Status remains Waiting for Review; Apple will
automatically publish after approval. This supersedes the earlier manual-release
decision; no further publication approval is required for this version.
App Review: `https://appstoreconnect.apple.com/apps/6819353008/distribution/reviewsubmissions/details/b9ad4e4b-c923-44b3-b4f9-55d7e0923284`.
App Store Connect confirms published 1.5 (202611161921);
the historical archive record identifies source commit `bbe4c92`. Version 1.6
includes the previously uncommitted Finder import, source-folder save defaults,
always-on HTML sidecar and HTML touch handling. Release notes: `docs/releases/1.6.md`.
Magnus confirmed iPhone pinch zoom works after the Tunaparken re-export on
2026-12-24. Known A/B seam limitations remain.
Release verification on 2026-12-24: 31 focused Debug tests passed across project
format/import and Little Planet suites; existing HTML gesture checks passed.
An initial Release test attempt stopped because that configuration does not
enable `@testable`; no product change was made for it. Evidence: `work/release-1.6/`.
Release source is `5efe2ea`, pushed with tag `2026-12-24-21-12`.
Archive 1.6 (202612242114), at
`~/Library/Developer/Xcode/Archives/2026-12-24/PanoWizard-1.6.xcarchive`, passed
deep/strict signature, arm64, sandbox and quarantine checks. Native archive-app
JPEG import and project/HTML save passed; the original JPEG hash is unchanged.
Gesture checks also passed against its generated HTML. App Store Connect 1.6
has updated description, release notes and review instructions; current review
status and release setting are recorded above.
A Mac Installer Distribution certificate was created with Magnus's explicit
approval. After Magnus approved macOS keychain access, Organizer validation
succeeded with the same eleven missing OpenCV dSYM warnings as earlier releases.
Organizer confirmed upload of 1.6 (202612242114) to Apple on 2026-12-24 at 21:25
Stockholm time, with the same eleven OpenCV dSYM warnings. App Store Connect
finished processing the build. Export compliance was saved consistently with
the existing SFTP release: standard encryption outside Apple's OS, no France
distribution. Package pins and SFTP implementation are unchanged from 1.5.
Before submission, TestFlight showed Ready to Submit. Build 202612242114 is selected and saved in
the 1.6 version record; reloading initially confirmed Prepare for Submission,
the selected build and manual release. On 2026-12-24 Magnus approved refreshing the
App Store screenshots for 1.6. Five actual, unedited screenshots from archived
1.6 (202612242114), each 2880 × 1800, replaced the older six-image set in the
English (U.S.) Mac version draft. Final order: Preview/Adjustments, Source Masks,
Retouch, Little Planet, Export. Reloading confirmed all five new filenames in
that order, the selected build, Prepare for Submission and manual release.
Old images remain in Apple's Asset Library, but are no longer in the 1.6 set.
Local screenshot originals:
`~/Documents/Codex/2026-12-24/ve/outputs/app-store-1.6/`.
No images were generated or edited to imitate the UI. Magnus accepted these
five screenshots before authorizing review submission.
2026-12-24 iPhone follow-up: Magnus reports jumping/jerky two-finger zoom at
`https://panorama.egelberg.se/2004/november/tunaparken.html`. HTTP/source inspection
confirms older HTML (Last-Modified 2026-11-02), using one shared drag pointer and
no `touchPointers`/pinch handling. This test does not validate the 1.6 viewer.
The original project is `iCloud/Mina filer/Panorama/2004/Tunaparken/panorama.pw`.
No viewer code or published panorama was changed during this diagnosis.
Magnus then approved re-exporting and replacing that exact Tunaparken URL,
explicitly without a backup. PanoWizard 1.6 (202612242114) exported the saved
panorama through a separate working project at `work/tunaparken-1.6/`; the
original project was not saved over. The existing start view and adjustments
were retained. Replaced only `/var/www/html/panorama/2004/november/tunaparken.html`
on verified host pi-apache. Public HTTP download matches the new export byte
for byte (SHA-256 `80fea80bfd935d6dcb9a9cd95bf6b150b99f221de4bc864b94d54c6e5d6851a6`),
and the gesture checks passed against that download. No old HTML backup was
created. Magnus tested the updated page on iPhone and confirmed "Nu funkar det!"
on 2026-12-24. No further viewer code change was needed for this case. Review
submission was still pending at this stage; later approval is recorded above.
2026-12-24: Magnus approved upgrading all old HTML panorama viewers, without
backups, then clarified the scope to `panorama.egelberg.se` only. Verified its
Apache DocumentRoot is `/var/www/html/panorama` (no symlinks). It contains 50
panoramas plus the gallery index: 49 older viewers were upgraded, Tunaparken
was already current. Copied the 1.6 interaction block from the verified export;
four oldest files retain their existing renderer with the readiness guard
adapted to that renderer. All bytes outside the interaction block, saved views,
navigation settings, gallery index and 50 JPEG thumbnails were verified
unchanged. All 50 control blocks passed syntax/gesture checks, and public HTTPS
range requests verified the exact new control block for every panorama. No
backups, app source changes, builds, commits or App Review submission were made
during the server upgrade.
Audit metadata and checks: `work/html-viewer-upgrade-20261224/`.

Use the native Xcode project and shared scheme. Build products and DerivedData
must be outside iCloud. The old repository `Build` symlink may contain stale
products; it is not the authoritative output location. Standard Xcode product
placement also keeps Swift package resource bundles beside the app.

Established local Release command:

```sh
xcodebuild -project PanoWizard/PanoWizard.xcodeproj \
  -scheme PanoWizard -configuration Release \
  -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath /Users/magnus/Library/Developer/Xcode/PanoWizardSFTP build
```

The resulting app is under that DerivedData directory's
`Build/Products/Release/PanoWizard.app`. Do not change package pins just to build.
Use Xcode Organizer for normal Archive, Validate and Upload; there is no custom
bundle/signing/distribution pipeline. Test commands are documented in README.

Magnus's standing installation request:

1. Preserve the previous `/Applications/PanoWizard.app` in a dated location
   outside the repository before replacement. Keep a usable rollback copy.
2. Copy the complete newly successful signed Release bundle to Applications
   using `ditto` or equivalent; do not substitute an older build after failure.
3. Verify installed version/build, equality with the built bundle and
   `codesign --verify --deep --strict /Applications/PanoWizard.app`.
4. Preserve unsaved user documents when closing/restarting the app.

Magnus manually controls `MARKETING_VERSION` before App Store release preparation.
Do not increment it during ordinary local builds or check-ins. The existing
Generate Build Metadata phase produces local timestamp build IDs (`YYYYMMDDHHmm`)
and the About timestamp without editing tracked source files. Minute resolution
means consecutive distribution builds need distinct build minutes.

Local cleanup (Magnus, 2026-12-27): moved all 18 identified local 1.5 app
bundles to the macOS Trash, including `/Applications/PanoWizard.app`, 15
installation backups and two older build copies. Verified original paths are
absent and all Trash copies retain their version/build. No PanoWizard was left
in `/Applications` by the cleanup. The two 1.6 build products in PanoWizardSFTP and
the 1.6 archive above remain, as do the older 1.1 checkpoints. Source, projects
and user settings were not changed. No other Mac was included in this cleanup.

Current local installation (Magnus, 2026-12-28): **1.6 (202612280020)** in
`/Applications/PanoWizard.app`, signed Release build with the capture-date
publication suggestion, separate Folder/Name fields and shared-ID migration fix
below. Verified bundle
equality with the Release product and deep/strict signature.
Previous installed archive build 202612242114 is
preserved at `~/Library/Developer/Xcode/PanoWizardBackups/20261227-publish-date-2321/`.
The preceding capture-date build 202612272321 is preserved in
`~/Library/Developer/Xcode/PanoWizardBackups/20261227-publish-folder-name/`.
The preceding Folder/Name build 202612272329 is preserved in
`~/Library/Developer/Xcode/PanoWizardBackups/20261228-project-publish-id-fix/`.
Before restarting, preserved the open unsaved panorama as
`~/Downloads/R0010054.pw` with its automatic HTML sidecar. The original JPEG was
verified unchanged. The App Store archive/review build remains 202612242114.

Historical local installation (2026-12-10): **1.5 (202612100029)**.
Signed Release build, installed/built equality and deep/strict signatures passed.
Latest follow-up: exported HTML tracks two touch pointers for pinch zoom,
keeps view direction fixed during pinch and resumes one-finger rotation without
a jump. Native Save generated the new HTML; Safari on Mac rendered it and
scroll zoom worked. Focused Node event tests passed against source and actual
export; these are synthetic gesture tests, not an iPhone browser test. Physical
iPhone verification was pending then; Magnus confirmed it on 2026-12-24 after
re-exporting Tunaparken (see current release record).
Evidence: `work/html-touch-zoom-20261210/`.
Previous 2307 app: `~/Library/Developer/Xcode/PanoWizardBackups/20261210-003155-html-touch-zoom/PanoWizard.app`.
Earlier follow-up: HTML is always saved with an available panorama; the opt-in
toggle and separate HTML Save… button are removed. Native UI verified Save,
Save As, replacement without another prompt (HTML mtime changed), and saving
a project without panorama without attempting HTML export. Evidence:
`work/always-save-html-20261209/`; the previous 2249 app is backed up at
`~/Library/Developer/Xcode/PanoWizardBackups/20261209-230813-always-save-html/PanoWizard.app`.
Finder Open With lists PanoWizard for JPEG/PNG. Native UI verified a 2:1 JPEG
opened from Finder, PNG import, a clear non-2:1 rejection, separate `.pw` saving
with HTML sidecar, and reopening the saved project with its visible panorama.
Original test JPEG/PNG hashes stayed unchanged. Evidence: `work/open-with-20261209/`.
Pre-change app: `~/Library/Developer/Xcode/PanoWizardBackups/20261209-224006-open-with/PanoWizard.app`.
Follow-up verified first Command-S defaults to the imported image's directory
and basename for Finder/Open and Add Equirectangular Image. Two distinct source
folders each received their `.pw` project and HTML sidecar without navigating
the Save panel. Original JPEG hashes were unchanged. This source-directory hint
is transient; saved projects continue using their project directory.
Evidence: `work/import-save-directory-20261209/`; prior 2242 app is backed up at
`~/Library/Developer/Xcode/PanoWizardBackups/20261209-225018-import-save-directory/PanoWizard.app`.

Previous baseline installation (2026-12-08): **1.5 (202612082236)**.
The green-mask blending experiment was reverted after a Trial B regression.
Signed Release build, installed/built equality and deep/strict signature checks
passed. Fresh B renders with identical inputs confirmed a softer transition
around the hand without the experiment; the edge is not completely invisible.
The experimental app is preserved under
`~/Library/Developer/Xcode/PanoWizardBackups/2026-12-08-223650-rollback-green-trial/PanoWizard.app`.
The unified New workflow and all checked-in changes remain in the installed app.

Previous workflow verification (2026-12-08): **1.5 (202612082153)**, built
from the local checkout with the unified New workflow. Signed Release build,
installed/built bundle equality and deep/strict signature verification passed.
Native UI verified both import buttons, multi-photo selection, hiding the
alternative after adding sources, JPEG panorama import into Preview without
Images controls, and rejection of non-2:1 input. A disposable imported project
was saved with embedded PNG data and its HTML copy. No full stitch/AI/publish
regression was run.
Previous installed app: `~/Library/Developer/Xcode/PanoWizardBackups/2026-12-08-215118-start-flow/PanoWizard.app`.

Last recorded Apple status, verified 2026-11-16, not a live status check:

- 1.4 was publicly available; submitted build 202611022209.
- 1.5 build 202611161921 was uploaded; review submission was still pending.
- Archive: `~/Library/Developer/Xcode/Archives/2026-11-16/PanoWizard-1.5-20261116-192014.xcarchive`.
- Later local exposure/Little Planet changes are newer than that uploaded build.
- Eleven warnings concern missing matching OpenCV dSYMs. They were also present
  in the validated 1.4/1.5 uploads; do not rebuild OpenCV merely to suppress them.

## Documents, sources and sandbox access

- `.pw` is a project package, UTI `se.egelberg.panowizard.project`.
- Project format remains **10**. Optional fields must preserve reading of older
  format-10 projects. Other format versions are rejected.
- Source-image projects reference external originals. Never silently copy/move
  original photographs into the package or alter them during experiments.
- The package stores masks, the full panorama, ordered retouch patches,
  adjustments and view/export metadata. Preserve these on Save As/reopen.
- 2026-12-08 (Magnus): File → New is the single project entry point. Empty
  projects offer Add Images… and Add Equirectangular Image… in the welcome view
  and sidebar. The latter imports an exact 2:1 PNG/JPEG into the same project,
  marks it as an imported panorama and opens Preview. JPEG is stored as PNG.
  The Images section is hidden for imported panoramas; the equirectangular
  choice is hidden once source photos have been added. File → New from Panorama
  and the welcome view's Open Existing Panorama are removed; use File → Open.
  This reuses the existing format-10 importedPanorama flag and processing tools.
  Signed Release build and focused native UI checks passed (see installation).
  Magnus reported successful THETA X JPEG import on 2026-12-09, including 11K
  (11008 × 5504). USB/Image Capture and download from RICOH360 Cloud both work
  in his workflow; camera uploads via home Wi-Fi or iPhone Personal Hotspot.
- 2026-12-09 (approved and verified): Finder Open With → PanoWizard accepts
  JPEG/PNG using the same exact 2:1 check as Add Equirectangular Image. File →
  Open also accepts these images. Import opens an unsaved project in Preview
  with source/stitch controls hidden and filename-derived title. Saving writes
  `.pw`, never the source image; readable image types are explicitly excluded
  from writable document types, and the system document detaches its image URL.
  Register images as alternate Viewer types; preserve the default image app.
  Finder matches file type, so non-2:1 images also show the menu entry but are
  rejected with the required ratio and actual dimensions. Format remains 10.
  First Save/Save As defaults to the imported image's directory and basename
  (Magnus, 2026-12-09), including import through Add Equirectangular Image.
- `source-access.json` is optional, project-specific app-scoped bookmark data.
  Restore access before source reads; retain active security scopes as needed.
- Recover inaccessible sources through a native folder Grant Access panel,
  checking all sources and deduplicating folder grants. Cancellation must not
  delete source references. Readable projects need no recovery panel.
- Save relevant grants with the project; do not create a global source registry
  or grant broader access automatically. Save As carries relevant grants.
- Bookmarks depend on local filesystem/app signing identity. Another Mac or
  account may need Grant Access again; do not promise portable access grants.
- Machine-specific grants, API keys and SFTP credentials must not be published
  with regression data. Existing historical tracked examples are not authority
  to add newly generated access grants.
- Each document instance uses isolated temporary files, even when project IDs
  match. Closing/resetting one window must not remove another window's assets.

## Panorama engine and mask semantics

The supported input is one complete overlapping horizontal fisheye ring,
with common image dimensions and shared lens parameters. Separate repair images
fill missing local coverage; they are not additional panorama rows. Do not add
case-specific source discovery or panorama-specific algorithm branches.

Pipeline: oriented TIFFs → optical support → SIFT/rotation RANSAC → shared lens
and camera optimization → horizon leveling → spherical projection → radiometry
→ GraphCut ownership → seam-local tone correction → detail-preserving blending.
Source orientation uses ImageIO followed by the user's quarter turns.

Create Panorama computes native output sampling from source dimensions and the
fitted lens (`outputWidth = 0`). Geometry, radiometry and seams are analyzed at
at most 4096 px wide; native source detail is rendered in bounded blocks.
The stored result is a full-resolution 2:1 PNG with alpha. Preview can use a
smaller display image. Original exports reuse the saved result without stitching.
Transparent pixels mean missing coverage; opaque black is ordinary scene content.
Never claim that stitching synthesizes missing content.

Current source-mask behavior (decision 2026-11-14; checked against code):

- Both ring and repair images use the optically valid source area for matching
  and alignment. User-painted red/green masks apply during rendering.
- Red Exclude forbids those source pixels from compositing. Green Include
  prioritizes source ownership; it does not guarantee ownership or exclude the
  rest of the source. Red wins where red and green overlap.
- Invert swaps marked/unmarked areas of the selected mask only, with Undo.
- Repair images are registered against the fixed ring/lens; they must not alter
  ring geometry. Automatic classification can choose incorrectly (see night A).
- Automatic gained a nadir-to-Repair heuristic on 2026-11-13 (`3d2a33f`);
  no equivalent zenith heuristic exists. Ring classification uses overlap-graph
  connectivity. The 2026-11-14 change moved painted masks out of registration.
- Masks are outside the alignment-cache key. Swift key:
  `unmasked-registration-v1`; C++ cache format: `8`. Do not change cache identities
  during unrelated cleanup. README's older claim that red masks affect geometry
  is superseded by this behavior.

Retouch is downstream of stitching. Newer enabled patches overlay older ones;
editing a patch reconstructs its source from patches below it, never itself.
Global adjustments apply after retouch and are shared by Preview and exports.
Creating a new panorama removes downstream patches only after the existing
confirmation flow. Reimport without new sources must retain existing results.

## Product decisions worth preserving

Navigation uses plain drag to pan/rotate, vertical scroll or pinch to zoom,
and pointer anchoring at gesture start. Horizontal-dominant scrolling is ignored.
Option-drag paints source/AI masks; Command-Option-drag erases. Plain drag must
not paint. Keyboard zoom/reset and existing cancellation/Undo behavior remain.

Little Planet (approved 2026-11-18/19):

- One large preview and one flat, always-visible panel with the exact labels
  **Zoom**, **Rotation**, **Tilt**, **Center**. No disclosure or look presets.
- Zoom spans 0–100%, default 50; zero maps to the positive 0.01 projection bound.
- Tilt changes vertical center: 0° planet, 90° sideways, 180° tunnel.
  Center changes horizontal direction (0–360°); Rotation turns around the center.
- Clicking the full 2:1 thumbnail sets Tilt and Center together. Reset restores
  defaults. Preview refines after slider gestures; export remains full resolution.
- The last successful PNG export stores optional `littlePlanetSettings` in the
  project (Zoom/Rotation/Tilt/Center). Normal Save persists them in `.pw`.
  Cancel, failed export and Reset alone do not overwrite the saved settings.
  No app-wide setting migration into unrelated projects. Old projects use defaults.

AI retouch (2026-11-19): use one editable Instruction field with reset; remove
Replace/Repair preset buttons. The API already takes only image, mask and active
instruction. Retain saved legacy mode/prompt fields for compatibility and restore
the existing patch's active instruction when editing. Default prompts are unchanged.
Signed Release build/install verified; native UI checked on a disposable A copy,
including editing/reset. No live AI generation was needed. Help text is updated.

Workflow direction (Magnus, 2026-12-09): his ordered panorama camera produces a
complete 2:1 equirectangular image. Intended flow: import that camera image →
retouch if needed → publish; source-photo stitching is unnecessary for that flow.
Do not let perfection of Trial A/B drive further mask work. Keep those cases as
known limitations; nadir-mask investigation and the proposed traffic-light
Exclude/Prefer/Include scheme are deferred, not solved or approved for coding.
Magnus was satisfied with an OpenAI retouch preview removing the tripod from
Trial A's tabletop; this is a practical alternative, not a general engine fix.
In another panorama he appended "The entrance is overexposed. Please fix" to
the default instruction and masked the whole entrance. The result looked very
good to him, but visibly changed architecture, removed a person and invented
outside detail. Treat it as generative reconstruction, not recovered highlights.
Code inspection confirmed only the editable Instruction is sent as the prompt;
there are no extra hidden preservation instructions. The default replacement
prompt asks to fill a missing area while also preserving geometry. Exposure-only
wording was discussed, but no prompt or code change was authorized or made.

Overlay rollback (Magnus, 2026-11-20): restore `pre-overlay` (`ed197fa`), which
is already HEAD/main. All Overlay code changes are preserved in Git stash
`eb0e7be841b51bc9c6c0525c93da4a115c5d27d5` ("Overlay work before restoring
pre-overlay 2026-11-20"). Do not resume implementation without new approval.
GitHub preservation (2026-11-22): the Overlay stash is also available as
`backup/stash-overlay-2026-11-20`; the older development stash as
`backup/stash-development-2026-10-14`. Both retain the original stash commit
structure and untracked-file parents. Separate mask work is preserved on
`codex/checkpoint-render-masks-2026-11-22` and
`codex/checkpoint-repair-masks-2026-11-22`; neither was merged into main.
OpenAI rejected the large panorama: longest edge must be <=3840, so the current
service could not meet Magnus's original-resolution requirement. Source/README
match the tag; only this context records the rollback. Signed Release build,
installation/signature/bundle equality and native project opening verified;
Overlay is absent from the sidebar. Evidence: work/pre-overlay-restore-20261120/.

Publishing/export:

- 2026-12-28 (Magnus, approved; reproduced in the app and project files):
  Snickarboa and Tunaparken share an existing project UUID. Legacy local
  publication preferences keyed only by UUID had copied Tunaparken's destination
  into Snickarboa. Removed automatic legacy destination lookup and migration;
  opening Publish now reads only that document's saved target or suggests a
  target from its own name/date, without mutating the document. Preserve explicit
  document targets, including the root folder. Corrected only Snickarboa's saved
  target to `2009/03/snickarboa.html`; its disk location under `2008/Snickarboa`
  was retained. Backups: `~/Library/Developer/PanoWizardCheckpoints/20261228-publish-destination-fix/`.
  Verified unchanged other project data and Tunaparken, 31 focused project/SFTP
  tests (including shared-ID collision regression), signed Release build, and
  native reopened Publish fields. No live upload. Evidence:
  `work/publish-id-fix-20261228/`.

- 2026-12-27 (Magnus, approved): new publication destinations suggest
  `YYYY/MM/filename.html` from the imported panorama's EXIF/TIFF capture date or
  the first available source-image capture date. Keep destinations saved in the
  document and allow manual editing. With no capture date, suggest only the
  filename; do not substitute today's date. Imported panoramas now retain an
  optional `captureDate` in format 10, including across JPEG-to-PNG conversion
  and project reopen. Older imports without this metadata require reimporting
  the original image to obtain its date. No credentials or public URL defaults
  were changed. Verified 29 focused project/SFTP tests, signed Release build,
  and native dialog suggestion `2026/12/R0010054.html` from the original JPEG.
  No live upload was performed. Evidence: `work/publish-date-20261227/`.

- 2026-12-27 (Magnus, approved and verified on pi-apache): published panorama
  paths use `YYYY/MM` with place subfolders retained. Old month-name URLs redirect
  permanently, including thumbnails and `server.egelberg.se/panorama/` links.
  The server gallery displays Swedish month names; Sankt Gertrud remains directly
  under `2011/` until its month is known. Removed empty `2005/lund` and `2026/12`.
  Verified all 50 gallery entries, 302 HTTP checks and unchanged panorama content
  after relocation. These are server changes; native app/exporter code was not
  changed. Server configuration and recovery details: `/etc/apache2/CONTEXT.md`.

- 2026-12-09 (Magnus, supersedes the 2026-12-02 opt-in preference): always
  create or replace `<project-name>.html` beside the `.pw` when saving a project
  with an available panorama. Save/Save As/save before closing all use the same
  synchronous path, HTML size, JPEG quality, navigation, patches and adjustments.
  Remove the Save panorama with project toggle and the separate HTML Save…
  button; the retired global preference is ignored. Publish remains available
  with its normal overwrite prompt. Automatic HTML replaces existing files
  without an overwrite prompt. A folder may need one initial sandbox grant;
  preserve grants in project access bookmarks. A project without a panorama
  still saves normally without HTML. Report HTML export failure separately if
  the `.pw` was saved successfully. Project format remains 10.

- Self-contained HTML supports full native results using tiled WebGL textures;
  size and JPEG quality are independent choices. Original size is the default.
- 2026-12-10: Magnus reports zoom/pinch working on Mac but failing on iPhone.
  Magnus approved fixing the exported HTML. The old shared drag pointer lacked
  two-finger distance tracking; a focused event test reproduced failure to zoom.
  PanoramaExporter now tracks touch pointers, uses their distance for FOV,
  handles finger handoff/cancellation and suppresses duplicate Safari gesture
  zoom while touch pointers are active. Mouse/wheel/desktop gesture behavior
  remains covered by the focused tests. Magnus confirmed working iPhone pinch
  zoom on the re-exported Tunaparken page on 2026-12-24. Existing HTML embeds its
  own viewer code and must be regenerated/republished to receive this change.
- 2026-12-27 (Magnus, supersedes the combined Filename field): Publish has
  separate **Folder** and **Name** fields, e.g. `2026/12` and `R0010054.html`.
  Folder is relative to Remote Directory; empty means its root. Name accepts no
  folders and adds `.html` if omitted. Date suggestions populate Folder. Existing
  project destinations, thumbnail pairing and overwrite behavior remain.
  Verified nine focused SFTP tests, signed Release build and the installed
  dialog after reopening `R0010054.pw`. A second unsaved copy was preserved as
  `~/Downloads/R0010054-before-restart.pw` before restarting. No live upload.
  Evidence: `work/publish-fields-20261227/`. Destination metadata lives in the
  project with normal dirty/Save behavior; credentials remain local.
- HTML plus its 640 × 360 JPEG thumbnail are mandatory for Publish. Ask once
  about replacing existing HTML; the corresponding JPEG follows that decision.
  Retain hidden staging, recovery and clear partial-failure reporting.
- Public web base URL is optional; do not guess one from an SFTP server path.
- First-use SSH host keys require approval; changed keys stop the connection.
  Local UserDefaults credential storage was explicitly requested; do not copy
  those credentials into project metadata, documentation or Git.
- PSD export is 8-bit sRGB: base panorama plus separate patch layers, disabled
  patches hidden, adjustments reflected in layers and flattened preview.

## Fixtures, help and verification

- `panos/A`: current night case, five Nikon D80/Sigma 8mm NEFs.
- `panos/B`: daylight case, nine Nikon D70 JPEGs with saved masks/assets.
- `panos/C`: Tuscany project and sources, versioned and pushed on 2026-11-22;
  retained in place during the pre-overlay rollback and excluded from the Overlay-code stash.
- These differ from bundled `examples/A–H`; the old Desktop A–Z suite is gone.
  Never infer which scene is meant from the letter alone.
- Magnus explicitly approved public GitHub publication of A/B originals,
  project data and image metadata. Keep case folders intact and use copies for
  experiments. Desktop copies do not synchronize with Git automatically.
- `panos/README.md` explains the snapshots; exclude local bookmarks.
  Magnus opted out of separate checksum manifests (2026-11-19).
- A now saves source 5 as Repair Image. Its stored 8484 × 4242 result matches
  the verified repair-role diagnostic byte-for-byte, including the known hard
  sky seam and 40 uncovered pixels. It is a failing regression case, not a fix.
- Help: https://meg768.github.io/panowizard/ (`docs/`, Pages from main).
- `.github/workflows/examples.yml` packages tracked `examples/` on main pushes.
  Help → Download Examples uses the `Examples` release's `examples.zip`.
  Keep editable originals; do not maintain a second committed ZIP/copy.
- No bundled Open Example Panorama; distribute examples through Help download.

Build success and synthetic tests do not establish visual panorama correctness.
Use real images and inspect geometry, seams and color separately. Preserve
originals and distinguish verified results from hypotheses. The project-specific
recorded preference is automated regression runs only on explicit request;
build checks and focused manual verification remain appropriate. Explicit task
verification requirements take precedence. Real-fixture and local-SFTP test
switches are documented in README/TestSupport; they are not default live actions.

Exposure robustness fix (2026-11-17): `exposureGains` retains neutral gains for
channels with fewer accepted pair equations than imageCount−1 unknowns, or when
`cv::solve` returns false. Supported systems retain the existing SVD calculation,
filtering and gain clamp. Geometry/masks were unchanged. Night A completed at
8500 × 4250; B's 8504 × 4252 engine output matched its pre-change reference with
zero changed pixels/max channel difference 0. This verified exposure robustness,
not defect-free geometry. Reproduction harness/rasters: `work/exposure-fix-20261117/`.

## Open issue: Trial A tabletop/tripod ghosting — 2026-12-08

This is **not** `panos/A` or the night-roof case. User project:
`~/Library/Mobile Documents/com~apple~CloudDocs/Mina filer/Panorama/Trial/A/panorama.pw`.
Six Nikon D70 JPEG sources; green masks on images 5 and 6. Source 6 contains
clean tabletop under its green mask, but tripod-shaped ghosts remain in Preview.
A fresh native-app stitch of a whole-folder copy, retaining the masks, reproduced
the ghosts at 100% coverage; original project/photos were left untouched.
Saved reproduction: ignored `work/trial-A-shadow-20261208/A-copy/`.

Code inspection: `graphCutLabels` applies protected-mask ownership, but
`centerWeightedComposite` mixes all valid sources and subsequent tonal blending
can reintroduce tripod ghosts. Magnus approved an experiment ("Prova"): use the
narrow owned composite in green areas and fade outside. It removed A's tripod
contours at 100% coverage but emphasized source 6's brighter tabletop/reflection.
It also worsened Trial B's hand/background boundary, so it was reverted from both
source and installed app on 2026-12-08. A remains unresolved; do not reinstate
this experiment as a general fix. Geometry/cache/radiometry were unchanged.
Latest user state (2026-12-08, after the above experiment): source 6 now has
red Exclude everywhere except a central clean-tabletop patch. Verified stored
alpha is 1 outside and 0 in the unpainted center; the exclusion is read correctly.
There is no green mask on source 6; the remaining green mask is on source 4's
mouse/hand area. Do not analyze this state as the earlier green-on-5/6 snapshot.
Excluding the rest of the nadir only permits the central patch; it does not force
replacement of valid tripod pixels in ring views. The seam-mask setup suppresses
Repair/automatic-nadir ownership unless protected, while retaining gap filling.
Original project and source files were only read during this check.

Baseline A: `work/trial-A-shadow-20261208/before.png`; trial A result is in
`work/trial-A-shadow-20261208/A-copy/`. Trial source is preserved in
`work/trial-B-hand-20261208/PanoramaBridge-green-trial.cpp`.

## Regression case: Trial B hand/background transition — 2026-12-08

User project: same Trial folder as A, under `B/panorama.pw`. Ten Nikon D80 PNG
sources, image 2 disabled. Green masks on images 4 (arm/hand) and 9 (person),
red masks on disabled image 2 and enabled image 7. Do not confuse with `panos/B`.
A fresh native render with the green experiment matched the user's saved result
byte-for-byte, including the cutout-like background around the outstretched hand.
A fresh render without it, using identical photos/masks/enabled states, produced
a softer transition. Both have 99.44% coverage and 208,198 uncovered pixels.
The remaining hand boundary is still visible; this is not a complete mask fix.

The experiment is reverted; the app is left showing only the B-copy result for
comparison. Original project, sources and masks were verified unchanged.
Ignored evidence: `work/trial-B-hand-20261208/` contains `with-green-trial.png`,
`without-green-trial.png`, `user-result.png`, and `B-copy/`. Any future A fix must
also preserve or improve B's transition. No new algorithm was attempted here.

## Open issue: night A zenith/roof seams — 2026-11-19

Target: continuous roof and smooth zenith transition without manual masks.
Magnus accepts correcting an Automatic role choice, but Repair Image must also
produce a usable transition. Investigation was deferred; no motor fix is made.

Verified with original oriented rasters, fresh alignment and no painted masks:

- All five Automatic sources are classified as ring images and show a displaced
  roof edge. The same defect exists in the saved 2026-11-17 exposure render;
  no earlier repair of this particular roof seam has been established.
- Omitting source 5, zenith `2007-09-25 22-50-36.nef`, gives a continuous roof at
  8484 × 4242, 89.190163207% coverage (3,890,366 uncovered pixels).
- Keeping source 5 explicitly Repair Image also gives a continuous roof at
  8484 × 4242, 99.999888855% coverage (40 uncovered pixels). Supplemental
  registration accepts 365/623 matches, but a hard tonal sky boundary remains.
- Removing/changing zenith affects both geometry participation and compositing;
  these comparisons alone do not isolate the cause of the original roof step.
- Instrumenting `contentAdaptiveBlend` at 4096 × 2048 shows a smooth transition
  in `centerWeightedComposite`, while the combined detail-preserving result
  retains a hard edge following zenith ownership. The edge is already present
  before the final `structureResult` mix. Bypassing that mix alone is not a fix.

The remaining tonal defect is localized to tone/detail blending. No corrective
algorithm has been implemented/validated; do not describe this as solved or
blame capture parallax without evidence. Retain ring geometry and photographed
edge detail when testing a focused correction. Do not resume unrelated trials.

Local reproduction material (ignored; not installed product changes):

- `work/A-zenith-seam-20261119/`: diagnostic engine copy, stage dumps and logs.
- `work/exposure-fix-20261117/`: oriented A/B rasters and native harness.
- Chat artifacts: `/Users/magnus/Documents/Codex/2026-11-17/fo/outputs/`:
  `panowizard-A-zenith/`, `panowizard-A-repair-seam/`, `panowizard-exposure/`.
  Repair-seam comparison crops use gamma 2 to reveal the dark boundary;
  they are diagnostic views, not candidate fixed renders.
