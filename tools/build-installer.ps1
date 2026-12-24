param(
 [Parameter(Mandatory=$true)][string]$Godot,
 [Parameter(Mandatory=$true)][string]$WindowsTemplate,
 [Parameter(Mandatory=$true)][string]$NodeExe,
 [Parameter(Mandatory=$true)][string]$FbneoDll
)
$ErrorActionPreference='Stop'
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$Godot=(Resolve-Path -LiteralPath $Godot).Path
$WindowsTemplate=(Resolve-Path -LiteralPath $WindowsTemplate).Path
$NodeExe=(Resolve-Path -LiteralPath $NodeExe).Path
$FbneoDll=(Resolve-Path -LiteralPath $FbneoDll).Path
$build=Join-Path $root 'build'
$dist=Join-Path $root 'dist'
New-Item -ItemType Directory -Force $build,$dist | Out-Null
& $NodeExe (Join-Path $PSScriptRoot 'check-rom-free.cjs')
if($LASTEXITCODE -ne 0){throw 'Source audit failed'}
$template=Join-Path $build 'windows-template.exe'
Copy-Item -LiteralPath $WindowsTemplate -Destination $template -Force
# Keep the Godot export template's PE resources intact. The portable launcher,
# uninstaller and installer receive the project icon separately.
$presetPath=Join-Path $root 'game\export_presets.cfg'
$original=Get-Content -LiteralPath $presetPath -Raw
try {
 $configured=$original.Replace('custom_template/release=""','custom_template/release="'+$template.Replace('\','/')+'"')
 Set-Content -LiteralPath $presetPath -Value $configured
 & $Godot --headless --path (Join-Path $root 'game') --editor --import --quit
 if($LASTEXITCODE -ne 0){throw 'Godot import failed'}
 & $Godot --headless --path (Join-Path $root 'game') --export-release 'Windows ROM Import'
 if($LASTEXITCODE -ne 0){throw 'Godot export failed'}
} finally {Set-Content -LiteralPath $presetPath -Value $original}
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$source=Join-Path $root 'installer\Installer.cs'
$manifest=Join-Path $root 'installer\rom-manifest.txt'
$icon=Join-Path $root 'game\assets\icon.ico'
$references=@('/r:System.Windows.Forms.dll','/r:System.Drawing.dll','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll')
$stage=Join-Path $build ('stage-'+[Guid]::NewGuid().ToString('N'))
$tools=Join-Path $stage 'ImportTools'
New-Item -ItemType Directory -Force $tools | Out-Null
Copy-Item -LiteralPath $NodeExe -Destination (Join-Path $tools 'node.exe')
Copy-Item -LiteralPath $FbneoDll -Destination (Join-Path $tools 'fbneo_libretro.dll')
Copy-Item (Join-Path $root 'installer\Import\*.cjs'),(Join-Path $root 'installer\Import\*LICENSE.txt'),$manifest -Destination $tools
& (Join-Path $PSScriptRoot 'compile-managed.ps1') -Output (Join-Path $tools 'RenderAudio.exe') -Sources @((Join-Path $root 'installer/Import/RenderAudio.cs'))
if($LASTEXITCODE -ne 0){throw 'Audio frontend compilation failed'}
Copy-Item -LiteralPath (Join-Path $build 'Moon-Patrol.exe') -Destination (Join-Path $stage 'Moon-Patrol.exe')
& $csc /nologo /target:winexe /define:UNINSTALLER ('/out:'+(Join-Path $stage 'Uninstall.exe')) "/win32icon:$icon" @references $source
if($LASTEXITCODE -ne 0){throw 'Uninstaller compilation failed'}
$docs=Join-Path $stage 'Docs'
New-Item -ItemType Directory -Force $docs | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'README.md'),(Join-Path $root 'THIRD-PARTY-NOTICES.md') -Destination $docs
Copy-Item (Join-Path $root 'docs\*.md') -Destination $docs
Copy-Item -LiteralPath (Join-Path $root 'licenses') -Destination (Join-Path $docs 'licenses') -Recurse
$notices=Join-Path $docs 'Import-Tool-Licenses'
New-Item -ItemType Directory -Force $notices | Out-Null
Copy-Item (Join-Path $root 'installer\Import\*LICENSE.txt') -Destination $notices
$payload=Join-Path $build ('payload-'+[Guid]::NewGuid().ToString('N')+'.zip')
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($stage,$payload,[IO.Compression.CompressionLevel]::Optimal,$false)
$output=Join-Path $dist 'Moon-Patrol-HD-1.1.0-ROM-Import-Setup.exe'
& $csc /nologo /target:winexe "/out:$output" "/win32icon:$icon" @references "/resource:$payload,payload.zip" "/resource:$manifest,rom-manifest.txt" $source
if($LASTEXITCODE -ne 0){throw 'Installer compilation failed'}
Set-Content -LiteralPath (Join-Path $build 'latest-payload.txt') -Value $payload
Get-FileHash -LiteralPath $output -Algorithm SHA256
