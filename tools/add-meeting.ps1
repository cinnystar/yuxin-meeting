# 新增一筆會議到 app\data\meetings.js（不動既有內容），全部依日期、編號排序：較早的日期會插到前面
#   powershell -ExecutionPolicy Bypass -File tools\add-meeting.ps1 -Id M20261210-01 -Type 廠長會議 -Date 2026-12-10 -Title "…" -Src "https://…" -Md 內容.md
#   內容.md 用 # 階段、## 標題、### 小標、- 項目 的格式；出席者留空。
param([Parameter(Mandatory)]$Id, [Parameter(Mandatory)]$Type, [Parameter(Mandatory)]$Date,
      [Parameter(Mandatory)]$Title, $Src = '', [Parameter(Mandatory)]$Md)
$out = Join-Path $PSScriptRoot '..\app\data\meetings.js'
$c = [IO.File]::ReadAllText((Resolve-Path $Md).Path, [Text.Encoding]::UTF8).TrimEnd()
$o = [ordered]@{id=$Id;type=$Type;date=$Date;time='';end='';title=$Title;who='';att=$false;files=@();src=$Src;content=$c}
$j = $o | ConvertTo-Json -Compress -Depth 5
$j = [regex]::Replace($j, '\\u([0-9a-fA-F]{4})', { param($m) $n = [Convert]::ToInt32($m.Groups[1].Value, 16); if ($n -eq 34 -or $n -eq 92) { $m.Value } else { [string][char]$n } })
$lines = [IO.File]::ReadAllText($out, [Text.Encoding]::UTF8) -split "`n"
$rows = @($lines | Where-Object { $_ -match '^\{"id":"' } | ForEach-Object { $_.TrimEnd(',', "`r") })
if ($rows | Where-Object { $_.StartsWith('{"id":"' + $Id + '"') }) { throw "已存在 $Id" }
$rows += $j
$key = { if ($_ -match '"date":"([^"]*)"') { $d = $Matches[1] } else { $d = '' }; if ($_ -match '^\{"id":"([^"]*)"') { $d + ' ' + $Matches[1] } else { $d } }
$rows = $rows | Sort-Object $key
$hdr = @($lines[0], $lines[1], ('// 最後更新：' + (Get-Date -Format 'yyyy/MM/dd HH:mm:ss')), 'window.MEETING_DATA=[')
$txt = ($hdr -join "`n") + "`n" + ($rows -join ",`n") + "`n];`n"
[IO.File]::WriteAllText($out, $txt, (New-Object Text.UTF8Encoding $false))
# 更新 ?v= 版本號，讓瀏覽器重新抓資料，不沿用舊快取
$v = Get-Date -Format 'yyyyMMddHHmmss'
foreach ($h in @((Join-Path $PSScriptRoot '..\index.html'), (Join-Path $PSScriptRoot '..\app\index.html'))) {
  $t = [IO.File]::ReadAllText($h, [Text.Encoding]::UTF8)
  [IO.File]::WriteAllText($h, ($t -replace '\?v=\d+', "?v=$v"), (New-Object Text.UTF8Encoding $false))
}
"已新增 $Id（共 $($rows.Count) 筆，依日期排序；版本號 $v）"
