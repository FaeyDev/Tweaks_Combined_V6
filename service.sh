#!/system/bin/sh
MODDIR=${0%/*}

# load functions
. "${MODDIR}/functions.sh"

kernelfix
hrtick
stune
disable_debugging
bootopt_reset

log_info "Finished!"