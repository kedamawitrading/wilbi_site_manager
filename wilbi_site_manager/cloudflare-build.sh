#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="3.47.9"
FLUTTER_SHA256="25ed8c3c29d51a7353f2a944310b478af8214920639524b19c50a19e6c044c5a"
FLUTTER_ROOT="${HOME}/.cache/flutter/${FLUTTER_VERSION}"
FLUTTER_ARCHIVE_URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"

: "${SUPABASE_URL:?Set SUPABASE_URL in the Cloudflare build environment}"
: "${SUPABASE_PUBLISHABLE_KEY:?Set SUPABASE_PUBLISHABLE_KEY in the Cloudflare build environment}"
: "${APP_ENV:?Set APP_ENV=production in the Cloudflare build environment}"
if [[ "${APP_ENV}" != "production" ]]; then
  echo "Cloudflare production builds require APP_ENV=production" >&2
  exit 1
fi

if [[ ! -x "${FLUTTER_ROOT}/bin/flutter" ]]; then
  mkdir -p "${FLUTTER_ROOT}"
  archive_path="$(mktemp)"
  trap 'rm -f "${archive_path}"' EXIT

  curl --fail --location --retry 3 "${FLUTTER_ARCHIVE_URL}" --output "${archive_path}"
  echo "${FLUTTER_SHA256}  ${archive_path}" | sha256sum --check --status
  tar -xJf "${archive_path}" --directory "${FLUTTER_ROOT}" --strip-components=1
fi

export PATH="${FLUTTER_ROOT}/bin:${PATH}"

flutter config --no-analytics
flutter precache --web
flutter pub get
flutter build web --release --no-pub \
  --dart-define="APP_ENV=${APP_ENV}" \
  --dart-define="SUPABASE_URL=${SUPABASE_URL}" \
  --dart-define="SUPABASE_PUBLISHABLE_KEY=${SUPABASE_PUBLISHABLE_KEY}"
