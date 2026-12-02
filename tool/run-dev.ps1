# Chạy TuKA (flavor dev) trên emulator/thiết bị Android.
#   powershell -ExecutionPolicy Bypass -File tool\run-dev.ps1
if (Test-Path "D:\dev\flutter\bin") {
  $env:JAVA_HOME = "D:\dev\jdk17"
  $env:ANDROID_HOME = "D:\dev\android-sdk"
  $env:GRADLE_USER_HOME = "D:\dev\gradle"
  $env:PUB_CACHE = "D:\dev\pub-cache"
  $env:ANDROID_AVD_HOME = "D:\dev\avd"
  $env:Path = "D:\dev\flutter\bin;D:\dev\jdk17\bin;D:\dev\android-sdk\platform-tools;$env:Path"
} else {
  if (-not $env:ANDROID_HOME -and (Test-Path "$env:LOCALAPPDATA\Android\Sdk")) {
    $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
  }
  $extraPaths = @()
  if (Test-Path "C:\flutter\bin") { $extraPaths += "C:\flutter\bin" }
  if ($env:ANDROID_HOME) {
    $extraPaths += "$env:ANDROID_HOME\platform-tools"
    $extraPaths += "$env:ANDROID_HOME\emulator"
  }
  if ($extraPaths.Count -gt 0) {
    $env:Path = ($extraPaths -join ";") + ";$env:Path"
  }
}

# Tự động bật emulator nếu chưa có thiết bị Android nào đang kết nối
$adb = if ($env:ANDROID_HOME) { Join-Path $env:ANDROID_HOME "platform-tools\adb.exe" } else { "adb" }
$emu = if ($env:ANDROID_HOME) { Join-Path $env:ANDROID_HOME "emulator\emulator.exe" } else { "emulator" }
$devices = & $adb devices 2>$null | Select-String "\s+device$"
if (-not $devices) {
  $avds = & $emu -list-avds 2>$null | Where-Object { $_.Trim() -ne "" }
  if ($avds) {
    $avdName = ($avds | Select-Object -First 1).Trim()
    Write-Host "Dang khoi dong may ao Android: $avdName ..."
    Start-Process -FilePath $emu -ArgumentList "-avd", $avdName
    & $adb wait-for-device | Out-Null
    while ((& $adb shell getprop sys.boot_completed 2>$null).Trim() -ne "1") {
      Start-Sleep -Seconds 2
    }
    Write-Host "May ao da san sang!"
  }
}

Set-Location (Join-Path $PSScriptRoot "..")
flutter run --flavor dev --dart-define-from-file=config/app_config.dev.json @args
