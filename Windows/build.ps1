param([switch]$Package, [switch]$Smoke)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$version = '1.1.0'
if ($env:RELEASE_TAG -and $env:RELEASE_TAG -ne "v$version") { throw 'Version mismatch' }
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.Component.MSBuild -property installationPath
$csc = Join-Path $vs 'MSBuild\Current\Bin\Roslyn\csc.exe'
$fx = "${env:ProgramFiles(x86)}\Reference Assemblies\Microsoft\Framework\.NETFramework\v4.8"
$sdk = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\UnionMetadata\10.0.*\Windows.winmd" |
    Sort-Object -Property { [version]$_.Directory.Name } -Descending | Select-Object -First 1
if (!$sdk) { throw 'Windows SDK 10.0.18362 or later is required.' }
$flags = @('/nologo','/langversion:latest','/platform:x64','/deterministic+','/optimize+','/debug-','/codepage:65001',
    "/reference:$fx\Facades\System.Runtime.dll", "/reference:$fx\Facades\System.Runtime.InteropServices.WindowsRuntime.dll",
    "/reference:$fx\Facades\System.Collections.dll", "/reference:$fx\Facades\System.Threading.Tasks.dll",
    "/reference:$fx\System.Runtime.WindowsRuntime.dll", "/reference:$($sdk.FullName)")
if (!(Test-Path "$fx\System.Runtime.WindowsRuntime.dll")) {
    $flags = $flags | Where-Object { $_ -notlike '*\System.Runtime.WindowsRuntime.dll' }
    $rt = Get-ChildItem "$env:windir\Microsoft.NET\assembly\GAC_MSIL\System.Runtime.WindowsRuntime\*\System.Runtime.WindowsRuntime.dll" | Select-Object -First 1
    if (!$rt) { throw 'Missing System.Runtime.WindowsRuntime' }
    $flags += "/reference:$($rt.FullName)"
}
$src = (Get-ChildItem Windows\Sources\*.cs).FullName
New-Item .build\win, .build\preview, dist -ItemType Directory -Force | Out-Null
function Invoke-Checked([string]$file, [string[]]$options) {
    $p = Start-Process -FilePath $file -ArgumentList $options -PassThru
    if (!$p.WaitForExit(45000)) { $p.Kill(); throw "Timeout in $file" }
    if ($p.ExitCode) { throw "$file failed ($($p.ExitCode))" }
}
& $csc @flags /target:exe /main:QuietBar.Tests /out:.build\Tests.exe @src Windows\Tests\Tests.cs Windows\Tests\Desktop.cs
if ($LASTEXITCODE) { throw 'Test compilation failed' }
if ($Smoke -and $env:GITHUB_ACTIONS -eq 'true') {
    & .\.build\Tests.exe --desktop
} else {
    & .\.build\Tests.exe
}
if ($LASTEXITCODE) { throw 'Tests failed' }
& $csc @flags /target:winexe /win32icon:Windows\QuietBar.ico /out:.build\win\QuietBar.exe @src
if ($LASTEXITCODE) { throw 'Compilation failed' }
$exe = (Resolve-Path .build\win\QuietBar.exe).Path
if ((Get-Item $exe).VersionInfo.FileVersion -ne "$version.0") { throw 'EXE version mismatch' }
if ($Smoke) {
    Invoke-Checked $exe @('--preview', '".build\preview"')
    if (!(Test-Path .build\preview\en.png) -or !(Test-Path .build\preview\zh.png)) { throw 'Missing previews' }
}
if (!$Package) { return }
$compiler = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (!(Test-Path $compiler)) { throw 'Install Inno Setup 6.3+ to build the installer.' }
Copy-Item LICENSE .build\win\LICENSE
$base = "QuietBar-$version-Windows-x64"
Compress-Archive -Path .build\win\QuietBar.exe,.build\win\LICENSE -DestinationPath "dist\$base.zip" -Force
& $compiler /Qp Windows\QuietBar.iss
if ($LASTEXITCODE) { throw 'Inno Setup failed' }
if ($Smoke -and $env:GITHUB_ACTIONS -eq 'true') {
    $folder = Join-Path $env:RUNNER_TEMP 'QuietBar-Test'
    Invoke-Checked ".\dist\$base.exe" @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',"/DIR=`"$folder`"")
    if ((Get-FileHash "$folder\QuietBar.exe").Hash -ne (Get-FileHash $exe).Hash) { throw 'Installed EXE differs' }
    Invoke-Checked "$folder\unins000.exe" @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART')
    if (Test-Path "$folder\QuietBar.exe") { throw 'Uninstall failed' }
    Write-Host 'Per-user setup and uninstall passed.'
}
Get-FileHash "dist\$base.exe","dist\$base.zip" | ForEach-Object {
    $_.Hash.ToLowerInvariant() + '  ' + (Split-Path $_.Path -Leaf)
} | Set-Content dist\SHA256SUMS-Windows -Encoding ascii
