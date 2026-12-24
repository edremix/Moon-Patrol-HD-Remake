param(
 [Parameter(Mandatory=$true)][string]$Output,
 [Parameter(Mandatory=$true)][string[]]$Sources,
 [ValidateSet('exe','winexe')][string]$Target='exe'
)
$ErrorActionPreference='Stop'
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
# Roslyn performs a normal deterministic, optimized Framework build. No packer,
# obfuscator, random padding, strong-name-as-signature substitute or AV exclusions.
$sdks=@(& dotnet --list-sdks)
if($LASTEXITCODE -ne 0){throw 'Install the official .NET SDK to compile managed tools'}
$sdk=$sdks | Where-Object {$_ -match '^\d+\.\d+\.\d+ \['} | Select-Object -Last 1
if($sdk -notmatch '^(\S+) \[(.+)\]$'){throw 'No installed .NET SDK found'}
$compiler=Join-Path $Matches[2] ($Matches[1]+'/Roslyn/bincore/csc.dll')
$framework=Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319'
$arguments=@($compiler,'/nologo','/nostdlib+','/platform:x64','/optimize+','/debug-','/deterministic+','/highentropyva+','/utf8output')
$arguments+=('/target:'+$Target)
$arguments+=('/out:'+[IO.Path]::GetFullPath($Output))
$arguments+=('/pathmap:'+$root+'=/_/MoonPatrolHD')
$arguments+=('/win32manifest:'+(Join-Path $root 'launcher/app.manifest'))
$arguments+=('/win32icon:'+(Join-Path $root 'game/assets/icon.ico'))
foreach($reference in @('mscorlib','System','System.Core','System.Drawing','System.Web.Extensions','System.Windows.Forms')){$arguments+=('/reference:'+(Join-Path $framework ($reference+'.dll')))}
$arguments+=(Join-Path $root 'launcher/AssemblyInfo.cs')
foreach($source in $Sources){$arguments+=(Resolve-Path -LiteralPath $source).Path}
& dotnet @arguments
if($LASTEXITCODE -ne 0){throw 'Managed compilation failed'}
Write-Output ('Managed compiler: '+$sdk)
