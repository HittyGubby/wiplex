#!/bin/sh
# Rebuild the Intel iwlwifi/iwlmvm LAR patch for every installed kernel that
# carries a stock (compressed) iwlwifi module.
#
# pacman puts iwlwifi.ko.zst back on every kernel upgrade, which removes the
# local patch and makes a 5 GHz AP fail with "NO-IR". The builder installs an
# uncompressed iwlwifi.ko and deletes the .zst, so the .zst is the marker that
# says "this kernel needs a rebuild".
#
#   iwlwifi-lar-hook             rebuild for every installed kernel
#   iwlwifi-lar-hook --dry-run   only report what would be rebuilt
#
# The builder lives in the wiplex checkout; override with IWLWIFI_LAR_BUILDER.
set -u

BUILDER="${IWLWIFI_LAR_BUILDER:-/home/hitgub/Repos/Maintenance/wiplex/kernel/build-iwlwifi-lar.sh}"
LOG=/var/log/iwlwifi-lar.log
DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

export PATH=/usr/local/sbin:/usr/local/bin:/usr/bin:/sbin:/bin
export WIPLEX_KERNEL_CACHE="${WIPLEX_KERNEL_CACHE:-/var/cache/wiplex-kernel}"

log() { printf '%s\n' "$*" | tee -a "$LOG"; }

log "=== $(date -Is) iwlwifi-lar hook start (dry-run=$DRY)"

if [ ! -x "$BUILDER" ]; then
    log "ERROR: builder not found or not executable: $BUILDER"
    log "=== done rc=1"
    exit 1
fi

rc=0
found=0
for build in /lib/modules/*/build; do
    [ -d "$build" ] || continue
    kver=$(basename "$(dirname "$build")")
    dst="/lib/modules/$kver/kernel/drivers/net/wireless/intel/iwlwifi"
    if [ ! -f "$dst/iwlwifi.ko.zst" ]; then
        continue
    fi
    found=1
    if [ "$DRY" = 1 ]; then
        log "would rebuild iwlwifi/iwlmvm for $kver"
        continue
    fi
    log "--- rebuilding iwlwifi/iwlmvm for $kver"
    if "$BUILDER" "$kver" >>"$LOG" 2>&1; then
        log "ok $kver"
    else
        log "FAILED $kver"
        rc=1
    fi
done

[ "$found" = 1 ] || log "nothing to do: no stock iwlwifi.ko.zst found"
log "=== done rc=$rc"
exit "$rc"
