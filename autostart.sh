#!/usr/bin/env bash
# Starts the API and page now, and each time an Ubuntu terminal opens (this laptop only).
# They stop about 10 seconds after the last terminal closes, because "linger" is off.
systemctl --user enable --now "$(dirname "$(realpath "$0")")"/systemd/*.service
