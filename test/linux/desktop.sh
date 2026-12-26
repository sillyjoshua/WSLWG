#!/bin/sh
# Run from the checkout in WSLg. No desktop packages or sudo required.
set -eu
[ -d /mnt/wslg ] || { echo 'Requires WSLg' >&2; exit 77; }
script=$(dirname "$0")/../../src/linux/init/desktop.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME=$work DISPLAY=:0 WAYLAND_DISPLAY=wayland-0

# Limit PATH to the commands used by the launcher and harmless test doubles.
for tool in touch mktemp od tr sleep rm cat grep; do
    ln -s "$(command -v "$tool")" "$work/$tool"
done
export PATH=$work
printf '#!/bin/sh\necho 1000\n' > "$work/id"
cat > "$work/sudo" <<'EOF'
#!/bin/sh
echo "$*" >> "$HOME/apt-log"
[ "$*" = 'apt-get update' ]
EOF
cat > "$work/apt-cache" <<'EOF'
#!/bin/sh
[ "$*" = 'show plasma-session-x11' ] && echo 'Package: plasma-session-x11'
EOF
/bin/chmod +x "$work/apt-cache"
for tool in apt-get startplasma-x11 kwin_x11 plasmashell xfce4-session xfwm4 xfce4-panel xfdesktop gnome-session gnome-flashback gnome-panel metacity xdpyinfo; do
    /bin/ln -s /bin/true "$work/$tool"
done
/bin/chmod +x "$work/id" "$work/sudo"

expect_shell() {
    status=0
    /bin/sh "$script" "$@" || status=$?
    [ "$status" = 125 ]
}

DISPLAY= expect_shell
expect_shell <<EOF
n
EOF
[ ! -e "$work/apt-log" ]
expect_shell <<EOF
y
EOF
grep -q 'apt-get install .*plasma-desktop .*kwin-x11 .*plasma-session-x11 ' "$work/apt-log"

expect_shell invalid
expect_shell xfce <<EOF
y
EOF
expect_shell gnome <<EOF
y
EOF
grep -q 'apt-get install .*xfce4 xfce4-terminal ' "$work/apt-log"
grep -q 'apt-get install .*gnome-session-flashback ' "$work/apt-log"

cat > "$work/Xephyr" <<'EOF'
#!/bin/sh
[ "$DISPLAY" = :0 ] || exit 1
[ "$1" != :0 ] || exit 1
echo "${1#:}" >&3
exec sleep 30
EOF
cat > "$work/xauth" <<'EOF'
#!/bin/sh
cat > "$2"
EOF
cat > "$work/dbus-run-session" <<'EOF'
#!/bin/sh
set -eu
[ "$DISPLAY" != :0 ] && [ -z "${WAYLAND_DISPLAY-}" ] || exit 1
case "$XDG_CURRENT_DESKTOP" in
    KDE) [ "$*" = '-- startplasma-x11' ] ;;
    XFCE) [ "$*" = '-- xfce4-session' ] ;;
    GNOME-Flashback:GNOME) [ "$*" = '-- gnome-session --session=gnome-flashback-metacity' ] ;;
    *) exit 1 ;;
esac
echo "$XDG_CURRENT_DESKTOP" >> "$HOME/sessions"
[ "$XDG_SESSION_TYPE" = x11 ]
[ "$QT_QPA_PLATFORM" = xcb ]
[ -d "$XDG_RUNTIME_DIR" ]
[ -s "$XAUTHORITY" ]
echo "$XAUTHORITY" > "$HOME/auth-path"
EOF
/bin/chmod +x "$work/Xephyr" "$work/xauth" "$work/dbus-run-session"
/bin/sh "$script"
[ ! -e "$(cat "$work/auth-path")" ]
/bin/sh "$script" xfce
/bin/sh "$script" gnome
[ "$(cat "$work/sessions")" = "KDE
XFCE
GNOME-Flashback:GNOME" ]
echo 'Desktop launcher checks passed.'
