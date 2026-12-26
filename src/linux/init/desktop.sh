#!/bin/sh
# Exit 125 asks init to continue with the original shell and working directory.
fallback() {
    [ "$#" -eq 0 ] || printf 'WSLWG: %s\n' "$1" >&2
    exit 125
}

[ -n "$DISPLAY" ] && [ -d /mnt/wslg ] || fallback
[ "$(id -u)" != 0 ] || fallback "Start the desktop as a regular user."

desktop=${1:-kde}
case "$desktop" in
    kde)
        title="KDE Plasma"
        session=startplasma-x11
        components="kwin_x11 plasmashell"
        set -- plasma-desktop plasma-workspace kwin-x11 konsole dolphin
        ;;
    xfce)
        title=Xfce
        session=xfce4-session
        components="xfwm4 xfce4-panel xfdesktop"
        set -- xfce4 xfce4-terminal
        ;;
    gnome)
        title="GNOME Flashback"
        session=gnome-session
        components="gnome-flashback gnome-panel metacity"
        set -- gnome-session-flashback gnome-terminal nautilus
        ;;
    *) fallback "Unknown desktop." ;;
esac

ready() {
    for tool in Xephyr xauth xdpyinfo dbus-run-session "$session" $components; do
        command -v "$tool" >/dev/null || return 1
    done
}

if ! ready; then
    command -v sudo >/dev/null && command -v apt-get >/dev/null ||
        fallback "Install $title, Xephyr, xauth, xdpyinfo and dbus-run-session in this distro."
    printf 'Install %s and Xephyr in this distro with apt? [y/N] ' "$title"
    read -r answer || fallback
    case "$answer" in
        y|Y|yes|YES) ;;
        *) fallback ;;
    esac
    sudo apt-get update || fallback "Could not refresh package lists."
    # Newer distros package the X11 launcher separately from plasma-workspace.
    if [ "$desktop" = kde ]; then
        for package in plasma-session-x11 plasma-workspace-x11; do
            if apt-cache show "$package" 2>/dev/null | grep -q '^Package:'; then
                set -- "$@" "$package"
                break
            fi
        done
    fi
    sudo apt-get install --no-install-recommends "$@" xserver-xephyr xauth x11-utils dbus-x11 &&
        ready || fallback "Desktop installation incomplete. Opening your shell."
fi

xdpyinfo >/dev/null 2>&1 || fallback "Cannot connect to WSLg."
umask 077
dir=$(mktemp -d /tmp/wslwg.XXXXXXXX) || fallback
cleanup() {
    if [ -n "$server" ]; then
        kill "$server" 2>/dev/null
        wait "$server" 2>/dev/null
    fi
    rm -rf -- "$dir"
}
server=
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

# Keep the parent's DISPLAY and XAUTHORITY until Xephyr has connected.
# Automatic numbering can shadow WSLg's :0 with an abstract socket.
display=:$((100 + $$ % 30000))
auth=$dir/auth
touch "$auth" || fallback
cookie=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
[ "${#cookie}" = 32 ] || fallback
printf 'add %s . %s\n' "$display" "$cookie" | xauth -f "$auth" || fallback
touch "$dir/display" || fallback
# Use Linux abstract sockets only. WSLg owns the read-only /tmp/.X11-unix.
Xephyr "$display" -nolisten tcp -nolisten unix -auth "$auth" -displayfd 3 -resizeable \
    -screen 1280x800 -title "WSLWG - $title" 3>"$dir/display" &
server=$!
attempt=0
until read -r number < "$dir/display" 2>/dev/null; do
    kill -0 "$server" 2>/dev/null && [ "$attempt" -lt 100 ] || fallback "Xephyr failed to start."
    sleep 0.1
    attempt=$((attempt + 1))
done
[ ":$number" = "$display" ] || fallback "Unexpected Xephyr display."
export DISPLAY=$display XAUTHORITY=$auth
xdpyinfo >/dev/null 2>&1 || fallback "Cannot connect to the desktop display."

unset WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER
export XDG_RUNTIME_DIR=$dir XDG_SESSION_TYPE=x11
export GDK_BACKEND=x11 QT_QPA_PLATFORM=xcb
set -- "$session"
case "$desktop" in
    kde) export XDG_CURRENT_DESKTOP=KDE XDG_SESSION_DESKTOP=KDE DESKTOP_SESSION=plasma ;;
    xfce) export XDG_CURRENT_DESKTOP=XFCE XDG_SESSION_DESKTOP=xfce DESKTOP_SESSION=xfce XDG_MENU_PREFIX=xfce- ;;
    gnome)
        export XDG_CURRENT_DESKTOP=GNOME-Flashback:GNOME XDG_SESSION_DESKTOP=gnome-flashback-metacity
        export DESKTOP_SESSION=$XDG_SESSION_DESKTOP
        set -- "$session" --session=gnome-flashback-metacity
        ;;
esac
cd "$HOME" || fallback
umask 022
dbus-run-session -- "$@" || fallback "$title exited unexpectedly."
