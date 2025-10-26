#!/bin/sh
set -e

# Decide which service is primary using ACTIVE_POOL env
if [ "${ACTIVE_POOL:-blue}" = "green" ]; then
  PRIMARY_HOST="app_green:3000";
  BACKUP_HOST="app_blue:3000";
else
  PRIMARY_HOST="app_blue:3000";
  BACKUP_HOST="app_green:3000";
fi

# Replace placeholders in template
sed "s|__PRIMARY__|${PRIMARY_HOST}|g; s|__BACKUP__|${BACKUP_HOST}|g" /etc/nginx/nginx.tmpl.conf > /etc/nginx/nginx.conf

# start nginx in foreground (image CMD will ensure daemon off)
exec "$@"
