#!/bin/bash
# Checks if an application is up or down using its HTTP status code.
# Usage: bash app_health.sh <url>

URL=${1:-https://wisecow.localhost}

code=$(curl -k -s -o /dev/null -w "%{http_code}" --max-time 10 "$URL")

if [ "$code" -ge 200 ] && [ "$code" -lt 400 ]; then
  echo "UP: $URL is working (status $code)"
else
  echo "DOWN: $URL is not working (status $code)"
  exit 1
fi
