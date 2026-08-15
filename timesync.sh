#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage:"
  echo "  sudo $0 normal"
  echo "  sudo $0 host"
  echo "  sudo $0 target <IP_or_hostname>"
  echo "  $0 status"
  echo
  echo "Examples:"
  echo "  sudo $0 normal"
  echo "  sudo $0 host"
  echo "  sudo $0 target 10.129.46.4"
  echo "  sudo $0 target dc01.example.local"
  exit 1
}

require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    echo "[!] Run this command with sudo or as root."
    exit 1
  fi
}

unit_exists() {
  systemctl cat "$1" >/dev/null 2>&1
}

show_time() {
  echo
  echo "[+] Local time:"
  date
  echo
  echo "[+] UTC time:"
  date -u
  echo
  echo "[+] Time status:"
  timedatectl | sed -n '1,10p'
}

stop_service_if_present() {
  local service="$1"

  if unit_exists "$service"; then
    systemctl stop "$service" 2>/dev/null || true
  fi
}

start_service_if_present() {
  local service="$1"

  if unit_exists "$service"; then
    systemctl enable --now "$service" 2>/dev/null || systemctl start "$service"
    return 0
  fi

  return 1
}

stop_vbox_time_sync() {
  echo "[*] Stopping VirtualBox host-time synchronization if available..."

  stop_service_if_present virtualbox-guest-utils.service
  stop_service_if_present vboxservice.service
  stop_service_if_present vboxadd-service.service

  pkill -x VBoxService 2>/dev/null || true
}

stop_ntp_services() {
  echo "[*] Stopping system time synchronization services..."

  timedatectl set-ntp false 2>/dev/null || true

  stop_service_if_present systemd-timesyncd.service
  stop_service_if_present chrony.service
  stop_service_if_present chronyd.service
  stop_service_if_present ntpsec.service
  stop_service_if_present ntp.service
}

start_normal_ntp() {
  echo "[*] Enabling normal system time synchronization..."

  stop_ntp_services

  if start_service_if_present systemd-timesyncd.service; then
    timedatectl set-ntp true 2>/dev/null || true
    echo "[+] Using systemd-timesyncd."
  elif start_service_if_present chrony.service; then
    echo "[+] Using chrony."
  elif start_service_if_present chronyd.service; then
    echo "[+] Using chronyd."
  elif start_service_if_present ntpsec.service; then
    echo "[+] Using ntpsec."
  elif start_service_if_present ntp.service; then
    echo "[+] Using ntp."
  else
    timedatectl set-ntp true 2>/dev/null || true
    echo "[!] No supported NTP service was found."
    echo "[!] Install one with: sudo apt install systemd-timesyncd -y"
  fi

  sleep 2
  show_time
}

start_vbox_host_sync() {
  echo "[*] Attempting to synchronize with the VirtualBox host..."

  stop_ntp_services

  if start_service_if_present virtualbox-guest-utils.service; then
    echo "[+] VirtualBox Guest Additions service started."
  elif start_service_if_present vboxservice.service; then
    echo "[+] VirtualBox service started."
  elif start_service_if_present vboxadd-service.service; then
    echo "[+] VirtualBox Additions service started."
  else
    echo "[!] VirtualBox Guest Additions was not found."
    echo "[*] Falling back to normal system NTP synchronization."
    start_normal_ntp
    return
  fi

  sleep 3
  show_time
}

sync_target() {
  local target="${1:-}"
  local smb_time=""

  if [[ -z "$target" ]]; then
    usage
  fi

  stop_vbox_time_sync
  stop_ntp_services

  echo "[*] Synchronizing system time with: $target"

  # Method 1: NTP
  if command -v ntpdate >/dev/null 2>&1; then
    echo "[*] Trying NTP (UDP/123)..."

    if ntpdate -u "$target"; then
      echo "[+] Time synchronization completed successfully via NTP."
      show_time
      return 0
    fi

    echo "[!] NTP synchronization failed."
  else
    echo "[!] ntpdate is not installed. Skipping NTP."
  fi

  # Method 2: SMB
  echo "[*] Falling back to SMB time (TCP/445)..."

  if ! command -v nmap >/dev/null 2>&1; then
    echo "[!] nmap is not installed."
    exit 1
  fi

  smb_time="$(
    nmap -Pn -p445 --script smb2-time "$target" 2>/dev/null \
      | sed -n 's/.*date:[[:space:]]*\([^[:space:]]*\).*/\1/p' \
      | head -n1
  )"

  if [[ -z "$smb_time" ]]; then
    echo "[!] Could not obtain time through SMB."
    echo "[!] NTP and SMB synchronization methods both failed."
    exit 1
  fi

  echo "[+] SMB target time: $smb_time"
  echo "[*] Setting system time..."

  if date -u -s "$smb_time" >/dev/null; then
    echo "[+] Time synchronization completed successfully via SMB."
  else
    echo "[!] Failed to set system time."
    exit 1
  fi

  show_time
}

case "${1:-}" in
  normal)
    require_root
    start_normal_ntp
    ;;
  host)
    require_root
    start_vbox_host_sync
    ;;
  target)
    require_root
    sync_target "${2:-}"
    ;;
  status)
    show_time
    ;;
  *)
    usage
    ;;
esac
