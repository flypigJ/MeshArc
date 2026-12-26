param(
  [ValidateSet('default', 'release')]
  [string]$Product = 'default',
  [switch]$Unsigned
)

$ErrorActionPreference = 'Stop'
if ($Unsigned -and $Product -ne 'release') { throw '-Unsigned requires -Product release.' }

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$installedDevEcoHomes = Get-ChildItem -Path (Join-Path $env:ProgramFiles 'Huawei') `
  -Directory -Filter 'DevEco Studio*' -ErrorAction SilentlyContinue | ForEach-Object {
    $_.FullName
    Join-Path $_.FullName 'DevEco Studio'
  }
$devecoCandidates = @(
  $env:DEVECO_STUDIO_HOME,
  $env:DEVECO_HOME,
  'C:\Program Files\Huawei\DevEco Studio'
) + @($installedDevEcoHomes)
$devecoHome = $devecoCandidates |
  Where-Object { $_ -and (Test-Path (Join-Path $_ 'product-info.json')) } | Select-Object -First 1
if (-not $devecoHome) {
  throw 'DevEco Studio was not found.'
}

$sdkCandidates = @(
  $env:DEVECO_SDK_HOME,
  (Join-Path $projectRoot '.tools\harmony-sdk-26-release'),
  (Join-Path $env:LOCALAPPDATA 'OpenHarmony\Sdk\26.0.0-release'),
  (Join-Path $env:LOCALAPPDATA 'OpenHarmony\Sdk\26.0.0'),
  (Join-Path $devecoHome 'sdk')
) | Where-Object { $_ -and (Test-Path $_) }
$sdkHome = $sdkCandidates | Select-Object -First 1
$targetApiLevel = $env:TAILSCALE_OHOS_TARGET_API_LEVEL
$readelfCandidates = @(
  $(if ($targetApiLevel) { Join-Path $sdkHome "$targetApiLevel\native\llvm\bin\llvm-readelf.exe" }),
  (Join-Path $sdkHome 'default\openharmony\native\llvm\bin\llvm-readelf.exe')
) | Where-Object { $_ }
$readelf = $readelfCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $readelf) {
  throw "llvm-readelf was not found under $sdkHome"
}
$goLibrary = Join-Path $projectRoot 'native\go_bridge\dist\arm64-v8a\libtailscale_go.so'
$hapOutputDirectory = Join-Path $projectRoot "entry\build\$Product\outputs\default"
$hapPath = @('entry-default-signed.hap', 'entry-default-unsigned.hap') | ForEach-Object {
  Join-Path $hapOutputDirectory $_
} | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
$hap = if ($hapPath) { Get-Item -LiteralPath $hapPath } else { $null }

if (-not (Test-Path $goLibrary)) {
  throw 'The Go shared library is missing.'
}
if (-not $hap) {
  throw 'The HAP artifact is missing.'
}

function Assert-HardenedArm64SharedObject {
  param(
    [Parameter(Mandatory = $true)]
    [string]$BinaryPath,
    [Parameter(Mandatory = $true)]
    [string]$Label
  )
  $header = (& $readelf -h $BinaryPath) -join "`n"
  if ($LASTEXITCODE -ne 0 -or $header -notmatch 'Machine:\s+AArch64' -or $header -notmatch 'Type:\s+DYN') {
    throw "$Label is not an AArch64 ELF shared object."
  }

  $programHeaders = (& $readelf -l -W $BinaryPath) -join "`n"
  if ($LASTEXITCODE -ne 0) {
    throw "Could not read ELF program headers for $Label."
  }
  if ($programHeaders -notmatch '\bGNU_RELRO\b') {
    throw "$Label is missing the GNU_RELRO segment."
  }
  $gnuStackLines = @($programHeaders -split "\r?\n" | Where-Object { $_ -match '^\s*GNU_STACK\b' })
  if ($gnuStackLines.Count -eq 0) {
    throw "$Label is missing the GNU_STACK segment."
  }
  foreach ($stackLine in $gnuStackLines) {
    if ($stackLine -match 'GNU_STACK.*RWE' -or $stackLine -match '\s+[RW]*E\s+0x[0-9a-fA-F]+\s*$') {
      throw "$Label has an executable stack: $stackLine"
    }
  }

  $dynamicSection = (& $readelf -d -W $BinaryPath) -join "`n"
  if ($LASTEXITCODE -ne 0) {
    throw "Could not read ELF dynamic section for $Label."
  }
  if ($dynamicSection -notmatch '\(BIND_NOW\)' -and
    $dynamicSection -notmatch '\(FLAGS\).*\bBIND_NOW\b' -and
    $dynamicSection -notmatch '\(FLAGS_1\).*\bNOW\b') {
    throw "$Label is missing full RELRO eager binding (BIND_NOW)."
  }
}

