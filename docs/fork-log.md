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

## Step 7 – Art Mode only on The Frame, Samsung Home in the control row (2026-12-11)

The Q80B has no Art Mode, so the upstream "Art Mode" control did nothing useful. The route back to
Samsung's own launcher (Smart Hub, app `com.samsung.tv.csfs`) was only reachable through
Settings → Samsung.

**Change in `app/device.js`:** new `FrameDevice.frame()` decides whether the TV is a The Frame:

1. Read the model code (`webapis.productinfo` when present, otherwise
   `tizen.systeminfo.getCapability('http://tizen.org/system/model_name')`).
2. A model code containing `LS0x` (e.g. QE55LS03B, QA55LS03D, UE55LS03N) is a Frame; any other readable
   Samsung model code (e.g. QE55Q80BATXXH) is not.
3. If no usable model code is available, the presence of Samsung's Art Mode app (`org.tizen.art-app`)
   decides. In the browser preview the answer is unknown and Art Mode stays visible.

**Change in `app/main.js`:** the control row (top right) is now Art Mode (Frame only) · All apps ·
**Samsung Home** · Settings. Samsung Home launches Smart Hub. The existing entry under Settings → Samsung
stays.

**Tests:** new browser section covers non-Frame, Frame and both fallback cases and the Smart Hub launch; the
control-geometry check now expects four controls. `npm run check`, `npm run check:tools` and
`CLEANFRAME_PUBLIC_FONTS=1 npm run check:browser` passed (430 checks).

**To verify on the TV:** Art Mode is gone, Samsung Home opens Smart Hub.

## Step 9 – "Sources" (HDMI inputs) in the control row (2026-12-11)

Requested after deciding to run CleanFrame together with Vetro (Vetro handles Home button, autostart and
root via its custom-launcher mode; CleanFrame stays the on-screen launcher). Vetro's launcher has immediate
access to the TV's sources, and CleanFrame should have the same.

CleanFrame already had full HDMI-input support in `app/device.js` (`sources`, `setSource`, `cancelSource`),
but it was only reachable under Settings → Samsung → Inputs.

**Change in `app/main.js`:**

- The top-right control row now has a **Sources** control: Art Mode (Frame only) · All apps · **Sources** ·
  Samsung Home · Settings. It opens the existing Inputs screen directly (`openInputs(true)`), lists the TV's
  HDMI inputs and switches to one.
- The Inputs screen's Back button now returns to Home when opened from the control row, and still returns to
  Samsung when opened from Settings → Samsung → Inputs (`detailDest`). The Settings → Samsung → Inputs entry
  stays.
- Added a Sources icon.

**Tests:** new browser section covers the control being present, opening the inputs screen, listing the
discovered inputs and returning to Home; the control-geometry check now expects five controls. `npm run check`
and `CLEANFRAME_PUBLIC_FONTS=1 npm run check:browser` passed (434 checks).

**To verify on the TV:** the control row shows Sources; it lists the real HDMI inputs and switches to one.

## Running with Vetro (plan)

