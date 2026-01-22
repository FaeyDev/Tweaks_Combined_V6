# shellcheck disable=SC2148

# paths for logs
INFO_LOG=${MODDIR}/info.log
ERROR_LOG=${MODDIR}/error.log
# DEBUG_LOG=${MODDIR}/debug.log

log_init() {
    # prepare the log files
    :> "$INFO_LOG"
    :> "$ERROR_LOG"
    # :> "$DEBUG_LOG" 
}
# write message to the specified log
_log_tweaks() {
    local log=$1
    shift
    while (( "$#" )); do
        local message="$1"
        echo "[$(date "+%H:%M:%S")] $message" >> "$log"
        shift
    done
}

log_info() {
    _log_tweaks "$INFO_LOG" "$@"
}

log_error() {
    _log_tweaks "$ERROR_LOG" "$@"
}

# log_debug() {
#     _log_tweaks "$DEBUG_LOG" "$@"
# }

write() {
    local file="$1"
    local value="$2"

    # Check if the file exists
    [ -f "$file" ] || {
        log_error "Error: File $file does not exist."
        return 1
    }

    # Make file writable
    chmod +w "$file" 2>/dev/null

    # Write new value, bail out if it fails
    echo "$value" >"$file" 2>/dev/null || {
        log_error "Error: Failed to write to $file."
        return 1
    }
    return 0
}

bootopt_apply() {
    log_info "Device: $(getprop ro.product.system.model)" \
        "Brand: $(getprop ro.product.system.brand)" \
        "Kernel: $(uname -r)" \
        "Rom build type: $(getprop ro.system.build.type)" \
        "Android Version: $(getprop ro.system.build.version.release)" \
        "" \
        "Applying boot optimization..."
    sync # Sync before execute to avoid crashes


    for i in /sys/block/*/queue; do
        write "${i}/read_ahead_kb" 2048
        write "${i}/nr_requests" 512
    done

    # Disable UFS power saving during boot
    for i in clkgate_enable clkscale_enable hibern8_on_idle_enable; do
        write /sys/devices/platform/soc/1d84000.ufshc/$i 0
    done
    log_info "Done." ""
}

bootopt_reset() {
    log_info "Resetting parameters from boot optimization..."
    # Enable UFS power saving after boot
    for i in clkgate_enable clkscale_enable hibern8_on_idle_enable; do
        write /sys/devices/platform/soc/1d84000.ufshc/$i 1
    done

    # Reset read ahead and nr requests to default after boot
    for i in /sys/block/*/queue; do
        write "${i}/read_ahead_kb" 128
        write "${i}/nr_requests" 64
    done
    log_info "Done." ""
}

disable_debugging() {
    log_info "Disabling Debugging..."
    sync # Sync before execute to avoid crashes
    
    for i in /sys/block/*/queue/iostats /sys/module/*/parameters/{debug_mask,debug_level}; do
        write "$i" 0
    done
    
    [ "$(getprop init.svc.logd)" = running ] && stop logd
    
    [ "$(getprop init.svc.statsd)" = running ] && stop statsd
    
    for i in /proc/sys/{debug/exception-trace,fs/dir-notify-enable} \
        /proc/sys/debug/kernel/{compat_log,sched_schedstats} \
        /proc/sys/vm/{block_dump,oom_dump_tasks} \
        /sys/kernel/debug/kgsl/kgsl-3d0/{log_level_cmd,log_level_ctxt,log_level_mem,log_level_pwr} \
        /sys/kernel/{debug/tracing/tracing_on,printk_mode,tracing/tracing_on} \
        /sys/module/{debug/parameters/enable_event_log,ext4/parameters/mballoc_debug,mali/parameters/mali_debug_level,mmc_core/parameters/use_spi_crc,msm_show_resume_irq/parameters/debug_mask,rmnet_data/parameters/rmnet_data_log_level,rpm_smd/parameters/debug_mask,subsystem_restart/parameters/enable_ramdumps} \
        /sys/module/{logd,logger}/parameters/enabled; do
        write "$i" 0
    done
    write /proc/sys/vm/stat_interval 10
    write /sys/module/printk/parameters/console_suspend Y
    write /proc/sys/kernel/printk_devkmsg off
    write /proc/sys/kernel/printk 0 0 0 0
    write /sys/module/printk/parameters/cpu N
    write /sys/module/printk/parameters/ignore_loglevel Y
    write /sys/module/printk/parameters/pid N
    write /sys/module/printk/parameters/time N
    write /sys/kernel/debug/debug_enabled N
    write /sys/module/ip6_tunnel/parameters/log_ecn_error N
    log_info "Done." ""
}

hrtick() {
    log_info "Trying to enable HRTICK"
    sync # Sync before execute to avoid crashes
    
    write /sys/kernel/debug/sched_features HRTICK || # Enable HRTICK
        log_info "HRTICK is NOT supported" ||
        log_info "Done." ""
}

kernelfix() {
    log_info "Applying Kernel Fix..."
    sync # Sync before execute to avoid crashes
    
    write /proc/sys/vm/max_map_count 1048576 # fix bug from mainline
    log_info "Done." ""
}

stune() {
    log_info "Appying stune tweaks..."
    sync # Sync before execute to avoid crashes
     
    # Apply stune values used in Google Pixel 6
    write /dev/stune/top-app/schedtune.boost 10
    write /dev/stune/top-app/schedtune.prefer_idle 1
    write /dev/stune/foreground/schedtune.prefer_idle 1
    # write /dev/cpuset/background/cpus 0-3
    # write /dev/cpuset/foreground/cpus 0-7
    log_info "Done." ""
}