<#
.SYNOPSIS
  Tests, builds and packs Character Battler for delivery.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\publish.ps1 -Version 1.0.0
.NOTES
  The result is in the folder "artifacts": a zip with two self-contained programs and the file SHA256SUMS.txt.
#>
param(
    [string]$Version = "1.0.0",
    [string]$Runtime = "win-x64",
    [switch]$SkipTests,
    [switch]$SkipGuiSmoke
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Find-Project([string]$name)
{
    $found = Get-ChildItem -Path $root -Recurse -Filter "$name.csproj" |
        Where-Object { $_.FullName -notmatch "\\(bin|obj|artifacts)\\" } |
        Select-Object -First 1
    if (-not $found) { throw "The project $name.csproj was not found under $root." }
    return $found.FullName
}

function Invoke-Step([string]$title, [scriptblock]$action)
{
    Write-Host ""
    Write-Host "== $title ==" -ForegroundColor Cyan
    $global:LASTEXITCODE = 0
    & $action
    if ($LASTEXITCODE -ne 0) { throw "Step failed: $title (exit code $LASTEXITCODE)" }
}

$artifacts = Join-Path $root "artifacts"
$package   = Join-Path $artifacts "CharacterBattler-$Version-$Runtime"
if (Test-Path $artifacts) { Remove-Item $artifacts -Recurse -Force }
New-Item -ItemType Directory -Path $package | Out-Null

# ---------- 1. tests ----------
if (-not $SkipTests)
{
    $tests = Find-Project "ProjectTests"
    Invoke-Step "Unit tests (Release)" { dotnet test $tests -c Release --nologo }
}

# ---------- 2. build: Release, self-contained, one file per program ----------
$publishArgs = @(
    "-c", "Release",
    "-r", $Runtime,
    "--self-contained", "true",
    "-p:PublishSingleFile=true",
    "-p:IncludeNativeLibrariesForSelfExtract=true",
    "-p:EnableCompressionInSingleFile=true",
    "-p:DebugType=None",
    "-p:DebugSymbols=false",
    "-p:Version=$Version",
    "--nologo"
)

$gui = Find-Project "Gui"
$cli = Find-Project "SOLID"
Invoke-Step "Publish the window (GUI)"          { dotnet publish $gui @publishArgs -o (Join-Path $artifacts "gui") }
Invoke-Step "Publish the console program (CLI)" { dotnet publish $cli @publishArgs -o (Join-Path $artifacts "cli") }

$guiExe = Join-Path $artifacts "gui\CharacterBattler.exe"
$cliExe = Join-Path $artifacts "cli\CharacterBattler.Cli.exe"
foreach ($exe in @($guiExe, $cliExe))
{
    if (-not (Test-Path $exe)) { throw "The expected file was not produced: $exe" }
}

# ---------- 3. smoke test of the built files (in a temporary data folder, so the data of the user are not touched) ----------
$smokeData = Join-Path ([IO.Path]::GetTempPath()) ("cb-smoke-" + [guid]::NewGuid().ToString("N"))
$env:CHARACTER_BATTLER_DATA = $smokeData
try
{
    Write-Host ""
    Write-Host "== Smoke test: console program ==" -ForegroundColor Cyan
    $output = ("help", "exit" | & $cliExe --chars --offline 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0) { throw "The console program ended with the code $LASTEXITCODE." }
    if ($output -notmatch "Characters CLI Mode Activated") { throw "The console program did not start correctly:`n$output" }
    Write-Host "OK"

    if (-not $SkipGuiSmoke)
    {
        Write-Host ""
        Write-Host "== Smoke test: window ==" -ForegroundColor Cyan
        $process = Start-Process -FilePath $guiExe -ArgumentList "--offline" -PassThru
        Start-Sleep -Seconds 10
        if ($process.HasExited) { throw "The window closed at once (exit code $($process.ExitCode))." }
        $null = $process.CloseMainWindow()
        if (-not $process.WaitForExit(5000)) { $process.Kill() }
        Write-Host "OK"
    }
}
finally
{
    Remove-Item Env:\CHARACTER_BATTLER_DATA -ErrorAction SilentlyContinue
    if (Test-Path $smokeData) { Remove-Item $smokeData -Recurse -Force -ErrorAction SilentlyContinue }
}

# ---------- 4. pack ----------
Copy-Item $guiExe $package
Copy-Item $cliExe $package
Copy-Item (Join-Path $root "README.md") $package

$zip = Join-Path $artifacts "CharacterBattler-$Version-$Runtime.zip"
Compress-Archive -Path $package -DestinationPath $zip -Force

$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
"$hash  $(Split-Path $zip -Leaf)" | Set-Content (Join-Path $artifacts "SHA256SUMS.txt") -Encoding ascii

Write-Host ""
Write-Host "Ready:" -ForegroundColor Green
Get-ChildItem $package | ForEach-Object { "  {0}  ({1:N1} MB)" -f $_.Name, ($_.Length / 1MB) }
Write-Host "  $zip"
Write-Host "  SHA-256: $hash"