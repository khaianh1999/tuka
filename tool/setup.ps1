# ============================================================================
# Cài đặt dự án TuKA lần đầu trên Windows (PowerShell). Chỉ build được Android;
# build iOS cần máy Mac (xem docs/SETUP.md).
#   powershell -ExecutionPolicy Bypass -File tool\setup.ps1
# ============================================================================
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Error "Chưa cài Flutter: https://docs.flutter.dev/get-started/install/windows"
}

Write-Host "==> 1/3 Sinh thư mục native (android, ios)"
flutter create --org vn.tuka --project-name tuka --platforms android,ios . | Out-Null
Remove-Item -ErrorAction SilentlyContinue test\widget_test.dart

$GF = "https://github.com/google/fonts/raw/main/ofl"
function Get-Font($url, $out) { Write-Host "    tải $out"; Invoke-WebRequest -Uri $url -OutFile $out }

Write-Host "==> 2/3 Tải font (giấy phép OFL)"
New-Item -ItemType Directory -Force assets\fonts, firebase\seed\storage\fonts | Out-Null
foreach ($w in "Regular","Medium","SemiBold","Bold","MediumItalic","SemiBoldItalic") {
  Get-Font "$GF/bevietnampro/BeVietnamPro-$w.ttf" "assets\fonts\BeVietnamPro-$w.ttf"
}
Get-Font "$GF/notoserifdisplay/NotoSerifDisplay%5Bwdth,wght%5D.ttf" "assets\fonts\NotoSerifDisplay-Variable.ttf"
Get-Font "$GF/notoserifdisplay/NotoSerifDisplay-Italic%5Bwdth,wght%5D.ttf" "assets\fonts\NotoSerifDisplay-Italic-Variable.ttf"
Get-Font "$GF/dancingscript/DancingScript%5Bwght%5D.ttf" "firebase\seed\storage\fonts\DancingScript-Variable.ttf"
Get-Font "$GF/pattaya/Pattaya-Regular.ttf" "firebase\seed\storage\fonts\Pattaya-Regular.ttf"
Get-Font "$GF/charm/Charm-Regular.ttf" "firebase\seed\storage\fonts\Charm-Regular.ttf"

Write-Host "==> 3/3 flutter pub get"
flutter pub get
Write-Host "`nXong. Tiếp theo: docs\SETUP.md mục 3 (Firebase) và mục 5 (quyền Android/iOS)."
