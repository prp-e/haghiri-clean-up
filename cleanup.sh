#!/bin/sh
# Preview by default. Pass --apply to remove the files counted in that run.
set -eu
case "${1:---dry-run}:$#" in
    --dry-run:0|--dry-run:1|--apply:1) ;;
    *) printf 'Usage: %s [--dry-run | --apply]\n' "$0" >&2; exit 2 ;;
esac
exec python3 - "${1:---dry-run}" <<'PY'
import os
import stat
import sys
import time
from pathlib import Path
home = Path.home().resolve()
cutoff = time.time() - 30 * 24 * 60 * 60
apply = sys.argv[1] == "--apply"
roots = [
    home / "Library/Caches/Homebrew/downloads",
    home / "Library/Caches/pip",
    home / ".npm/_cacache",
]
caches = home / "Library/Caches"
for browser in ("Google/Chrome", "Microsoft Edge", "BraveSoftware/Brave-Browser",
                "Chromium", "Vivaldi", "com.operasoftware.Opera"):
    for cache_name in ("Cache", "Code Cache", "GPUCache"):
        roots.append(caches / browser / cache_name)
        roots.extend(sorted((caches / browser).glob(f"*/{cache_name}")))
roots.extend(sorted((caches / "Firefox/Profiles").glob("*/cache2")))
for safari_cache in (caches, home / "Library/Containers/com.apple.Safari/Data/Library/Caches"):
    roots.append(safari_cache / "com.apple.Safari/fsCachedData")
    roots.append(safari_cache / "com.apple.Safari/WebKit/NetworkCache")
for edition, bundle in (("Code", "com.microsoft.VSCode"),
                        ("Code - Insiders", "com.microsoft.VSCodeInsiders")):
    code_data = home / "Library/Application Support" / edition
    roots.extend(code_data / name for name in ("Cache", "Code Cache", "GPUCache", "CachedData"))
    roots.append(caches / bundle / "fsCachedData")
diagnostics = home / "Library/Logs/DiagnosticReports"
diagnostic_suffixes = (".ips", ".crash", ".hang", ".spin", ".diag", ".panic")
roots.append(diagnostics)
def warn(error):
    global failures
    failures += 1
    print(f"Skipped {error!r}", file=sys.stderr)
def signature(info):
    return info.st_dev, info.st_ino, info.st_size, info.st_mtime_ns, info.st_ctime_ns
before = os.statvfs(home)
home_device = home.stat().st_dev
removed = removed_blocks = failures = total_count = total_blocks = 0
for root in roots:
    count = blocks = 0
    if root.is_dir() and root.resolve() == root and root.stat().st_dev == home_device:
        for _, dirs, files, fd in os.fwalk(root, onerror=warn, follow_symlinks=False):
            for name in dirs[:]:
                try:
                    info = os.stat(name, dir_fd=fd, follow_symlinks=False)
                    if not stat.S_ISDIR(info.st_mode) or info.st_dev != home_device:
                        dirs.remove(name)
                except OSError as error:
                    dirs.remove(name)
                    warn(error)
            for name in files:
                if root == diagnostics and not name.lower().endswith(diagnostic_suffixes):
                    continue
                try:
                    info = os.stat(name, dir_fd=fd, follow_symlinks=False)
                    if (not stat.S_ISREG(info.st_mode) or info.st_dev != home_device
                            or info.st_nlink != 1 or info.st_mtime >= cutoff):
                        continue
                    count += 1
                    blocks += info.st_blocks
                    if apply:
                        current = os.stat(name, dir_fd=fd, follow_symlinks=False)
                        if signature(current) != signature(info):
                            raise RuntimeError(f"File changed during scan: {name!r}")
                        os.unlink(name, dir_fd=fd)
                        removed += 1
                        removed_blocks += info.st_blocks
                except (OSError, RuntimeError) as error:
                    warn(error)
    total_count += count
    total_blocks += blocks
    print(f"{root.relative_to(home)}: {count} candidates, {blocks * 512} allocated bytes")
print(f"Total: {total_count} candidates, {total_blocks * 512} allocated bytes")
if apply:
    after = os.statvfs(home)
    delta = after.f_bavail * after.f_frsize - before.f_bavail * before.f_frsize
    print(f"Removed {removed} files, {removed_blocks * 512} allocated bytes")
    print(f"Volume available-space change: {delta} bytes")
sys.exit(bool(failures))
PY
