#Requires -Version 7.6

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

Get-Volume

$uri = "https://api.uupdump.net/listid.php"
$body = @{
    search     = "Feature update to Windows 10, version 21H2 19044 amd64"
    sortByDate = 1
}
$result = Invoke-RestMethod -Uri $uri -Method "GET" -Body $body
$latest = $result.response.builds.PSObject.Properties.Value[0]

gh release list --exclude-drafts --json "tagName" |
ConvertFrom-Json | ForEach-Object {
    if ([version]$_.tagName -ge [version]$latest.build) {
        exit 0
    }
}

$uri = "https://uupdump.net/get.php?id=$($latest.uuid)&pack=0&edition=updateOnly&aria2=2"
$conf = "--conf-path=aria2\aria2.conf"
$out = "--out=aria2\update.txt"
aria2c $uri $conf $out

$uri = "--input-file=aria2\update.txt"
$dir = "--dir=update"
aria2c $uri $conf $dir

$uri = "--input-file=aria2\download.txt"
aria2c $uri $conf

@"
title=$($latest.title)
build=$($latest.build)
"@ >> $env:GITHUB_OUTPUT

@"
ARCH: $($latest.arch)
TIME: $(Get-Date -UnixTimeSeconds $latest.created)
UUID: $($latest.uuid)
"@ > release.txt
