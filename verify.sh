#!/usr/bin/env bash
set -euo pipefail


BASE=http://localhost:8080/version
BLUE_CHAOS=http://localhost:8081/chaos/start?mode=error
BLUE_STOP=http://localhost:8081/chaos/stop


echo "Checking baseline (should be blue)..."
for i in {1..5}; do
h=$(curl -s -D - $BASE -o /dev/null | tr -d '\r' | sed -n 's/^X-App-Pool: //Ip' | tr -d '\n')
s=$(curl -s -o /dev/null -w "%{http_code}" $BASE)
echo "request $i -> status=$s pool=$h"
if [ "$s" != "200" ] || [ "$h" != "blue" ]; then
echo "Baseline failed: expected blue and 200"; exit 1
fi
done


echo "Starting chaos on blue..."
curl -s -X POST "$BLUE_CHAOS" > /dev/null
sleep 0.5


# hammer for up to 10s trying to ensure all responses are 200 and pool=green
start=$(date +%s)
end=$((start + 10))
count=0
bad=0
green=0
while [ $(date +%s) -lt $end ]; do
status=$(curl -s -o /dev/null -w "%{http_code}" $BASE)
pool=$(curl -s -D - $BASE -o /dev/null | tr -d '\r' | sed -n 's/^X-App-Pool: //Ip' | tr -d '\n') || pool=""
count=$((count+1))
if [ "$status" != "200" ]; then bad=$((bad+1)); fi
if [ "$pool" = "green" ]; then green=$((green+1)); fi
sleep 0.1
done


echo "Requests: $count, non-200: $bad, green: $green"
if [ $bad -ne 0 ]; then
echo "FAIL: observed non-200 responses during chaos"; exit 1
fi
pct=$(awk "BEGIN{print ($green/$count)*100}")
if (( $(echo "$pct < 95" | bc -l) )); then
echo "FAIL: less than 95% responses from green ($pct%)"; exit 1
fi


echo "Stopping chaos..."
curl -s -X POST "$BLUE_STOP" > /dev/null


echo "VERIFICATION PASSED"
