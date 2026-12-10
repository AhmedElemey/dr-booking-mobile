#!/usr/bin/env bash
set -euo pipefail
export ISOLATED_OTP
ISOLATED_OTP=$(python3 -c 'import secrets; print(100000 + secrets.randbelow(900000))')
echo "::add-mask::$ISOLATED_OTP"
(
  cd isolated-backend/src/Moonlight.Api
  ASPNETCORE_ENVIRONMENT=Development ASPNETCORE_URLS=http://127.0.0.1:5267 \
    ConnectionStrings__Default='Host=127.0.0.1;Port=5432;Database=android_isolated_fixture;Username=postgres;Password=isolated-fixture' \
    Auth__FixedOtp="$ISOLATED_OTP" Jobs__Enabled=false Reminders__Enabled=false \
    Logging__LogLevel__Default=Error \
    dotnet bin/Debug/net8.0/Moonlight.Api.dll
) > "${RUNNER_TEMP}/isolated-backend.log" 2>&1 &
api=$!
trap 'kill "$api"' EXIT
for _ in $(seq 1 45); do
  if curl -fsS http://127.0.0.1:5267/health -o "${RUNNER_TEMP}/isolated-health.json"; then break; fi
  sleep 2
done
curl -fsS http://127.0.0.1:5267/health -o "${RUNNER_TEMP}/isolated-health.json"
adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
python3 tool/emulator/isolated_registration.py shots
