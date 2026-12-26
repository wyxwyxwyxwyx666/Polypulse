$ErrorActionPreference = 'Stop'

$androidDir = $PSScriptRoot
$repoRoot   = Split-Path -Parent $androidDir
$buildDir   = Join-Path $androidDir 'build'
$outApk     = Join-Path $buildDir 'POLYPULSE.apk'

$jdkHome    = if ($env:JAVA_HOME) { $env:JAVA_HOME } else { throw 'Please set JAVA_HOME' }
$sdkRoot    = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT } else { Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$btDir      = Join-Path $sdkRoot 'build-tools\36.1.0'
$androidJar = Join-Path $sdkRoot 'platforms\android-34\android.jar'

$aapt2      = Join-Path $btDir 'aapt2.exe'
$d8         = Join-Path $btDir 'd8.bat'
$zipalign   = Join-Path $btDir 'zipalign.exe'
$apksigner  = Join-Path $btDir 'apksigner.bat'
$javac      = Join-Path $jdkHome 'bin\javac.exe'
$jar        = Join-Path $jdkHome 'bin\jar.exe'
$keytool    = Join-Path $jdkHome 'bin\keytool.exe'

if (Test-Path $buildDir) { Remove-Item $buildDir -Recurse -Force }
$assetsStage = Join-Path $buildDir 'assets'
New-Item -ItemType Directory -Force -Path (Join-Path $buildDir 'gen'), (Join-Path $buildDir 'classes'), (Join-Path $buildDir 'dex'), $assetsStage | Out-Null
Copy-Item (Join-Path $repoRoot 'index.html') (Join-Path $assetsStage 'index.html') -Force

& $aapt2 compile --dir (Join-Path $androidDir 'res') -o (Join-Path $buildDir 'res.zip')
if ($LASTEXITCODE -ne 0) { throw 'aapt2 compile failed' }

& $aapt2 link `
  -o (Join-Path $buildDir 'unaligned.apk') `
  -I $androidJar `
  --manifest (Join-Path $androidDir 'AndroidManifest.xml') `
  --java (Join-Path $buildDir 'gen') `
  -A $assetsStage `
  (Join-Path $buildDir 'res.zip') `
  --auto-add-overlay
if ($LASTEXITCODE -ne 0) { throw 'aapt2 link failed' }

$javaFiles = @(
  (Join-Path $buildDir 'gen\com\polypulse\app\R.java'),
  (Join-Path $androidDir 'src\com\polypulse\app\MainActivity.java')
)
& $javac -source 8 -target 8 -encoding UTF-8 -Xlint:-options -bootclasspath $androidJar -d (Join-Path $buildDir 'classes') @javaFiles
if ($LASTEXITCODE -ne 0) { throw 'javac failed' }

$classFiles = Get-ChildItem (Join-Path $buildDir 'classes') -Recurse -Filter '*.class' | Select-Object -ExpandProperty FullName
& $d8 --lib $androidJar --min-api 24 --output (Join-Path $buildDir 'dex') @classFiles
if ($LASTEXITCODE -ne 0) { throw 'd8 failed' }

& $jar uf (Join-Path $buildDir 'unaligned.apk') -C (Join-Path $buildDir 'dex') classes.dex
if ($LASTEXITCODE -ne 0) { throw 'jar inject failed' }

& $zipalign -f -p 4 (Join-Path $buildDir 'unaligned.apk') (Join-Path $buildDir 'aligned.apk')
if ($LASTEXITCODE -ne 0) { throw 'zipalign failed' }

$ksPass = if ($env:KEYSTORE_PASS) { $env:KEYSTORE_PASS } else { 'android-dev-keystore' }
$ksPath = Join-Path $androidDir 'polypulse.keystore'
if (-not (Test-Path $ksPath)) {
  & $keytool -genkeypair -keystore $ksPath -storetype PKCS12 `
    -alias polypulse -keyalg RSA -keysize 2048 -validity 10000 `
    -storepass $ksPass -keypass $ksPass `
    -dname 'CN=POLYPULSE, OU=App, O=Personal, L=Local, ST=Local, C=CN'
  if ($LASTEXITCODE -ne 0) { throw 'keytool failed' }
}

& $apksigner sign `
  --ks $ksPath `
  --ks-pass "pass:$ksPass" `
  --ks-key-alias polypulse `
  --key-pass "pass:$ksPass" `
  --out $outApk `
  (Join-Path $buildDir 'aligned.apk')
if ($LASTEXITCODE -ne 0) { throw 'apksigner sign failed' }

& $apksigner verify $outApk
if ($LASTEXITCODE -ne 0) { throw 'apksigner verify failed' }
Write-Output "Built signed APK: $outApk"
