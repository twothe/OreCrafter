#requires -Version 7.0
# Package the working tree and exercise it using isolated Factorio freeplay saves.
param(
	[string]$FactorioPath = "$PSScriptRoot/../../../bin/x64/factorio.exe",
	[ValidateSet('base','space','options','base-options','no-aquilo')][string[]]$Cases = @('base','space','options','base-options')
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$exe = (Resolve-Path $FactorioPath).Path
$data = (Resolve-Path "$(Split-Path $exe)/../../data").Path
$version = (Get-Content "$data/base/info.json" -Raw | ConvertFrom-Json).version
$run = "$root/dist/tests/$([guid]::NewGuid().ToString('N'))"
$info = Get-Content "$root/info.json" -Raw | ConvertFrom-Json
$name = "orecrafter_$($info.version)"
$stage = "$run/package/$name"
New-Item -ItemType Directory $stage | Out-Null
foreach ($file in 'info.json','changelog.txt','thumbnail.png','control.lua','settings.lua','data.lua','data-final-fixes.lua','data','lib','graphics','locale') {
	Copy-Item -LiteralPath "$root/$file" -Destination $stage -Recurse
}
$zip = "$run/$name.zip"
[IO.Compression.ZipFile]::CreateFromDirectory("$run/package",$zip)
Write-Host "Factorio $version, $zip"

function Invoke-Engine([string]$Step, [string[]]$Parameters, [string]$Expected) {
	$arguments = @('--config', "$folder/config.ini", '--mod-directory', "$folder/mods", '--disable-audio') + $Parameters
	$log = "$folder/$Step.log"
	$process = Start-Process $exe -ArgumentList ($arguments | ForEach-Object { '"' + $_ + '"' }) -WindowStyle Hidden -Wait -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
	$output = Get-Content -LiteralPath $log -Raw
	if ($process.ExitCode -ne 0 -or $output -notmatch $Expected -or $output -match 'Warning |Error |was not used') {
		Get-Content $log -Tail 22 | Write-Host
		throw "$case $Step failed. See $log"
	}
	Select-String 'OC_TEST' $log | ForEach-Object { Write-Host $_.Line }
	Write-Host "PASS $case $Step"
}

foreach ($case in $Cases) {
	$folder = "$run/$case"
	$mods = "$folder/mods"
	New-Item -ItemType Directory $mods,"$folder/write" | Out-Null
	Copy-Item $zip $mods
	$space = $case -notlike 'base*'
	$enabled = @('base','orecrafter')
	if ($space) { $enabled += 'space-age','elevated-rails','recycler' }
	if ($case -in 'space','no-aquilo') { $enabled += 'quality' }
	if ($case -eq 'no-aquilo') {
		$enabled += 'no-aquilo'
		New-Item -ItemType Directory "$mods/no-aquilo" | Out-Null
		foreach ($file in 'info.json','data.lua','data-updates.lua','data-final-fixes.lua','prototypes','locale') {
			Copy-Item "$root/../no-aquilo/$file" "$mods/no-aquilo" -Recurse
		}
	}
	$list = foreach ($mod in 'base','orecrafter','space-age','elevated-rails','recycler','quality','no-aquilo') {
		@{name=$mod;enabled=$mod -in $enabled}
	}
	@{mods=$list} | ConvertTo-Json -Depth 4 | Set-Content "$mods/mod-list.json"
	@"
[path]
read-data=$($data.Replace('\','/'))
write-data=$($folder.Replace('\','/'))/write
[general]
check-updates=false
"@ | Set-Content "$folder/config.ini"
	$save = "$folder/freeplay.zip"
	Invoke-Engine create @('--create',$save,'--map-gen-seed','12345','--check-unused-prototype-data') 'Done\.'
	Invoke-Engine reload @('--benchmark',$save,'--benchmark-ticks','60') 'Performed 60 updates'
	Copy-Item "$PSScriptRoot/runtime" "$mods/orecrafter-tests" -Recurse
	if ($case -like '*options') {
		# Discard defaults cached by --create in this disposable profile.
		Remove-Item -LiteralPath "$mods/mod-settings.dat"
		Copy-Item "$PSScriptRoot/options.lua" "$mods/orecrafter-tests/settings-updates.lua"
	}
	$list += @{name='orecrafter-tests';enabled=$true}
	@{mods=$list} | ConvertTo-Json -Depth 4 | Set-Content "$mods/mod-list.json"
	$mode = if ($case -like '*options') { @('--test-scenario','base/freeplay') } else { @('--test-save',$save) }
	Invoke-Engine play ($mode + @('--test-arg',$case,'--test-ticks','120000','--check-unused-prototype-data')) 'OC_TEST complete'
	if ($case -in 'space','options') {
		$expectedScrap = if ($case -eq 'space') { 'scrap: totalEntityCount=0,' } else { 'scrap: totalEntityCount=[1-9]' }
		Invoke-Engine fulgora @('--generate-map-preview',"$folder/fulgora.png",'--map-preview-planet','fulgora',
			'--map-preview-size','1024','--map-gen-seed','12345','--report-quantities','scrap') $expectedScrap
	}
	if ($case -eq 'space') {
		$legacy = "$folder/legacy.zip"
		Invoke-Engine seed @('--create',$legacy,'--map-gen-seed','12345') 'OC_TEST seeded unlock'
		# A test-mod version change triggers the normal configuration migration.
		$manifest = "$mods/orecrafter-tests/info.json"
		$fixture = Get-Content $manifest -Raw | ConvertFrom-Json
		$fixture.version = '1.0.1'
		$fixture | ConvertTo-Json | Set-Content $manifest
		Invoke-Engine migrate @('--test-save',$legacy,'--test-arg','migration','--test-ticks','60') 'OC_TEST restored unlock'
	}
}
Write-Host "Tested archive $zip"
