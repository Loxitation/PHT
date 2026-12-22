#!/bin/sh
# Lightweight, Docker-independent regression test for generate-runtime-config.sh. For full
# confidence this also needs to run inside the real Alpine/BusyBox container image (see the
# dashboard-docker job in .github/workflows/ci.yml), since minor shell dialect differences exist
# between environments; this script is a fast local sanity check during development.
set -eu

script_dir="$(cd "$(dirname "$0")" && pwd)"
script_under_test="$script_dir/../generate-runtime-config.sh"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

template_path="$work_dir/default.conf.template"
cat > "$template_path" <<'EOF'
location /api/ {
    proxy_pass ${API_UPSTREAM}/api/;
}
EOF

pass_count=0
fail_count=0

assert_contains() {
    file="$1"
    needle="$2"
    description="$3"
    if grep -qF "$needle" "$file"; then
        pass_count=$((pass_count + 1))
        echo "PASS: $description"
    else
        fail_count=$((fail_count + 1))
        echo "FAIL: $description (expected to find: $needle)"
        echo "--- actual content of $file ---"
        cat "$file"
    fi
}

run_generator() {
    config_js="$work_dir/config.js"
    conf_out="$work_dir/default.conf"
    rm -f "$config_js" "$conf_out"
    CONFIG_JS_PATH="$config_js" \
    NGINX_TEMPLATE_PATH="$template_path" \
    NGINX_CONF_OUTPUT_PATH="$conf_out" \
    API_BASE_URL="${1-}" \
    API_UPSTREAM="${2-http://api:8000}" \
    sh "$script_under_test"
}

echo "=== Test 1: defaults (no API_BASE_URL, no API_UPSTREAM) ==="
if run_generator "" "" >"$work_dir/out1.log" 2>&1; then
    assert_contains "$work_dir/config.js" 'apiBaseUrl: "",' "default API_BASE_URL is empty (same-origin)"
    assert_contains "$work_dir/default.conf" 'proxy_pass http://api:8000/api/;' "default API_UPSTREAM is http://api:8000"
else
    fail_count=$((fail_count + 1))
    echo "FAIL: Test 1 should have succeeded with defaults"
    cat "$work_dir/out1.log"
fi

echo "=== Test 2: custom absolute API_BASE_URL and API_UPSTREAM ==="
if run_generator "https://example.test" "http://custom-api:9000" >"$work_dir/out2.log" 2>&1; then
    assert_contains "$work_dir/config.js" 'apiBaseUrl: "https://example.test",' "custom API_BASE_URL is reflected"
    assert_contains "$work_dir/default.conf" 'proxy_pass http://custom-api:9000/api/;' "custom API_UPSTREAM is reflected"
else
    fail_count=$((fail_count + 1))
    echo "FAIL: Test 2 should have succeeded with a valid custom config"
    cat "$work_dir/out2.log"
fi

echo "=== Test 3: trailing slash on API_UPSTREAM must not produce a double slash ==="
if run_generator "" "http://custom-api:9000/" >"$work_dir/out3.log" 2>&1; then
    assert_contains "$work_dir/default.conf" 'proxy_pass http://custom-api:9000/api/;' "trailing slash is stripped, no double slash"
else
    fail_count=$((fail_count + 1))
    echo "FAIL: Test 3 should have succeeded"
    cat "$work_dir/out3.log"
fi

echo "=== Test 4: API_BASE_URL with an embedded double quote must be rejected ==="
if run_generator 'https://example.test"; alert(1); //' "" >"$work_dir/out4.log" 2>&1; then
    fail_count=$((fail_count + 1))
    echo "FAIL: Test 4 should have been rejected (exit non-zero) but succeeded"
else
    assert_contains "$work_dir/out4.log" "ERROR" "unsafe API_BASE_URL (quote) is rejected with an error"
fi

echo "=== Test 5: API_UPSTREAM with a space must be rejected ==="
if run_generator "" "http://custom api:9000" >"$work_dir/out5.log" 2>&1; then
    fail_count=$((fail_count + 1))
    echo "FAIL: Test 5 should have been rejected (exit non-zero) but succeeded"
else
    assert_contains "$work_dir/out5.log" "ERROR" "unsafe API_UPSTREAM (space) is rejected with an error"
fi

echo "=== Test 6: API_BASE_URL without http(s) prefix must be rejected ==="
if run_generator "not-a-url" "" >"$work_dir/out6.log" 2>&1; then
    fail_count=$((fail_count + 1))
    echo "FAIL: Test 6 should have been rejected (exit non-zero) but succeeded"
else
    assert_contains "$work_dir/out6.log" "ERROR" "API_BASE_URL without http(s) prefix is rejected"
fi

echo ""
echo "Results: $pass_count passed, $fail_count failed"
[ "$fail_count" -eq 0 ]
