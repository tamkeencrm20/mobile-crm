#!/usr/bin/env bash
# Copy the web app's translations into the mobile bundle.
#
# The two products must say the same thing in the same words: a status named
# "متابعة لاحقة" on the website cannot be "متابعة" in the app, or the team
# ends up describing the same pipeline two ways. Rather than maintain a second
# set of 440 keys, the app ships the web app's files and this script refreshes
# them. Run it after any wording change on the web, then rebuild.
set -euo pipefail
cd "$(dirname "$0")/.."
cp ../client/src/i18n/ar.json ../client/src/i18n/en.json assets/i18n/
echo "translations synced from client/src/i18n"
