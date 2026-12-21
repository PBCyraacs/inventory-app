#!/usr/bin/env bash
# Starts the API and page now, and each time Ubuntu starts (this laptop only).
systemctl --user enable --now "$(dirname "$(realpath "$0")")"/systemd/*.service
