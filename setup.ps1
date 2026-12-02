$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter is not in PATH. Install Flutter or add its bin directory to PATH.' }
# Generate native platform wrappers without replacing the supplied Dart source.
$backup = Join-Path ([System.IO.Path]::GetTempPath()) ('pocketpantry-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $backup | Out-Null
Copy-Item lib,test,pubspec.yaml,README.md -Destination $backup -Recurse
try {
  flutter create --project-name pocket_pantry --org com.pocketpantry --platforms=android,ios .
  if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }
} finally {
  Remove-Item lib,test -Recurse -Force
  Copy-Item "$backup/lib","$backup/test","$backup/pubspec.yaml","$backup/README.md" -Destination . -Recurse -Force
  Remove-Item $backup -Recurse -Force
}
$manifest='android/app/src/main/AndroidManifest.xml'
if (Test-Path $manifest) {
  $s=Get-Content $manifest -Raw
  if ($s -notmatch 'android.permission.INTERNET') { $s=$s -replace '(<manifest[^>]*>)','$1`n    <uses-permission android:name="android.permission.INTERNET" />'; $s=$s.Replace('`n',"`n") }
  $s=$s -replace 'android:label="pocket_pantry"','android:label="PocketPantry"'
  Set-Content $manifest $s -Encoding utf8
}
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
