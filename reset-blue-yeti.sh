#!/usr/bin/env bash
set -euo pipefail

SCRIPT_PATH="$(readlink -f "$0")"
SERVICE_NAME="reset-blue-yeti.service"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}"

VENDOR_ID="046d"
PRODUCT_ID="0ab7"
DELAY=2

find_device_path() {
  for dev in /sys/bus/usb/devices/*; do
    [[ -f "$dev/idVendor" && -f "$dev/idProduct" ]] || continue
    if [[ "$(cat "$dev/idVendor")" = "$VENDOR_ID" && \
          "$(cat "$dev/idProduct")" = "$PRODUCT_ID" ]]; then
      echo "$dev"
      return 0
    fi
  done
  return 1
}

reset_device() {
  device_path="$(find_device_path)" || {
    echo "Blue Yeti (VID:PID ${VENDOR_ID}:${PRODUCT_ID}) not found" >&2
    return 1
  }

  dev_name="$(basename "$device_path")"
  echo "Unbinding $dev_name"
  write_sysfs "$dev_name" /sys/bus/usb/drivers/usb/unbind

  show_progress "USB reset in progress" "$DELAY"

  echo "Rebinding $dev_name"
  write_sysfs "$dev_name" /sys/bus/usb/drivers/usb/bind

  echo "USB reset complete."
}

service_enabled() {
  if [[ ! -f "$SERVICE_PATH" ]]; then
    echo "not installed"
    return
  fi
  if systemctl is-enabled "$SERVICE_NAME" >/dev/null 2>&1; then
    echo "enabled"
  else
    echo "disabled"
  fi
}

is_service_enabled() {
  [[ -f "$SERVICE_PATH" ]] || return 1
  systemctl is-enabled "$SERVICE_NAME" >/dev/null 2>&1
}

write_sysfs() {
  local value="$1"
  local target="$2"
  if [[ $EUID -eq 0 ]]; then
    echo "$value" > "$target"
  else
    echo "$value" | sudo tee "$target" >/dev/null
  fi
}

ensure_service_file() {
  if [[ -f "$SERVICE_PATH" ]]; then
    return 0
  fi

  echo "Installing ${SERVICE_NAME}..."
  sudo tee "$SERVICE_PATH" >/dev/null <<EOF
[Unit]
Description=Reset Blue Yeti microphone on boot
After=multi-user.target

[Service]
Type=oneshot
ExecStart=${SCRIPT_PATH} --reset-only

[Install]
WantedBy=multi-user.target
EOF
}

show_progress() {
  local label="$1"
  local total_time="${2:-1}"
  local steps=10
  local delay
  if (( total_time <= 0 )); then
    total_time=1
  fi

  delay=$(awk "BEGIN { printf \"%.2f\", $total_time / $steps }")

  printf "%s: [" "$label"
  for ((i = 0; i < steps; i++)); do
    printf "#"
    sleep "$delay"
  done
  printf "]\n"
}

toggle_boot_activation() {
  ensure_service_file || return 1

  sudo systemctl daemon-reload

  if is_service_enabled; then
    echo "Disabling ${SERVICE_NAME}"
    sudo systemctl disable --now "$SERVICE_NAME"
    echo "Boot activation disabled."
  else
    echo "Enabling ${SERVICE_NAME}"
    sudo systemctl enable --now "$SERVICE_NAME"
    echo "Boot activation enabled."
  fi

  show_progress "Refreshing status" 2
  echo "Current boot activation status: $(service_enabled)"
}

show_menu() {
  clear
  cat <<'EOF'
     _                       _

          (\/ )        _  _         ( \/)

           \  |       ( \/ )        |  /

            ) |        \  /         | (

           /  \         \/         /   \

         ,-    \       /  \       /    -,

        /6 6    \     / _  \     /     a a

     &/(_x_ ),_/`)   / 6 6  \   (`\_,( _x_)-/}

               `  `-'>(_x_)< `-' `
EOF
  echo
  echo "Blue Yeti reset helper"
  echo "Boot activation: $(service_enabled)"
  echo
  echo "1) Toggle USB reset now"
  echo "2) Toggle boot activation"
  echo "3) Exit"
  printf "Select an option: "
}

main() {
  while true; do
    show_menu
    read -r choice
    echo
    case "$choice" in
      1) reset_device; sleep 1 ;;
      2) toggle_boot_activation; sleep 1 ;;
      3) clear; echo "Goodbye :)"; break ;;
      *) echo "Invalid option" ;;
    esac
    echo
  done
}

if [[ "${1-}" == "--reset-only" ]]; then
  reset_device
  exit $?
fi

main "$@"

