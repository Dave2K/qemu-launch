#!/usr/bin/env bash

# Helper functions
get_battery() {
    upower -i $(upower -e | grep battery) 2>/dev/null |
        awk '/percentage/ {p=$2} /state/ {s=$2} END {print p " [" s "]"}'
}

get_ip() {
    ip -4 addr show | awk '/inet / && $NF !~ /^lo$/ {print $2; exit}'
}

get_resolution() {
    xrandr 2>/dev/null | awk '/\*/ {print $1; exit}' || echo "Unknown"
}

get_package_count() {
    if command -v dpkg &>/dev/null; then
        dpkg -l | grep '^ii' | wc -l
    else
        echo 0
    fi
}

get_shell_version() {
    local sh
    sh=$(basename "$SHELL")
    if [[ $sh == "fish" && $(command -v fish) ]]; then
        echo "$sh $(fish --version | awk '{print $3}')"
    elif command -v "$sh" &>/dev/null; then
        echo "$sh"
    else
        echo "unknown"
    fi
}

# Gather system info
USER=$(whoami)
HOSTNAME=$(hostname)
OS=$(source /etc/os-release && echo "$NAME")
ARCH=$(uname -m)
KERNEL=$(uname -r)
UPTIME=$(uptime -p | sed 's/^up //')
PACKAGES=$(get_package_count)
SHELL=$(get_shell_version)
DISPLAY=$(get_resolution)
DE="${XDG_CURRENT_DESKTOP:-Unknown}"
WM=$(echo "$XDG_SESSION_TYPE" | tr '[:lower:]' '[:upper:]')
TERM="$(ps -p $(ps -p $$ -o ppid=) -o comm= | tail -n1)"
THEME="Breeze (Dark)"
ICONS="breeze-dark"
FONT="Noto Sans (10pt)"
CURSOR="capitaine (24px)"
CPU=$(grep -m1 "model name" /proc/cpuinfo | cut -d: -f2 | xargs)
GPU1=$(lspci | grep -i 'vga' | cut -d ':' -f3 | xargs)
GPU2=$(lspci | grep -i '3d' | cut -d ':' -f3 | xargs)
MEM_USED=$(free -h --si | awk '/Mem:/ {print $3}')
MEM_TOTAL=$(free -h --si | awk '/Mem:/ {print $2}')
SWAP_USED=$(free -h --si | awk '/Swap:/ {print $3}')
SWAP_TOTAL=$(free -h --si | awk '/Swap:/ {print $2}')
DISK_USAGE=$(df -h / | awk 'NR==2 {print $3 " / " $2 " (" $5 ") - " $6}')
IPADDR=$(get_ip)
BATTERY=$(get_battery)
LOCALE=${LANG}

# Output
cat <<EOF
${USER}@${HOSTNAME}
---------------
OS: ${OS} ${ARCH}
Host: ${HOSTNAME}
Kernel: ${KERNEL}
Uptime: ${UPTIME}
Packages: ${PACKAGES} (dpkg)
Shell: ${SHELL}
Display: ${DISPLAY}
DE: ${DE}
WM: ${WM}
WM Theme: Breeze
Theme: ${THEME}
Icons: ${ICONS}
Font: ${FONT}
Cursor: ${CURSOR}
Terminal: ${TERM}
CPU: ${CPU}
GPU 1: ${GPU1:-N/A}
GPU 2: ${GPU2:-N/A}
Memory: ${MEM_USED} / ${MEM_TOTAL}
Swap: ${SWAP_USED} / ${SWAP_TOTAL}
Disk (/): ${DISK_USAGE}
Local IP: ${IPADDR:-N/A}
Battery: ${BATTERY:-N/A}
Locale: ${LOCALE}
EOF
