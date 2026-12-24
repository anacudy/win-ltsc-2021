#Requires -Version 7.6

$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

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
  out=update\$out
  checksum=sha-1=$sha1
"@ > "aria2\dotnet.txt"

aria2c --input-file="aria2\dotnet.txt" --conf-path="aria2\aria2.conf"
