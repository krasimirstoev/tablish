#!/usr/bin/env bash
set -e

source ./tablish.sh

echo
echo "== variables and command substitution =="
echo

# shell variables
service1="mariadb"
status1="ok"
info1="running"

service2="redis"
status2="fail"
info2="connection refused"

# command substitution
disk_usage="$(df -h / | awk 'NR==2 {print $5}')"
uptime_info="$(uptime -p 2>/dev/null || uptime)"

tablish_init
tablish_headers_set "item" "status" "info"

tablish_row_add "$service1" "$status1" "$info1"
tablish_row_add "$service2" "$status2" "$info2"
tablish_row_add "disk" "ok" "$disk_usage"
tablish_row_add "uptime" "info" "$uptime_info"

tablish_render


echo
echo "== conditional values =="
echo

# conditional logic
if command -v systemctl >/dev/null 2>&1; then
  if systemctl is-active --quiet ssh; then
    ssh_status="running"
  else
    ssh_status="stopped"
  fi
else
  ssh_status="unknown"
fi

tablish_init
tablish_headers_set "service" "state" "notes"

tablish_row_add "ssh" "$ssh_status" "system service"
tablish_row_add "user" "current" "$(whoami)"
tablish_row_add "shell" "active" "$SHELL"

tablish_render


echo
echo "== loop-generated rows =="
echo

tablish_init
tablish_headers_set "file" "exists" "size"

for f in /etc/passwd /etc/shadow /no/such/file; do
  if [ -f "$f" ]; then
    exists="yes"
    size="$(stat -c %s "$f" 2>/dev/null || echo n/a)"
  else
    exists="no"
    size="n/a"
  fi

  tablish_row_add "$f" "$exists" "$size"
done

tablish_render


echo
echo "== test completed successfully =="
echo
