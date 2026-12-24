#Requires -Version 7.6

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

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
aria2c $uri --dir="aria2" --out="update.txt" --conf-path="aria2\aria2.conf"

$keyword = "3.5+-4.8.1+22H2+1903+Updates+x64"
$uri = "https://www.catalog.update.microsoft.com/Search.aspx?q=$keyword"
$search = (Invoke-WebRequest -Uri $uri).Content
$guid = [regex]::Match($search, "[0-9a-fA-F-]{36}(?=_R\d+)").Value

$uri = "https://www.catalog.update.microsoft.com/DownloadDialog.aspx"
$body = @{ UpdateIDs = "[{`"UpdateID`":`"$guid`"}]" }
$dialog = (Invoke-WebRequest -Uri $uri -Method Post -Body $body).Content

$url = [regex]::Match($dialog, "url = '([^']+\.msu)'").Groups[1].Value
$digest = [regex]::Match($dialog, "digest\s*=\s*'([^']+)'").Groups[1].Value
$out = [IO.Path]::GetFileName($url).Split('_')[0] + ".msu"
$sha1 = [Convert]::ToHexString([Convert]::FromBase64String($digest)).ToLower()

@"
$url
  out=$out
  checksum=sha-1=$sha1
"@ >> "aria2\update.txt"

aria2c --input-file="aria2\update.txt" --dir="update" --conf-path="aria2\aria2.conf"
aria2c --input-file="aria2\download.txt" --conf-path="aria2\aria2.conf"

$date = [DateTimeOffset]::FromUnixTimeSeconds($latest.created).ToString('yyyy-MM-dd HH:mm:ss')
@"
Title: $($latest.title)
Build: $($latest.build)
Arch: $($latest.arch)
Date: $date UTC
UUID: $($latest.uuid)
"@ > release.txt

@"
title=$($latest.title)
build=$($latest.build)
"@ >> $env:GITHUB_OUTPUT