Decided: install Vetro (self-roots via Developer Mode on 127.0.0.1) and use its **custom launcher** mode to
put `Du3XNYXC92.CleanFrame` on the Home key and on power-on. Vetro closes Samsung's Home process
(`app_launcher -k`) after each Home press but never disables the package, so boot stays safe and Samsung Home
is one press away (CleanFrame's Samsung Home control). This replaces the native-home helper below for Home and
autostart. Vetro and CleanFrame are both MIT-licensed; no Vetro fork is needed because Vetro is used as
published. A QN90B (QE55QN90BATXXH, 2022, Tizen 6.5, firmware T-PTMDEUC-1720.7) reports custom-launcher mode
working — same generation and almost the same firmware branch as this QE55Q80B (T-PTMDEUC-1722.1).

## Step 10 – Home remap + autostart via CleanFrame only (recon stage, on the PC)

Decision: Vetro's root is **not available on this TV's firmware**. Vetro's own docs say to assume no root on
2022 TVs on 1722.0/1722.1, and a QN90B on 1722.1 failed; this TV is a QE55Q80B on T-PTMDEUC-1722.1. Firmware
cannot be reverted. So Vetro's custom-launcher path (which needs root) is out, and we try the CleanFrame-only
native route (Step 8 mechanism) instead: it runs as the SDK user over the existing SDB developer connection,
without root. Whether Tizen 6.5 / 1722.1 still allows an SDK-user write of the Home operation, home app id and
autostart flag is unknown, so the first step is read-only.

**Stage A – read-only recon (no changes):** `scripts/native-home/recon.sh` is run on the TV from the PC with
Claude Code. It only reads: SDK-user identity, firmware, Tizen version, .NET runtimes, the native libraries
the helper needs, the relevant vconf keys (`db/appfw/home_appid`, `startup_appid`, `booting_appid_backup`,
`db/first_screen/type`, `db/menu/smart_hub/ontvsetting/auto_start`), the CleanFrame package dir and the vconf
store permissions. It changes nothing.

Next stages are decided from the recon output and are NOT started yet:
- Stage B: save the original values privately in `.local/` as the rollback baseline.
- Stage C: build the helper for this firmware/app id and test **restore** before any apply.
- Stage D: apply (Home operation + home app id + autostart), then physical checks (Home from a streaming app,
  cold power-on, Samsung Home via CleanFrame's Samsung Home control).
Restore the original values before ever uninstalling CleanFrame or changing its app id.

Recon output and results will be recorded here by the Claude Code session on the PC (no IPs, DUID or other
private values).

### Stage A result (2026-12-11, on the PC) – native route not available on this TV

**Tools:** Tizen Studio 6.1 CLI installed locally; `sdb` 4.2.25 (the version the setup guide notes worked on
another Samsung where the newer build did not). `sdb connect` and `sdb devices` succeed; the TV reports
`device  QE55Q80BATXXH`.

**Device capability (`sdb capability`, no private values):** Tizen 6.5, product_version 4.0, `cpu_arch armv7`,
`architecture 32`, `sdbd_version 2.2.31`, `sdbd_plugin_version 3.8.5_TV_REL`, `sdk_toolpath
/home/owner/share/tmp/sdk_tools`, `profile_name tv`. Restrictive flags: `sdbd_rootperm disabled`,
`intershell_support disabled`, `appcmd_support disabled`; `pkgcmd_debugmode enabled`,
`netcoredbg_support enabled`, `multiuser_support enabled`.

**`recon.sh` could not run.** `sdb push scripts/native-home/recon.sh /tmp/cf-recon.sh` is refused with
`You cannot push files to this path` (no file is created). Plain `sdb shell <cmd>` returns `rc=0` but **no
output at all** for every command tried (`id`, `echo hi`, `0 help`, `0 vconftool get db/appfw/home_appid`) —
consistent with `intershell_support disabled`. So the vconf Home/autostart values cannot be read over the
plain shell. Pushes to the SDK toolpath (`/home/owner/share/tmp/sdk_tools`) do work.

**SDK-user route (`run.py`) is refused by sdbd.** Using a private adapted runner (model guard set to this TV,
compiled-DLL push skipped) to run the read-only `inspect` mode, the `0 appinstall` package-name command
transport returns shell `rc=1` with stderr `closed` and no reverse callback. No code runs as the SDK user
through this route. This matches the earlier QE43NU7099 report (PR #8), where `0 help`/`id`/`vconftool`
returned `closed` over the same route. (First attempt also hit this; a later retry found the TV asleep in
Art Mode and off the network — the setup guide warns Art Mode/sleep drops SDB — and succeeded after the owner
woke it, giving the `closed` result above.)

**Conclusion.** On QE55Q80B / T-PTMDEUC-1722.1 / Tizen 6.5, neither the plain SDB shell nor the SDK-user
injection transport can read (let alone write) the native Home/autostart settings. The helper's
query/apply/restore all depend on this same transport, so **Step 8 (Home remap + autostart) is not achievable
on this TV with the known no-root methods**; Vetro root was already ruled out above. No further native stages
(B–D) are attempted.

**Device state:** nothing was changed, installed, uninstalled, written or launched. No Home button, autostart
or vconf write occurred. Two inert, never-executed helper copies (`cfhi-*.sh`) were staged by the failed
`inspect` attempts in the SDK's own temporary toolpath; they run nothing and are cleared by normal SDK/device
cleanup. All device-specific files (IP, SDB symlink, adapted runner) stay in ignored `.local/`.

## Step 8 – Home button and power-on (planned, not started)

Requested: the remote's Home button should open CleanFrame, and CleanFrame should open when the TV starts.
Samsung offers no setting for this. It needs the undocumented native change in `scripts/native-home/`,
which sets the Home operation, the Home app setting and autostart **together**. Status and constraints:

- The helper is guarded to the upstream reference firmware and app ID; it must be adapted to this TV's
  firmware and to `Du3XNYXC92.CleanFrame`.
- Comparable owner reports exist for Tizen 6.5 (firmware 1720.7: AU8000, 2022 Frame) and for an
  Apps2Samsung-signed build (S85F). See `docs/compatibility.md`.
- It needs a local developer connection (SDB) from the computer registered in Developer Mode. The cloud
  workspace used for Steps 1–7 cannot reach the TV.
- Order of work: read-only query → save the original values privately → test restore → apply → physical
  checks (Home from a streaming app, cold power-on, Samsung Home escape).
- **Restore the original values before uninstalling CleanFrame or changing its app ID.**

## Deliberately not done

- **No change to the native Home button or startup behaviour.** The helper in `scripts/native-home/` is tied
  to the reference device (The Frame, Tizen 9), undocumented, and can break normal Home behaviour. That would
  be a separate step needing its own explicit approval.
- No factory reset, no firmware downgrade, no root.
