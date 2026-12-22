#!/bin/sh
set -eu

/generate-runtime-config.sh

exec nginx -g 'daemon off;'
