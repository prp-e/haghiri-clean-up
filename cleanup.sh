#!/bin/sh
# Preview by default. Pass --apply to remove the files counted in that run.
set -eu
case "${1:---dry-run}:$#" in
