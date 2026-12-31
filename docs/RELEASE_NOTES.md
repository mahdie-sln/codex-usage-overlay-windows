Codex Usage Overlay & Multi-Account Manager for Windows v1.2.0 adds a slim
vertical layout and improves account status reporting.

## What's new

- Switch between the compact horizontal bar and a 38-pixel vertical strip from
  the overlay or system tray. The chosen layout and position survive restarts.
- In vertical mode, CODEX reads downward on the right half of a monitor and
  upward on the left. The account panel opens toward the center of that monitor.
- The account panel adjusts its height as accounts are added or removed.
- If `codex-auth list --api` cannot provide usage for an account, the overlay
  can read the same usage from OpenAI's read-only usage endpoint using that
  account's existing local authorization. It still shows remaining percentages.
- Paid-period dates avoid a misleading Expired label when OpenAI reports a
  stale active-period date. A confirmed free account is labeled Free.
- New login and sign-in reminder actions show the device page in the terminal
  without opening a browser automatically. Open it yourself when a code appears.

## Install or update

1. Download `CodexUsageOverlay-Windows.zip` and optionally its `.sha256` file.
2. Extract the archive.
3. Open PowerShell in the extracted folder and run
   `powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1`.
4. Read the API notice and type `I AGREE` only if you accept the documented
   `codex-auth list --api` behavior. The installer updates an earlier install.

## Security and privacy

The overlay has no telemetry, updater, or project-owned backend. Account
switching, login, and removal still require an explicit click. The direct
fallback sends an existing account token only to OpenAI's usage endpoint with a
GET request; it never stores the token. See the README and privacy statement
for details. The `.sha256` asset contains the archive's SHA-256 checksum.
