# Fork log: CleanFrame on a Samsung QE55Q80B

This fork of [nthnclrk/CleanFrame](https://github.com/nthnclrk/CleanFrame) is used as the home interface
for a Samsung TV that is **not** The Frame. This file records every step taken on the fork and for the
installation, in the order it happened.

Private values (IP addresses, DUID, certificates, passwords) are deliberately **not** recorded here because
the repository is public. This follows the rules in the upstream `AGENTS.md`.

## Starting point (2026-12-11)

| Item | Value |
| --- | --- |
| TV | Samsung **QE55Q80BATXXH** (Q80B, 2022 model year) |
| Firmware | **T-PTMDEUC-1722.1**, BT-S |
| Expected Tizen version | 6.5 (2022 model year), above CleanFrame's 5.0 installation floor. Not yet read from the device. |
| Computer | Linux, on the same network as the TV |
| Developer Mode | Already enabled on the TV, Host PC IP = the Linux computer |
| Signing tool | Apps2Samsung (provisions Samsung certificates itself, supports "Custom WGT File") |

The upstream reference TV is a The Frame LS03D running Tizen 9.0. The Q80B is a different device; everything
device-specific is treated as **untested** until it is confirmed on screen.

## Step 0 – Fork created

- Forked `nthnclrk/CleanFrame` (main branch only) to `Zogl/CleanFrame` through the GitHub web interface.
- Changes are committed one at a time through the GitHub web editor, so each change stays traceable in the
  commit history.
- The first two commits were written in German; the documentation was translated to English afterwards
  (`docs/fork-protokoll-de.md` was renamed to `docs/fork-log.md`).

## Step 1 – Repository cloned and checked (cloud workspace, no TV contact)

- Cloned the upstream state (version 0.7.0 according to `package.json`).
- Read `README.md`, `AGENTS.md`, `docs/for-agents.md` and `docs/agent-tv-setup-guide.md`.
- Ran `npm ci` and `npm run check`: lint, source checks and 10/10 synthetic device tests passed.
- Ran `npm run check:public`: no proprietary fonts in the repository.

## Step 2 – Own app identity

The upstream identity `nClrkHome1.FrameHome` belongs to the original author and is **not** used.
A new random identity was generated for this fork:

| Field | Value |
| --- | --- |
| Package ID | `Du3XNYXC92` |
| App ID | `Du3XNYXC92.CleanFrame` |

The source `app/config.xml` is unchanged, because the upstream checks in `scripts/check.py` expect it.
The fork's identity is written into the manifest only at packaging time, using the same mechanism
(`override_identity`) as the official `scripts/package.py`. At runtime the app reads its own ID from Tizen
(`app/device.js`), so it still hides itself from its own app list under the new ID.

## Step 3 – New script `scripts/export-personal.py`

The upstream `scripts/package.py` signs through a local Tizen Studio installation. Here Apps2Samsung does the
signing, so an **unsigned** package with the fork's own identity is needed. The new script:

```sh
npm ci
python3 scripts/export-personal.py Du3XNYXC92
# -> dist/CleanFrame-Du3XNYXC92-unsigned.wgt
```

- includes only the freely licensed fonts (Manrope, Geist, Newsreader),
- sets the package and app ID in the manifest and verifies the result,
- adds `LICENSE` and `THIRD_PARTY_NOTICES.md`,
- never connects to a TV and needs no credentials.

`.wgt` files are excluded by `.gitignore`; the package is rebuilt each time.
First build on 2026-12-11: `CleanFrame-Du3XNYXC92-unsigned.wgt`, about 15.8 MB. Rebuilt from a fresh clone
of the fork; `npm run check` passed.

## Step 4 – Install CleanFrame with Apps2Samsung

1. Computer and TV switched on, TV in Developer Mode (Host PC IP = this computer).
2. Start Apps2Samsung (current version) and select the TV.
3. Choose **Custom WGT File** and select `CleanFrame-Du3XNYXC92-unsigned.wgt`.
4. Click **Install**. Apps2Samsung signs the package with its Samsung certificate for this TV.
5. On the TV: **Apps** → open CleanFrame.

Status: _open._

## Step 5 – Visual check on the TV

Check with the remote and record the results here:

- [ ] App starts; wallpaper and clock appear
- [ ] Arrow keys, OK and Back work
- [ ] Settings → Apps: installed apps are discovered
- [ ] An app (e.g. Netflix or YouTube) launches from CleanFrame
- [ ] Settings → Samsung → Inputs: HDMI sources are discovered

## Step 6 – Only link apps that are installed (2026-12-11)

**Observed on the TV:** CleanFrame installed and opened, but Home showed shortcuts for apps that are not
installed. Upstream's default Home is a fixed list from the reference owner (Stremio, Netflix, Disney+,
YouTube, Apple TV, Prime Video, ABC iview, SBS On Demand, Apple Music). The installed-app list was only read
when the Apps or Arrange screens were opened.

**Change in `app/main.js`:**

- On launch, CleanFrame now reads the installed-app list from the TV (`tizen.application.getAppsInfo`,
  only when the Tizen API exists, so the browser preview is unchanged).
- The first successful, non-empty result removes every Home shortcut and recent entry whose app is not
  installed, keeps the order of the rest and saves the result (`pruneHome`).
- If none of the Home shortcuts are installed, Home is filled with the first installed apps (up to nine),
  in the TV adapter's ranking.
- A failed or empty read changes nothing. The check runs once per launch and only from the Home view, so it
  never edits the list while the Arrange editor is open.

**Tests:** a new section in `scripts/check-browser.mjs` covers removal, order, the fallback and the failure
case. `npm run check` and `CLEANFRAME_PUBLIC_FONTS=1 npm run check:browser` passed (425 checks). Chromium
was run from the system Chrome because the Playwright download host was not reachable from the workspace.

**To verify on the TV:** after updating, Home shows only installed apps.

## Deliberately not done

- **No change to the native Home button or startup behaviour.** The helper in `scripts/native-home/` is tied
  to the reference device (The Frame, Tizen 9), undocumented, and can break normal Home behaviour. That would
  be a separate step needing its own explicit approval.
- No factory reset, no firmware downgrade, no root.
