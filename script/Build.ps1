#Requires -Version 7.6

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

$feature = "/quiet /features OptionId.DeploymentTools"
Start-Process -FilePath "adksetup.exe" -ArgumentList $feature -Wait

Remove-Item -Path "$env:WINDIR\Logs\DISM" -Recurse -Force
New-Item -Path "$env:WINDIR\Logs\DISM" -ItemType "Directory" -Force | Out-Null
New-Item -Path "DISM_Logs" -ItemType "Junction" -Value "$env:WINDIR\Logs\DISM" -Force | Out-Null

7z e -y -bso0 -bsp0 "wimlib.zip" -obin *.exe *.dll
Remove-Item -Path "wimlib.zip" -Force

7z x -y -bso0 -bsp0 "ltsc.iso" -oltsc
Remove-Item -Path "ltsc.iso" -Force

Copy-Item -Path "BatUtil\W10UI\W10UI.cmd"
$lines = Get-Content -Path "W10UI.cmd"
$lines[4] = "set _Debug=1"
$lines > "W10UI.cmd"
.\W10UI.cmd

$file = (Get-ChildItem -Filter "$env:BUILD.*.iso" -File).Name
7z a -y -bso0 -bsp0 -mx=0 -v2000m "$file.7z" "$file"

"file=$file" >> $env:GITHUB_OUTPUT

$sha1 = (Get-FileHash -Path "$file" -Algorithm SHA1).Hash
"SHA1: $sha1" >> "release.txt"
