#!/usr/bin/env bash
# ============================================================================
# Cài đặt dự án TuKA lần đầu (macOS / Linux). Windows: dùng tool/setup.ps1
#   bash tool/setup.sh
# Việc script làm:
#   1. Sinh thư mục android/ ios/ bằng flutter create (KHÔNG ghi đè lib/, pubspec)
#   2. Tải font giao diện vào assets/fonts và font thiệp vào firebase/seed/storage/fonts
#   3. flutter pub get
# Sau đó làm tiếp theo docs/SETUP.md (Firebase, quyền Android/iOS).
# ============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."

command -v flutter >/dev/null || { echo "Chưa cài Flutter: https://docs.flutter.dev/get-started/install"; exit 1; }

echo "==> 1/3 Sinh thư mục native (android, ios)"
flutter create --org vn.tuka --project-name tuka --platforms android,ios . >/dev/null
# flutter create sinh test/widget_test.dart mặc định dùng MyApp -> xóa để tránh lỗi test
rm -f test/widget_test.dart

GF="https://github.com/google/fonts/raw/main/ofl"
get() { echo "    tải $2"; curl -fsSL "$1" -o "$2"; }

echo "==> 2/3 Tải font (giấy phép OFL)"
mkdir -p assets/fonts firebase/seed/storage/fonts
for w in Regular Medium SemiBold Bold MediumItalic SemiBoldItalic; do
  get "$GF/bevietnampro/BeVietnamPro-$w.ttf" "assets/fonts/BeVietnamPro-$w.ttf"
done
get "$GF/notoserifdisplay/NotoSerifDisplay%5Bwdth,wght%5D.ttf" "assets/fonts/NotoSerifDisplay-Variable.ttf"
get "$GF/notoserifdisplay/NotoSerifDisplay-Italic%5Bwdth,wght%5D.ttf" "assets/fonts/NotoSerifDisplay-Italic-Variable.ttf"
get "$GF/dancingscript/DancingScript%5Bwght%5D.ttf" "firebase/seed/storage/fonts/DancingScript-Variable.ttf"
get "$GF/pattaya/Pattaya-Regular.ttf" "firebase/seed/storage/fonts/Pattaya-Regular.ttf"
get "$GF/charm/Charm-Regular.ttf" "firebase/seed/storage/fonts/Charm-Regular.ttf"

echo "==> 3/3 flutter pub get"
flutter pub get

echo ""
echo "Xong. Bước tiếp theo: docs/SETUP.md mục 3 (Firebase) và mục 5 (quyền Android/iOS)."
