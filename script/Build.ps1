#Requires -Version 7.6

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

$feature = "/quiet /features OptionId.DeploymentTools"
Start-Process -FilePath "tool\adksetup.exe" -ArgumentList $feature -Wait

Remove-Item -Path "$env:WINDIR\Logs\DISM" -Recurse -Force
New-Item -Path "$env:WINDIR\Logs\DISM" -ItemType "Directory" -Force | Out-Null
New-Item -Path "DISM_LOG" -ItemType "Junction" -Value "$env:WINDIR\Logs\DISM" -Force | Out-Null

7z e -y -bso0 -bsp0 "tool\wimlib.zip" -obin *.exe *.dll
7z x -y -bso0 -bsp0 "ltsc.iso" -obase
Remove-Item -Path "ltsc.iso" -Force

Get-Volume

New-Item -Path "dist" -ItemType "Directory" -Force | Out-Null

Copy-Item -Path "BatUtil\W10UI\W10UI.cmd" -Force
$lines = Get-Content -Path "W10UI.cmd"
$lines[4] = "set _Debug=1"
$lines > "W10UI.cmd"
.\W10UI.cmd

$iso = Get-ChildItem -Path "dist" -Filter "$env:BUILD.*.iso" -File
$fullName = $iso.FullName
7z a -y -bso0 -bsp0 -mx=0 -v2000m "$fullName.7z" "$fullName"

Get-Volume

$img = Mount-DiskImage -ImagePath "$fullName" -StorageType "ISO" -Access "ReadOnly" -PassThru
$md5 = (Get-FileHash -Path "$fullName" -Algorithm MD5).Hash
$sha1 = (Get-FileHash -Path "$fullName" -Algorithm SHA1).Hash
$sha256 = (Get-FileHash -Path "$fullName" -Algorithm SHA256).Hash

@"

File: $($iso.Name)
MD5: $md5
SHA1: $sha1
SHA256: $sha256
"@ >> release.txt

$letter = ($img | Get-Volume).DriveLetter
Get-WindowsImage -ImagePath "${letter}:\sources\install.esd" -Index 1 >> release.txt