# assembleApp rewrites pack.info with project-level JSON formatting and may
# move it to the end of the ZIP. Compare its data and every other file's bytes.
function Get-HapEntryValue($Entry) {
  $stream = $Entry.Open()
  try {
    if ($Entry.FullName -ceq 'pack.info') {
      $reader = [IO.StreamReader]::new($stream, [Text.Encoding]::UTF8)
      try {
        return ($reader.ReadToEnd() | ConvertFrom-Json | ConvertTo-Json -Depth 50 -Compress)
      } finally { $reader.Dispose() }
    }
    return (Get-FileHash -Algorithm SHA256 -InputStream $stream).Hash
  } finally { $stream.Dispose() }
}

function Assert-UnsignedHapContents($Standalone, $Embedded, $PackInfo) {
  if ($Standalone.Entries.Count -ne $Embedded.Entries.Count) {
    throw 'The embedded HAP file count differs from the standalone HAP.'
  }
  $expected = [Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
  foreach ($entry in $Standalone.Entries) {
    $expected.Add($entry.FullName, (Get-HapEntryValue $entry))
  }
  if (-not $expected.ContainsKey('pack.info') -or
      $expected['pack.info'] -cne ($PackInfo | ConvertTo-Json -Depth 50 -Compress)) {
    throw 'The standalone HAP and APP pack.info metadata differ.'
  }
  foreach ($entry in $Embedded.Entries) {
    if (-not $expected.ContainsKey($entry.FullName) -or
        $expected[$entry.FullName] -cne (Get-HapEntryValue $entry)) {
      throw "The embedded HAP differs from the standalone HAP at $($entry.FullName)."
    }
    [void]$expected.Remove($entry.FullName)
  }
}

Assert-HardenedArm64SharedObject -BinaryPath $goLibrary -Label 'The Go library'

$dynamic = (& $readelf -d -W $goLibrary) -join "`n"
if ($dynamic -notmatch 'SONAME.*libtailscale_go\.so') {
  throw 'The Go library does not expose the expected SONAME.'
}

$hapEntries = tar -tf $hap.FullName
$requiredEntries = @(
  'libs/arm64-v8a/libtailscale_go.so',
  'libs/arm64-v8a/libtailscale_ohos.so',
  'ets/modules.abc',
  'module.json'
)
foreach ($entry in $requiredEntries) {
  if ($hapEntries -notcontains $entry) {
    throw "HAP is missing required entry: $entry"
  }
}

$tempExtractDir = Join-Path ([IO.Path]::GetTempPath()) ("tailscaleohos-verify-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tempExtractDir | Out-Null
try {
  & tar -xf $hap.FullName -C $tempExtractDir 'libs/arm64-v8a/libtailscale_go.so' 'libs/arm64-v8a/libtailscale_ohos.so'
  if ($LASTEXITCODE -ne 0) {
    throw 'Failed to extract native shared libraries from HAP.'
  }
  foreach ($soEntry in @('libs/arm64-v8a/libtailscale_go.so', 'libs/arm64-v8a/libtailscale_ohos.so')) {
    $extractedSo = Join-Path $tempExtractDir ($soEntry -replace '/', [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $extractedSo)) {
      throw "Extracted HAP entry missing: $soEntry"
    }
    Assert-HardenedArm64SharedObject -BinaryPath $extractedSo -Label "HAP $soEntry"
  }
} finally {
  if ([IO.Directory]::Exists($tempExtractDir)) {
    [IO.Directory]::Delete($tempExtractDir, $true)
  }
}

$moduleJson = (tar -xOf $hap.FullName 'module.json') | ConvertFrom-Json
if ($moduleJson.app.apiReleaseType -ne 'Release') {
  throw "HAP uses a non-Release HarmonyOS API: $($moduleJson.app.apiReleaseType)"
}
if ($moduleJson.app.compileSdkVersion -match 'Beta|Canary') {
  throw "HAP compileSdkVersion is not a Release SDK: $($moduleJson.app.compileSdkVersion)"
}
if ($moduleJson.app.compileSdkVersion -notmatch '^26\.0\.0(?:\.|$)' -or
  [int]$moduleJson.app.minAPIVersion -ne 260000026 -or
  [int]$moduleJson.app.targetAPIVersion -ne 260000026) {
  throw 'HAP must compile, target and require HarmonyOS API 26.0.0.'
}

if ($Product -eq 'release') {
  $kind = if ($Unsigned) { 'unsigned' } else { 'signed' }
  if ($hap.Name -ne "entry-default-$kind.hap") {
    throw "Expected a $kind Release HAP, got $($hap.Name)"
  }
  if ($moduleJson.app.debug -eq $true) {
    throw 'Release HAP must have app.debug = false.'
  }
  $appJson = Get-Content -Raw (Join-Path $projectRoot 'AppScope\app.json5') | ConvertFrom-Json
  if ([int64]$moduleJson.app.versionCode -ne [int64]$appJson.app.versionCode -or
    $moduleJson.app.versionName -ne $appJson.app.versionName) {
    throw "Release HAP version ($($moduleJson.app.versionName)/$($moduleJson.app.versionCode)) does not match AppScope/app.json5 ($($appJson.app.versionName)/$($appJson.app.versionCode))."
  }
  $appOutputDirectory = Join-Path $projectRoot 'build\outputs\release'
  $apps = @(Get-ChildItem -LiteralPath $appOutputDirectory -Filter "*-$kind.app" -File -ErrorAction SilentlyContinue)
  if ($apps.Count -ne 1) {
    throw "Expected exactly one $kind release .app under $appOutputDirectory"
  }
  $app = $apps[0]
  $appEntries = tar -tf $app.FullName
  if ($appEntries -notcontains 'pack.info') {
    throw "Release .app is missing pack.info: $($app.FullName)"
  }
  $packInfo = (tar -xOf $app.FullName 'pack.info') | ConvertFrom-Json
  if ([int64]$packInfo.summary.app.version.code -ne [int64]$appJson.app.versionCode -or
      $packInfo.summary.app.version.name -ne $appJson.app.versionName) {
    throw 'Release .app pack.info version does not match AppScope/app.json5.'
  }
  if ($Unsigned) {
    if ($moduleJson.app.bundleName -ne $appJson.app.bundleName -or
        $packInfo.summary.app.bundleName -ne $appJson.app.bundleName) {
      throw 'Unexpected unsigned Release bundle name.'
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($app.FullName)
    try {
      $entries = @($archive.Entries | Where-Object { $_.FullName -like '*.hap' })
      if ($entries.Count -ne 1) { throw 'Expected one embedded entry HAP.' }
      $content = $entries[0].Open()
      try {
        $embedded = [IO.Compression.ZipArchive]::new($content, [IO.Compression.ZipArchiveMode]::Read)
        try {
          $standalone = [IO.Compression.ZipFile]::OpenRead($hap.FullName)
          try {
            Assert-UnsignedHapContents $standalone $embedded $packInfo
          } finally { $standalone.Dispose() }
        } finally { $embedded.Dispose() }
      } finally { $content.Dispose() }
    } finally { $archive.Dispose() }
  }
  Write-Host "Verified $kind release APP ($($packInfo.summary.app.version.name) / $($packInfo.summary.app.version.code)): $($app.FullName)"
}

Write-Host "Verified $Product HAP using Release SDK $($moduleJson.app.compileSdkVersion), API 26-only, hardened AArch64 Go/N-API (RELRO/BIND_NOW/NX): $($hap.FullName)"
