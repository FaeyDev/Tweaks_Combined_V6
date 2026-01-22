#!/system/bin/sh
MODDIR=${0%/*}
# DEBUG_LOG="${MODDIR}/debug.log"
# shellcheck disable=SC3043

# load functions
. "${MODDIR}/functions.sh"

log_init

log_info "Starting Tweaks_Combined V6"

bootopt_apply