$ErrorActionPreference = 'Stop'
$sdkLine = Get-Content -LiteralPath "$PSScriptRoot/android/local.properties" -ErrorAction SilentlyContinue |
    Where-Object { $_ -match '^sdk\.dir=' } | Select-Object -First 1
$sdk = if ($sdkLine) {
    $sdkLine.Substring(8).Replace('\\', '\').Replace('\:', ':')
} elseif ($env:ANDROID_HOME) {
    $env:ANDROID_HOME
} else {
    Join-Path $env:LOCALAPPDATA 'Android\Sdk'
}
$android = Join-Path $sdk 'cmdline-tools\latest\bin\android.exe'
$packages = @('ndk/28.2.13676358', 'platforms/android-36')
$missing = @($packages | Where-Object { -not (Test-Path -LiteralPath "$sdk/$_/source.properties") })
if ($missing.Count) {
    if (-not (Test-Path -LiteralPath $android)) { throw "Android CLI ausente em $android" }
    & $android --no-metrics "--sdk=$sdk" sdk install @missing
    if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar $missing" }
}
foreach ($package in $packages) {
    if (-not (Test-Path -LiteralPath "$sdk/$package/source.properties")) {
        throw "Pacote ausente em $sdk/$package"
    }
}
Write-Host "NDK e plataforma Android verificados em $sdk"
