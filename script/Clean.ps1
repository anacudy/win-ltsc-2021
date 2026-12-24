#Requires -Version 7.6

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

gh release list --json "tagName,isDraft" |
ConvertFrom-Json | ForEach-Object {
    if ($_.isDraft -or [version]$_.tagName -lt [version]$env:BUILD) {
        gh release delete $_.tagName --yes --cleanup-tag
    }
}
