#!/usr/bin/env bash
set -euo pipefail

if [[ "${APPLY_HARDENING:-0}" != "1" ]]; then
  echo "Review this script, then rerun with APPLY_HARDENING=1 to apply changes."
  exit 0
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run as root, for example: sudo APPLY_HARDENING=1 $0" >&2
  exit 1
fi

if [[ ! -r /etc/os-release ]] || ! grep -q '^ID=ubuntu$' /etc/os-release; then
  echo "This baseline supports Ubuntu only." >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ufw fail2ban unattended-upgrades openssh-server

ufw allow OpenSSH
ufw --force enable
systemctl enable --now fail2ban
systemctl enable --now unattended-upgrades

ssh_dir=/etc/ssh/sshd_config.d
drop_in="${ssh_dir}/99-portfolio-hardening.conf"
install -d -m 0755 "$ssh_dir"
tmp_file="$(mktemp "${ssh_dir}/.portfolio-hardening.XXXXXX")"
backup_file=""
cleanup() {
  rm -f "$tmp_file"
  if [[ -n "$backup_file" ]]; then
    rm -f "$backup_file"
  fi
}
trap cleanup EXIT

{
  printf '%s\n' 'PermitRootLogin no' 'PubkeyAuthentication yes' 'MaxAuthTries 4'
  if [[ "${DISABLE_SSH_PASSWORD_AUTH:-0}" == "1" ]]; then
    admin_user="${SUDO_USER:-}"
    if [[ -z "$admin_user" || "$admin_user" == "root" || ! -s "/home/${admin_user}/.ssh/authorized_keys" ]]; then
      echo "Refusing to disable password authentication: a non-root SUDO_USER with authorized_keys is required." >&2
      exit 1
    fi
    printf '%s\n' 'PasswordAuthentication no'
  fi
} >"$tmp_file"

chmod 0644 "$tmp_file"
if [[ -e "$drop_in" ]]; then
  backup_file="$(mktemp "${ssh_dir}/.portfolio-backup.XXXXXX")"
  cp -p "$drop_in" "$backup_file"
fi
install -m 0644 "$tmp_file" "$drop_in"

if ! sshd -t; then
  if [[ -n "$backup_file" ]]; then
    install -m 0644 "$backup_file" "$drop_in"
  else
    rm -f "$drop_in"
  fi
  echo "SSH configuration validation failed; previous configuration restored." >&2
  exit 1
fi

if systemctl reload ssh; then
  echo "Ubuntu baseline applied; SSH configuration validated and reloaded."
else
  if [[ -n "$backup_file" ]]; then
    install -m 0644 "$backup_file" "$drop_in"
  else
    rm -f "$drop_in"
  fi
  echo "SSH reload failed; previous drop-in restored. Check the SSH service." >&2
  exit 1
fi
