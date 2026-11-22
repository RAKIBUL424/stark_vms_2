#!/usr/bin/env bash
set -e

RENDER_URL="${1:-https://vms-backend-qfgi.onrender.com}"
echo "=========================================="
echo " Building Stark VMS Flutter Web Production"
echo " Backend Target: $RENDER_URL"
echo "=========================================="

cd "$(dirname "$0")/vms_frontend"
flutter pub get
flutter build web --release --dart-define=API_URL="$RENDER_URL"

echo ""
echo "✓ Production web bundle compiled successfully!"
echo "✓ Ready to deploy: vms_frontend/build/web"
