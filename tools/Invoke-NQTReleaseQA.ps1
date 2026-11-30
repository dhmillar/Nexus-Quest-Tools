[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Archive,
    [string]$ExpectedVersion,
    [string]$VerifiedRoot,
    [string]$ReferenceRoot,
    [string]$FixtureRoot,
    [string]$LuaDll="$env:ProgramFiles\obs-studio\bin\64bit\lua51.dll",
    [string]$OutRoot=(Join-Path ([IO.Path]::GetTempPath()) 'NQT-release-qa'),
    [string[]]$AdditionalFixtures=@(),
    [string[]]$OnlyFixtures=@(),
    [string]$HelperManifest
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Resolve-Full([string]$Path) {(Resolve-Path -LiteralPath $Path).Path}
$zip=Resolve-Full $Archive
if($VerifiedRoot){$VerifiedRoot=Resolve-Full $VerifiedRoot}
if($ReferenceRoot){$ReferenceRoot=Resolve-Full $ReferenceRoot}
if(!$FixtureRoot){
    $FixtureRoot=@((Join-Path $PSScriptRoot 'tests'),(Join-Path $PSScriptRoot '../tests'),(Join-Path (Get-Location) 'tests')) |
        Where-Object {Test-Path -LiteralPath (Join-Path $_ 'test-waypoint-lifecycle.lua')} | Select-Object -First 1
    if(!$FixtureRoot){throw 'Cannot locate tests/. Pass -FixtureRoot or run in the repository.'}
}
$FixtureRoot=Resolve-Full $FixtureRoot
if($HelperManifest){$HelperManifest=Resolve-Full $HelperManifest}
$env:NQT_QA_LUA_DLL=Resolve-Full $LuaDll
if('NqtArchiveLua' -as [type]) {} else {
    Add-Type @"
using System;
using System.Reflection;
using System.Runtime.InteropServices;
public static class NqtArchiveLua {
    public static void Initialize(string path) {
        if (loaded) return;
        NativeLibrary.SetDllImportResolver(typeof(NqtArchiveLua).Assembly, delegate(string name, Assembly a, DllImportSearchPath? s) {
            return name == "nqt-audit-lua51" ? NativeLibrary.Load(path) : IntPtr.Zero;
        });
        loaded=true;
    }
    private static bool loaded;
    const string Lib="nqt-audit-lua51";
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)] public static extern IntPtr luaL_newstate();
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)] public static extern void luaL_openlibs(IntPtr p);
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)] public static extern int luaL_loadfile(IntPtr p, string file);
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)] public static extern int lua_pcall(IntPtr p, int a, int b, int c);
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)] public static extern IntPtr lua_tolstring(IntPtr p, int i, IntPtr size);
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)] public static extern void lua_close(IntPtr p);
}
"@
}
[NqtArchiveLua]::Initialize($env:NQT_QA_LUA_DLL)
function Manifest([string]$Folder) {
    $folder=Resolve-Full $Folder
    @(Get-ChildItem -LiteralPath $folder -Recurse -File | ForEach-Object {
        $_.FullName.Substring($folder.Length+1).Replace('\','/')+' '+(Get-FileHash -LiteralPath $_.FullName).Hash
    } | Sort-Object)
}
function Version([string]$Folder) {
    $version=Select-String -LiteralPath (Join-Path $Folder 'NQT.toc') -Pattern '^## Version: ([0-9]+\.[0-9]+\.[0-9]+)$'
    if(!$version){throw "Missing exact version in $Folder"}
    $version.Matches[0].Groups[1].Value
}
function RootAndParent([string]$Path) {
    if(Test-Path -LiteralPath (Join-Path $Path 'NQT/NQT.toc')) {return @{Root=Join-Path $Path 'NQT';Parent=$Path}}
    if(Test-Path -LiteralPath (Join-Path $Path 'NQT.toc')) {return @{Root=$Path;Parent=Split-Path -Parent $Path}}
    throw "Not an addon extraction: $Path"
}
function LuaQuote([string]$Path){
    $Path=$Path.Replace('\','/')
    $eq=''
    while($Path.Contains("]$eq]")){$eq+="="}
    "[$eq[$Path]$eq]"
}
function RunCase([string]$Where,[string]$Fixture,[string]$ConsoleLog,[string]$Wrapper) {
    [Environment]::CurrentDirectory=$Where
    $f=LuaQuote $Fixture
    $out=LuaQuote $ConsoleLog
    $source="local output=assert(io.open($out,'w'));print=function(...) local parts={} for i=1,select('#',...) do parts[i]=tostring(select(i,...)) end output:write(table.concat(parts,string.char(9)),string.char(10));output:flush() end;local fn=assert(loadfile($f));fn();output:close()"
    [IO.File]::WriteAllText($Wrapper,$source,[Text.UTF8Encoding]::new($false))
    $state=[NqtArchiveLua]::luaL_newstate()
    if($state -eq [IntPtr]::Zero){throw 'Lua state unavailable'}
    try{
        [NqtArchiveLua]::luaL_openlibs($state)
        $code=[NqtArchiveLua]::luaL_loadfile($state,$Wrapper)
        if($code -eq 0){$code=[NqtArchiveLua]::lua_pcall($state,0,0,0)}
        if($code -ne 0){throw [Runtime.InteropServices.Marshal]::PtrToStringAnsi([NqtArchiveLua]::lua_tolstring($state,-1,[IntPtr]::Zero))}
    } finally {[NqtArchiveLua]::lua_close($state)}
}
$fixtureGroups=[ordered]@{
    'native pin logic'=@('test-waypoint-lifecycle.lua','test-native-waypoint-route.lua','test-native-route-empty-view.lua')
    'terrain'=@('test-feralas-native-pin-relay.lua','test-elwynn-goldshire-native-bypass.lua','test-alliance-tirisfal-silverpine-native-pin.lua')
    'route redraw'=@('test-minimap-route.lua','test-route-continuity.lua','test-walking-quest-stage.lua')
    'quest log or objective'=@('test-quest-auto-focus.lua','test-questie-independence.lua','test-gray-quest-abandon.lua','test-quest-hud.lua','test-quest-mobs.lua')
    'Nearby Services'=@('test-town-service-data.lua','test-town-services.lua','test-town-located-trainers.lua','test-town-classic-reference.lua')
    'added'=$AdditionalFixtures
}
if($OnlyFixtures.Count -gt 0){
    if($AdditionalFixtures.Count -gt 0){throw 'OnlyFixtures and AdditionalFixtures are mutually exclusive'}
    $fixtureGroups=[ordered]@{'targeted replay'=$OnlyFixtures}
}
foreach($file in $fixtureGroups.Values | ForEach-Object {$_}){
    if($file -notmatch '^[a-zA-Z0-9_.-]+\.lua$' -or !(Test-Path -LiteralPath (Join-Path $FixtureRoot $file) -PathType Leaf)){throw "Absent or invalid fixture: $file"}
}
$OutRoot=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutRoot)
$run=Join-Path $OutRoot ('run-'+[guid]::NewGuid().ToString('N'))
$unpack=Join-Path $run 'archive'
$log=Join-Path $run 'logs'
New-Item -ItemType Directory -Path $log -Force|Out-Null
Expand-Archive -LiteralPath $zip -DestinationPath $unpack
$target=RootAndParent $unpack
$actual=Version $target.Root
if($ExpectedVersion -and $actual -ne $ExpectedVersion){throw "Expected $ExpectedVersion, got $actual"}
$files=Manifest $target.Root
if($VerifiedRoot){
    $proof=RootAndParent $VerifiedRoot
    if(Compare-Object $files (Manifest $proof.Root)){throw 'Archive differs from supplied verified extraction'}
}
$prior=$null
if($ReferenceRoot){
    $sourceReference=RootAndParent $ReferenceRoot
    $priorVersion=Version $sourceReference.Root
    $priorFiles=Manifest $sourceReference.Root
    $refCopy=Join-Path $run 'reference'
    New-Item -ItemType Directory -Path $refCopy -Force|Out-Null
    Copy-Item -LiteralPath $sourceReference.Root -Destination (Join-Path $refCopy 'NQT') -Recurse
    $prior=RootAndParent $refCopy
    if(Compare-Object $priorFiles (Manifest $prior.Root)){throw 'Reference copy does not match its source'}
}
function FixtureHelpers([string[]]$destinations) {
    if(!$HelperManifest){return}
    $repo=Split-Path -Parent $FixtureRoot
    $definition=Get-Content -LiteralPath $HelperManifest -Raw | ConvertFrom-Json
    $seenPaths=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach($entry in $definition.files) {
        $relative=$entry.path
        $hash=$entry.sha256
        if($relative -notmatch '^(tests|tools)/[a-zA-Z0-9_-][a-zA-Z0-9_.-]*\.(lua|tsv|json)$' -or $hash -notmatch '^[A-Fa-f0-9]{64}$' -or !$seenPaths.Add($relative)){throw "Invalid/duplicate fixture helper: $relative"}
        $source=Join-Path $repo $relative
        $file=Get-Item -LiteralPath $source -ErrorAction Stop
        $parent=$file.Directory
        $forbidden=[IO.FileAttributes]::ReparsePoint
        if($file.PSIsContainer -or ($file.Attributes -band $forbidden) -or ($parent.Attributes -band $forbidden) -or (Get-FileHash -LiteralPath $source).Hash -ne $hash){throw "Fixture helper failed SHA256 or reparse validation: $relative"}
        foreach($destination in $destinations) {
            $targetHelper=Join-Path $destination $relative
            if(Test-Path -LiteralPath $targetHelper){throw "Fixture helper would overlay ZIP/reference content: $relative"}
            New-Item -ItemType Directory -Path (Split-Path -Parent $targetHelper) -Force|Out-Null
            Copy-Item -LiteralPath $source -Destination $targetHelper
            if((Get-FileHash -LiteralPath $targetHelper).Hash -ne $hash){throw "Bad scratch fixture-helper copy: $relative"}
        }
    }
}
$fixtureParents=@($target.Parent)
if($prior){$fixtureParents+=$prior.Parent}
FixtureHelpers $fixtureParents
$rows=[Collections.Generic.List[object]]::new()
$cwd=[Environment]::CurrentDirectory
try {
    foreach($group in $fixtureGroups.Keys){
        foreach($file in $fixtureGroups[$group]){
            $results=@{};$failure=@{}
            foreach($side in @('prior','candidate')){
                $spec=if($side -eq 'prior'){$prior}else{$target}
                if(!$spec){continue}
                $prefix=Join-Path $log "$side-$file"
                $ms=[Diagnostics.Stopwatch]::StartNew()
                $s='PASS';$errorDetail=''
                try {RunCase $spec.Parent (Join-Path $FixtureRoot $file) "$prefix.log" "$prefix-wrapper.lua"} catch {$s='FAIL';$errorDetail=$_.Exception.Message}
                $ms.Stop()
                @("$s $($ms.ElapsedMilliseconds)ms",$errorDetail)|Set-Content -LiteralPath "$prefix.result"
                $results[$side]=$s;$failure[$side]=$errorDetail
            }
            $phase=if($results['candidate'] -eq 'PASS'){'PASS'}elseif($group -ne 'added' -and $results['prior'] -eq 'FAIL' -and $failure['prior'] -eq $failure['candidate']){'BASELINE_FAILURE'}else{'REGRESSION'}
            $row=[pscustomobject]@{group=$group;fixture=$file;prior=$results['prior'];candidate=$results['candidate'];classification=$phase}
            $rows.Add($row)
            Write-Host ("{0,-18} {1}" -f $phase,$file)
        }
    }
} finally {[Environment]::CurrentDirectory=$cwd}
if(Compare-Object $files (Manifest $target.Root)){throw 'Candidate fixture modified the archive extraction'}
if($prior -and (Compare-Object $priorFiles (Manifest $prior.Root))){throw 'Fixture modified the reference extraction'}
$rows | Export-Csv -LiteralPath (Join-Path $run 'summary.csv') -NoTypeInformation
$info=[ordered]@{candidate=$actual;archiveSHA256=(Get-FileHash -LiteralPath $zip).Hash;files=$files.Count;verifiedMirror=[bool]$VerifiedRoot;reference=if($prior){$priorVersion}else{$null};logs=$log}
$info | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'manifest.json')
Write-Host "QA: $run"
if($rows | Where-Object classification -EQ 'REGRESSION'){throw 'Regression gate failed.'}

if(!($rows | Where-Object classification -EQ 'PASS')){throw 'No fixture passed. Invalid gate.'}
