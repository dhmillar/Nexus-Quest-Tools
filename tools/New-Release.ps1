$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$addon = Join-Path $root 'NQT'
$expected = @('BagItemLevels.lua','BagItemLocks.lua','Bindings.xml','ClassicDB.COPYRIGHT.md','ClassicDB.LICENSE.md','ClassicQuestDropReferences.lua','ClassicQuestMobReferences.lua','Core.lua','DungeonCatalog.lua','DungeonFinderTools.lua','DungeonPosition.lua','EverlootDrops.lua','ForeverQuestFacts.lua','ForeverTownPins.lua','ForeverVerifiedEndpoints.lua','FriendlyDisplay.lua','GuidedBatch.lua','GuidedSequence.lua','HunterAmmo.lua','HunterAmmoVendor.lua','HunterDeadzone.lua','HunterDeadzone.tga','ItemLockRed.tga','JourneyRecommendations.lua','LeftoverTrash.tga','LevelGuide.lua','LevelGuideBatchView.lua','LevelGuideData.lua','LevelGuideGivers.lua','LevelGuideObjectiveText.lua','LevelGuideWindowControls.tga','LevelGuideZoneRanges.lua','MacroMobTooltip.lua','MapCoordinates.lua','MinimapAT.tga','NQT.toc','NQTDB.lua','NQTDBDryComponents.lua','NQTDBDryLandmarks.lua','NQTDBRouteTiles.lua','NQTDBRouteWorld0.lua','NQTDBRouteWorld1.lua','NQTDBWalking.lua','NextMob.lua','Options.lua','PartyPerson.tga','PartyProgress.lua','PetBar.lua','PlayerXPBar.lua','Portrait.lua','QuestHUD.lua','QuestItems.lua','QuestLeftovers.lua','QuestMenu.lua','QuestMobData.lua','QuestMobs.lua','QuestStartAlert.lua','Quests.lua','QueueBadge.tga','README.md','ResumeAuto.tga','Route.lua','RouteData.License.txt','RouteData.Notice.md','ShareArrow.tga','SmartBuff.lua','SmartTarget.lua','Target.lua','TownServices.lua','Transit.lua','VendorIcons.lua','Walking.lua','WorldRoute.lua')
$files = @(Get-ChildItem -LiteralPath $addon -Force)
if (Compare-Object ($files.Name | Sort-Object) ($expected | Sort-Object)) { throw 'Review any new or missing addon file before packaging.' }
if ($files | Where-Object { $_.PSIsContainer -or ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }) { throw 'Unexpected addon directory or linked file.' }
$toc = Get-Content -LiteralPath (Join-Path $addon 'NQT.toc')
$version = [regex]::Match(($toc -join "`n"), '(?m)^## Version: (\d+\.\d+\.\d+)\s*$').Groups[1].Value
if (-not $version -or -not ($toc -match '^## Interface: 16001\s*$')) { throw 'Expected a Forever TOC with a numeric version.' }
foreach ($line in $toc) {
    if ($line -match '\.(lua|xml)$' -and $line -notin $expected) { throw "Unexpected TOC entry: $line" }
}
$dist = Join-Path $root 'dist'
$null = New-Item -ItemType Directory -Force -Path $dist
$zip = Join-Path $dist "NexusQuestTools-$version-forever.zip"
if (Test-Path -LiteralPath $zip) { throw 'Build destination already exists. Keep previous versioned archives intact.' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($addon,$zip,[IO.Compression.CompressionLevel]::Optimal,$true)
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    $paths = @($archive.Entries | Where-Object Name | ForEach-Object { $_.FullName.Replace('\','/') })
    if (Compare-Object ($paths | Sort-Object) ($expected | ForEach-Object { "NQT/$_" } | Sort-Object)) { throw 'Archive layout does not match the addon manifest.' }
} finally { $archive.Dispose() }
Get-FileHash -LiteralPath $zip -Algorithm SHA256
