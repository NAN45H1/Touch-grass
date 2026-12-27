#!/bin/bash
# nested.sh <command>: runs it in a hidden KWin with its own bus, so nothing touches the real desktop
if [ -z "$IN" ]; then IN=1 exec systemd-run --user --scope --quiet --collect -p CPUWeight=20 -p MemoryMax=4G -p TimeoutStopSec=3 "$0" "$@"; fi
dir=$(mktemp -d /tmp/smoothtest-XXXXXX); trap 'rm -rf "$dir"' EXIT
cat > $dir/bus.conf <<B
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig><type>session</type><listen>unix:dir=$dir</listen><auth>EXTERNAL</auth>
<policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy></busconfig>
B
mkdir -p $dir/data $dir/claude
export INNER="$*"
env -u DISPLAY -u WAYLAND_DISPLAY PIPEWIRE_RUNTIME_DIR=/run/user/$(id -u) XDG_RUNTIME_DIR=$dir XDG_CONFIG_HOME=$dir/config XDG_STATE_HOME=$dir/state XDG_CACHE_HOME=$dir/cache XDG_DATA_HOME=$dir/data CLAUDE_CONFIG_DIR=$dir/claude XDG_DATA_DIRS=$HOME/.local/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share} KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 QT_QPA_PLATFORM= QT_FORCE_STDERR_LOGGING=1 SMOOTHBAR_CONFIG=$dir/smoothbar.json SMOOTHBAR_DAY=$dir/day.json \
 KDE_DEBUG=1 timeout 110 prlimit --core=1:1 dbus-run-session --config-file=$dir/bus.conf -- kwin_wayland --virtual --no-lockscreen --width 1746 --height 982 --socket smooth-test --exit-with-session "bash -c 'eval \"\$INNER\"'" 2> $dir/kwin.log
