#!/bin/sh
set -e

CONFIG_FILE="/mosquitto/config/mosquitto.conf"
PASSWD_FILE="/mosquitto/config/passwd"

# 1. Generate the Mosquitto configuration file
echo "listener 1883" > "$CONFIG_FILE"
echo "persistence true" >> "$CONFIG_FILE"
echo "persistence_location /mosquitto/data/" >> "$CONFIG_FILE"

# 2. Handle MQTT authentication based on environment variables
if [ -n "$MQTT_USER" ] && [ -n "$MQTT_PASSWORD" ]; then
    echo "Configuring MQTT authentication..."
    touch "$PASSWD_FILE"
    mosquitto_passwd -b "$PASSWD_FILE" "$MQTT_USER" "$MQTT_PASSWORD"
    echo "allow_anonymous false" >> "$CONFIG_FILE"
    echo "password_file $PASSWD_FILE" >> "$CONFIG_FILE"
else
    echo "WARNING: Starting in anonymous mode (unsecured)"
    echo "allow_anonymous true" >> "$CONFIG_FILE"
fi

# 3. Start Mosquitto by replacing the PID 1 process (Important for Docker signals)
exec mosquitto -c "$CONFIG_FILE"
