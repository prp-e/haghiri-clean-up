# Haghiri Clean Up

Preview and remove old package-manager, browser, and VS Code cache files and stale macOS diagnostic reports on macOS. The script requires Python 3 on your PATH. Run it as your regular user from the repository directory.

## Preview

```sh
./cleanup.sh --dry-run
```

Running `./cleanup.sh` also previews the cleanup. The preview reports the number of candidates and their allocated bytes for each scan root, plus a combined total.

## Apply

```sh
./cleanup.sh --apply
```

Apply mode scans the same locations again and permanently deletes the files that match at run time. It reports the number of files removed, their allocated bytes, and the observed change in available space on your home volume. Other disk activity can affect the available-space measurement.

## Scope

The script scans these directories under your home directory.

- `~/Library/Caches/Homebrew/downloads`
- `~/Library/Caches/pip`
- `~/.npm/_cacache`
- HTTP, code, and GPU caches in standard macOS cache locations for Chrome, Edge, Brave, Chromium, Vivaldi, and Opera
- Firefox profile disk caches (`cache2`) and Safari file-backed and WebKit network cache directories
- VS Code and VS Code Insiders file-backed, HTTP, code, GPU, and compiled-data caches
- macOS reports under `~/Library/Logs/DiagnosticReports`, including archived reports. Only `.ips`, `.crash`, `.hang`, `.spin`, `.diag`, and `.panic` files qualify.

Browser cleanup uses file modification time as its age signal. It preserves browser history, cookies, saved passwords, and site storage. Close the affected browsers before applying cleanup so they can finish using their cache files.

VS Code cleanup preserves settings, installed extensions, and workspace and extension storage. Close VS Code before applying cleanup.

It selects regular files last modified more than 30 days ago with a single hard link. It leaves directories and symlinks in place and stays on the home volume. System-wide files, Downloads, Documents, `~/w`, and `~/playground` are outside the cleanup scope.
