# In-game updater

The mod can check for and install updates without opening TRINITY Setup by hand.
It does not implement its own downloader: the installed Setup already owns
checksum verification, backups and the atomic replace, and the mod only
starts it headlessly.

## Flow

1. **Co-op → Check for updates.** The mod reads `Trinity/updater.json` from
   Balatro's save directory, which the installer writes on every install
   (`helper`, `tag`, `version`, `repository`).
2. The mod starts the helper as `--check-update <result.json>`. The helper reads
   the public GitHub releases anonymously. No account or login exists.
3. **Install and restart** starts `--apply-update --wait-exit`. The mod quits
   immediately; the helper waits for the Balatro process to end, downloads the
   release manifest and package, verifies every SHA-256, keeps the existing
   backup transaction, installs and restarts the game through Steam.

The result file is `Trinity/update-result.json` in Balatro's save directory. It is
rewritten atomically and carries `ok`, `state`, `message`, `available`, `release`,
`installed` and `error` as applicable.

## Limits

- **Setup install required.** A hand-copied `Trinity` folder has no
  `updater.json`; the menu then says the updater is not installed. The installer
  copies itself to a stable per-user folder (`%LOCALAPPDATA%\TRINITY Setup` or
  `~/Library/Application Support/TRINITY Setup`), so deleting the download does
  not break updates.
- **The game closes.** The installer refuses to replace files while Balatro runs,
  so installing quits the game and the helper restarts it. A failed install
  leaves the backup and the old version in place.
- **No in-game transport.** Everything network-facing stays in the native helper;
  the mod never handles tokens or archives.
- **Verified locally:** the Windows check mode against the live release, the
  helper's command construction and the result handling in the Lua suite.
  **Not verified:** the in-game buttons on a running Balatro, and the macOS
  headless modes. The macOS build script compiles the headless sources, but the
  app was not built or run here.
