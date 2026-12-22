#!/bin/sh
# Generates the dashboard's runtime configuration every time the container starts:
#   1. config.js, read by the browser (see src/api/config.ts for the client-side resolution
#      order) - controls whether the frontend calls the API same-origin (default, empty) or an
#      absolute external URL.
#   2. The active nginx config, rendered from nginx.conf.template - controls where this
#      container's own /api/ reverse proxy forwards requests to internally.
#
# This is what makes a single pre-built image deployable anywhere without a rebuild: nothing
# here is baked in at `npm run build` / `docker build` time, and no real deployment
# address/domain/IP is hardcoded anywhere in this script or its defaults.
#
# Paths are overridable via env vars so this script can be exercised in isolation outside the
# real container filesystem - see tests/generate-runtime-config.test.sh.
set -eu

API_BASE_URL="${API_BASE_URL:-}"
API_UPSTREAM="${API_UPSTREAM:-http://api:8000}"
CONFIG_JS_PATH="${CONFIG_JS_PATH:-/usr/share/nginx/html/config.js}"
NGINX_TEMPLATE_PATH="${NGINX_TEMPLATE_PATH:-/etc/nginx/templates/default.conf.template}"
NGINX_CONF_OUTPUT_PATH="${NGINX_CONF_OUTPUT_PATH:-/etc/nginx/conf.d/default.conf}"

# Strip any trailing slash so "${API_UPSTREAM}/api/" (in the nginx template) and the frontend's
# leading-slash paths never combine into a double slash.
API_UPSTREAM="${API_UPSTREAM%/}"
API_BASE_URL="${API_BASE_URL%/}"

# Defense-in-depth: reject values that could break out of the double-quoted JS string literal in
# config.js (a quote or backslash) or that have no business being in a URL (a space). Real URLs
# never need these characters, so rejecting is safe and fails loudly at container startup
# instead of silently producing broken or exploitable JavaScript. Implemented via `grep -F`
# (fixed-string search) rather than shell case-pattern character classes, since the latter has
# known portability rough edges across minimal POSIX shells (e.g. BusyBox ash, used by this
# image's nginx:alpine base).
validate_url_like() {
    name="$1"
    value="$2"
    allow_empty="$3"

    if [ -z "$value" ]; then
        if [ "$allow_empty" = "yes" ]; then
            return 0
        fi
        echo "ERROR: $name must not be empty" >&2
        exit 1
    fi

    case "$value" in
        http://*|https://*) ;;
        *)
            echo "ERROR: $name must start with http:// or https:// (got: $value)" >&2
            exit 1
            ;;
    esac

    if printf '%s' "$value" | grep -qF '"'; then
        echo "ERROR: $name must not contain a double quote (got: $value)" >&2
        exit 1
    fi
    if printf '%s' "$value" | grep -qF '\'; then
        echo "ERROR: $name must not contain a backslash (got: $value)" >&2
        exit 1
    fi
    if printf '%s' "$value" | grep -qF ' '; then
        echo "ERROR: $name must not contain a space (got: $value)" >&2
        exit 1
    fi
}

validate_url_like "API_BASE_URL" "$API_BASE_URL" "yes"
validate_url_like "API_UPSTREAM" "$API_UPSTREAM" "no"

mkdir -p "$(dirname "$CONFIG_JS_PATH")"
cat > "$CONFIG_JS_PATH" <<EOF
window.__PHT_CONFIG__ = {
  apiBaseUrl: "${API_BASE_URL}",
};
EOF

mkdir -p "$(dirname "$NGINX_CONF_OUTPUT_PATH")"
API_UPSTREAM="$API_UPSTREAM" envsubst '${API_UPSTREAM}' < "$NGINX_TEMPLATE_PATH" > "$NGINX_CONF_OUTPUT_PATH"

echo "Runtime config generated: API_BASE_URL='${API_BASE_URL}' (empty = same-origin), API_UPSTREAM='${API_UPSTREAM}'"
