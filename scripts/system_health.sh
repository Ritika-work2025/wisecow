#!/bin/bash
# Checks CPU, memory, disk and running processes on a Linux system.
# Prints an ALERT and saves it in a log file if a limit is crossed.

CPU_LIMIT=${CPU_LIMIT:-80}
MEM_LIMIT=${MEM_LIMIT:-80}
DISK_LIMIT=${DISK_LIMIT:-80}
PROC_LIMIT=${PROC_LIMIT:-300}
LOG_FILE=${LOG_FILE:-system_health.log}

check() {
  local name=$1 value=$2 limit=$3
  if [ "$value" -gt "$limit" ]; then
    status="ALERT"
  else
    status="OK"
  fi
  echo "$(date '+%Y-%m-%d %H:%M:%S') $status $name: $value (limit $limit)" | tee -a "$LOG_FILE"
}

cpu=$(vmstat 1 2 | tail -1 | awk '{print 100 - $15}')
mem=$(free | awk '/Mem:/ {printf "%.0f", ($2 - $7) / $2 * 100}')
disk=$(df -P / | awk 'NR==2 {print $5}' | tr -d '%')
procs=$(ps -e --no-headers | wc -l)

check "CPU %" "$cpu" "$CPU_LIMIT"
check "Memory %" "$mem" "$MEM_LIMIT"
check "Disk %" "$disk" "$DISK_LIMIT"
check "Processes" "$procs" "$PROC_LIMIT"
