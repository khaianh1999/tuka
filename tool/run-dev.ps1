# Chạy TuKA (flavor dev) trên emulator/thiết bị Android, dùng bộ công cụ ở D:\dev.
#   powershell -ExecutionPolicy Bypass -File tool\run-dev.ps1
$env:JAVA_HOME = "D:\dev\jdk17"
$env:ANDROID_HOME = "D:\dev\android-sdk"
$env:GRADLE_USER_HOME = "D:\dev\gradle"
$env:PUB_CACHE = "D:\dev\pub-cache"
$env:ANDROID_AVD_HOME = "D:\dev\avd"
$env:Path = "D:\dev\flutter\bin;D:\dev\jdk17\bin;D:\dev\android-sdk\platform-tools;$env:Path"
Set-Location (Join-Path $PSScriptRoot "..")
flutter run --flavor dev --dart-define-from-file=config/app_config.dev.json @args
