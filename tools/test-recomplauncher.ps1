param(
 [Parameter(Mandatory=$true)][string]$PackageFolder,
 [Parameter(Mandatory=$true)][string]$RomZip,
 [Parameter(Mandatory=$true)][string]$TestRoot
)
$ErrorActionPreference='Stop'
$PackageFolder=(Resolve-Path -LiteralPath $PackageFolder).Path
$RomZip=(Resolve-Path -LiteralPath $RomZip).Path
$TestRoot=[IO.Path]::GetFullPath($TestRoot)
if(Test-Path -LiteralPath $TestRoot){throw 'Choose a new test directory; tests never overwrite an existing profile'}
New-Item -ItemType Directory -Force $TestRoot | Out-Null
$data=Join-Path $TestRoot 'managed data with spaces'
$sourceHash=(Get-FileHash -LiteralPath $RomZip -Algorithm SHA256).Hash
function Invoke-Game([string[]]$Arguments,[bool]$Managed=$true){
 $info=[Diagnostics.ProcessStartInfo]::new((Join-Path $PackageFolder 'Moon-Patrol.exe'))
 $info.UseShellExecute=$false;$info.CreateNoWindow=$true
 $info.RedirectStandardOutput=$true;$info.RedirectStandardError=$true
 $info.StandardOutputEncoding=[Text.Encoding]::UTF8;$info.StandardErrorEncoding=[Text.Encoding]::UTF8
 foreach($arg in $Arguments){$info.ArgumentList.Add($arg)}
 $info.WorkingDirectory=$TestRoot
 $info.Environment['APPDATA']=Join-Path $TestRoot 'standalone profile'
 if($Managed){$info.Environment['RECOMPLAUNCHER']='1';$info.Environment['RECOMPLAUNCHER_DATA']=$data}
 else {$info.Environment.Remove('RECOMPLAUNCHER')|Out-Null;$info.Environment.Remove('RECOMPLAUNCHER_DATA')|Out-Null}
 $process=[Diagnostics.Process]::Start($info)
 $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
 if(-not $process.WaitForExit(180000)){$process.Kill($true);throw 'Game test timed out'}
 $output=$stdout.GetAwaiter().GetResult()+$stderr.GetAwaiter().GetResult()
 return @{Code=$process.ExitCode;Text=$output}
}
$first=Invoke-Game @('--prepare',('--game='+$RomZip))
if($first.Code -ne 0 -or $first.Text -notmatch 'progress 1 Ready to play'){throw $first.Text}
if(-not (Test-Path -LiteralPath (Join-Path $data 'ROMs/mpatrol.zip'))){throw 'No retained ROM'}
$before=(Get-FileHash -LiteralPath (Join-Path $data 'prepare.done.json')).Hash
$again=Invoke-Game @('--prepare')
if($again.Code -ne 0 -or $again.Text -notmatch 'progress 1 Already built'){throw $again.Text}
if((Get-FileHash -LiteralPath (Join-Path $data 'prepare.done.json')).Hash -ne $before){throw 'No-op prepare changed marker'}
# A killed process leaves scratch and an open-lock file. OS releases the handle;
# its next run must remove leftovers even when no new content build is necessary.
$stale=Join-Path $data 'cache/prepare-staging/scratch-interrupted'
New-Item -ItemType Directory -Force $stale | Out-Null
[IO.File]::WriteAllText((Join-Path $stale 'partial.txt'),'interrupted')
$recovered=Invoke-Game @('--prepare')
if($recovered.Code -ne 0 -or (Test-Path -LiteralPath $stale)){throw 'Interrupted staging was not recovered'}
# Missing completion marker means rebuild from retained copy, without asking for the source.
Remove-Item -LiteralPath (Join-Path $data 'prepare.done.json')
$rebuild=Invoke-Game @('--prepare')
if($rebuild.Code -ne 0 -or $rebuild.Text -notmatch 'progress 1 Ready to play'){throw $rebuild.Text}
# Invalid input is actionable and must leave the previous content untouched.
Add-Type -AssemblyName System.IO.Compression.FileSystem
$bad=Join-Path $TestRoot 'wrong.zip'
$zip=[IO.Compression.ZipFile]::Open($bad,[IO.Compression.ZipArchiveMode]::Create)
try {$entry=$zip.CreateEntry('mp-s1.1a');$stream=$entry.Open();$stream.WriteByte(0);$stream.Dispose()} finally {$zip.Dispose()}
$contentHash=(Get-FileHash -LiteralPath (Join-Path $data 'GameData/asset-index.json')).Hash
$invalid=Invoke-Game @('--prepare',('--game='+$bad))
if($invalid.Code -ne 2 -or $invalid.Text -notmatch 'wrong-input game'){throw $invalid.Text}
if((Get-FileHash -LiteralPath (Join-Path $data 'GameData/asset-index.json')).Hash -ne $contentHash){throw 'Bad ROM replaced working content'}
# A marker cut off by a crash must not get stuck on the next update.
[IO.File]::WriteAllText((Join-Path $data 'prepare.done.json'),'{truncated')
$rebuild=Invoke-Game @('--prepare')
if($rebuild.Code -ne 0){throw $rebuild.Text}
# Run the shipped game through the stable entry point; all data must stay managed.
$play=Invoke-Game @('--headless','--quit-after','3')
if($play.Code -ne 0 -or $play.Text -match 'SCRIPT ERROR'){throw ('Exit '+$play.Code+': '+$play.Text)}
$log=Get-Content -LiteralPath (Join-Path $data 'logs/game.log') -Raw
if($log -notmatch 'Godot Engine' -or $log -match 'SCRIPT ERROR'){throw $log}
if(-not (Test-Path -LiteralPath (Join-Path $data 'settings/score.cfg'))){throw 'Settings written outside managed data'}
if(Test-Path -LiteralPath (Join-Path $TestRoot 'standalone profile')){throw 'Managed run touched the ordinary profile'}
if((Get-FileHash -LiteralPath $RomZip -Algorithm SHA256).Hash -ne $sourceHash){throw 'Source ROM modified'}
# Existing standalone runtime, without wrapper or launcher flags, still uses its usual profile.
$info=[Diagnostics.ProcessStartInfo]::new((Join-Path $PackageFolder 'Runtime/Moon-Patrol-Game.exe'))
$info.UseShellExecute=$false;$info.CreateNoWindow=$true
$info.Environment.Remove('RECOMPLAUNCHER_DATA')|Out-Null
$info.Environment.Remove('RECOMPLAUNCHER')|Out-Null
$info.Environment['APPDATA']=Join-Path $TestRoot 'standalone profile'
$info.ArgumentList.Add('--quit-after');$info.ArgumentList.Add('3')
$process=[Diagnostics.Process]::Start($info);$process.WaitForExit()
if($process.ExitCode -ne 0){throw 'Unmanaged startup failed'}
'RECOMPLAUNCHER PASS: windowless prepare, UTF-8 progress, retained-copy rebuild, no-op update, cancelled staging recovery, stable entry-point startup, managed settings/logs, unchanged standalone startup, unmodified source ROM. Run source --smoke-test separately for gameplay and saves; release exports omit debug assertions.'

