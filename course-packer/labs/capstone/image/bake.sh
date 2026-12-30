#!/bin/sh
set -eu

# Packer supplies RELEASE from the validated template variable. An unset
# value fails the build rather than baking a page without a release.
# Write into nginx's document root inside the build container, not the host.
printf '%s\n' \
  '<!doctype html><html lang="en"><meta charset="utf-8"><title>Packer workshop</title>' \
  "<h1>Packer workshop release ${RELEASE}</h1></html>" \
  > /usr/share/nginx/html/index.html
