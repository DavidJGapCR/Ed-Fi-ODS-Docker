#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Licensed to the Ed-Fi Alliance under one or more agreements.
# The Ed-Fi Alliance licenses this file to you under the Apache License, Version 2.0.
# See the LICENSE and NOTICES files in the project root for more information.

# Imports the "edfi" realm used by Admin App, starts Keycloak, and creates the
# Admin App administrator user if it doesn't exist yet.
set -e

KCADM="/opt/keycloak/bin/kcadm.sh"
KCADM_CONFIG="--config /tmp/kcadm.config"

sed -e "s|{{BASE_URL}}|${BASE_URL}|g" \
    -e "s|{{BASE_URL_DEV}}|http://localhost:3333|g" \
    -e "s|{{KEYCLOAK_EDFIADMINAPP_CLIENT_SECRET}}|${KEYCLOAK_EDFIADMINAPP_CLIENT_SECRET}|g" \
    -e "s|{{KEYCLOAK_EDFIADMINAPP_DEV_CLIENT_SECRET}}|${KEYCLOAK_EDFIADMINAPP_CLIENT_SECRET}-dev|g" \
    /tmp/realm-config.tmpl > /tmp/realm-config.json

/opt/keycloak/bin/kc.sh import --file /tmp/realm-config.json --override true

/opt/keycloak/bin/kc.sh start-dev &
KEYCLOAK_PID=$!

until $KCADM config credentials --server http://localhost:8080/auth --realm master \
    --user "$KC_BOOTSTRAP_ADMIN_USERNAME" --password "$KC_BOOTSTRAP_ADMIN_PASSWORD" $KCADM_CONFIG > /dev/null 2>&1; do
  sleep 5
done

if [ -z "$($KCADM get users -r edfi -q exact=true -q username="$ADMINAPP_ADMIN_USER" --fields id --format csv --noquotes $KCADM_CONFIG)" ]; then
  $KCADM create users -r edfi -s username="$ADMINAPP_ADMIN_USER" -s email="$ADMINAPP_ADMIN_USER" \
    -s emailVerified=true -s enabled=true -s firstName=Admin -s lastName=User $KCADM_CONFIG
  $KCADM set-password -r edfi --username "$ADMINAPP_ADMIN_USER" --new-password "$ADMINAPP_ADMIN_PASSWORD" $KCADM_CONFIG
fi

touch /tmp/ready
wait $KEYCLOAK_PID
