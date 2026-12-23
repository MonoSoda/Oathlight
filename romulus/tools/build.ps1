# Baut romulus.apk ohne Gradle.
# Aufruf: build.ps1 -Jdk <JDK-Ordner> -BuildTools <build-tools-Ordner> -Platform <Ordner mit android.jar>
param([Parameter(Mandatory)]$Jdk, [Parameter(Mandatory)]$BuildTools, [Parameter(Mandatory)]$Platform)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$out = Join-Path $root 'build'
$jar = Join-Path $Platform 'android.jar'
$env:JAVA_HOME = $Jdk
$env:PATH = "$Jdk\bin;$env:PATH"
function Check($what) { if ($LASTEXITCODE -ne 0) { throw "$what fehlgeschlagen ($LASTEXITCODE)" } }

if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory -Force "$out\classes", "$out\dex" | Out-Null

& "$BuildTools\aapt2.exe" compile --dir "$root\res" -o "$out\res.zip"; Check 'aapt2 compile'
& "$BuildTools\aapt2.exe" link -o "$out\base.apk" -I $jar --manifest "$root\AndroidManifest.xml" -A "$root\assets" "$out\res.zip"; Check 'aapt2 link'
& "$Jdk\bin\javac.exe" -encoding UTF-8 -nowarn -source 11 -target 11 -classpath $jar -d "$out\classes" "$root\src\de\romulus\spiel\MainActivity.java"; Check 'javac'
$classes = Get-ChildItem "$out\classes" -Recurse -Filter *.class | ForEach-Object FullName
& "$Jdk\bin\java.exe" -cp "$BuildTools\lib\d8.jar" com.android.tools.r8.D8 --release --min-api 26 --lib $jar --output "$out\dex" $classes; Check 'd8'

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::Open("$out\base.apk", 'Update')
[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, "$out\dex\classes.dex", 'classes.dex')
$zip.Dispose()
& "$BuildTools\zipalign.exe" -f 4 "$out\base.apk" "$out\aligned.apk"; Check 'zipalign'

# Eigener Testschluessel: bleibt erhalten, damit Updates ueber die alte Version installiert werden koennen
$ks = Join-Path $root 'romulus-test.keystore'
if (-not (Test-Path $ks)) {
  & "$Jdk\bin\keytool.exe" -genkeypair -keystore $ks -storepass android -keypass android -alias romulus -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Romulus Test'; Check 'keytool'
}
$apk = Join-Path $root 'romulus.apk'
& "$Jdk\bin\java.exe" -jar "$BuildTools\lib\apksigner.jar" sign --ks $ks --ks-pass pass:android --ks-key-alias romulus --out $apk "$out\aligned.apk"; Check 'apksigner'
& "$Jdk\bin\java.exe" -jar "$BuildTools\lib\apksigner.jar" verify --verbose $apk; Check 'verify'
& "$BuildTools\aapt2.exe" dump badging $apk
