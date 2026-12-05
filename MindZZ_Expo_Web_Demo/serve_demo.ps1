# MindZZ экспо үзүүлэн — энэ компьютер дээр л ажиллах жижиг локал вэб сервер (Windows PowerShell 5.1 / PowerShell 7).
# Зөвхөн энэ компьютерээс (localhost) нээгдэнэ. Интернэт, админ эрх, суулгалт шаардахгүй. Файл бичихгүй, өөрчлөхгүй.
# Зогсоох: энэ цонхыг хаах эсвэл Ctrl+C.
$ErrorActionPreference = "Stop"
$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "app"))
if (-not (Test-Path (Join-Path $root "index.html"))) { Write-Host "app\index.html олдсонгүй. ZIP-ийг бүтнээр нь задалсан эсэхээ шалгана уу."; Read-Host "Enter дарж хаана"; exit 1 }
$mime = @{ ".html"="text/html; charset=utf-8"; ".js"="text/javascript; charset=utf-8"; ".json"="application/json; charset=utf-8";
  ".webmanifest"="application/manifest+json"; ".css"="text/css; charset=utf-8"; ".png"="image/png"; ".svg"="image/svg+xml";
  ".woff2"="font/woff2"; ".m4a"="audio/mp4"; ".mp3"="audio/mpeg"; ".txt"="text/plain; charset=utf-8"; ".pdf"="application/pdf" }
$listener = $null; $port = 0
foreach ($p in 8080..8095) {
  $l = New-Object System.Net.HttpListener
  $l.Prefixes.Add("http://localhost:$p/")
  try { $l.Start(); $listener = $l; $port = $p; break } catch { try { $l.Close() } catch {} }
}
if (-not $listener) { Write-Host "8080-8095 портуудыг нээж чадсангүй. app\index.html-ийг шууд нээнэ үү (тайвшруулах дуунаас бусад нь ажиллана)."; Read-Host "Enter дарж хаана"; exit 1 }
$url = "http://localhost:$port/"
Write-Host ""
Write-Host "MindZZ экспо үзүүлэн ажиллаж байна:  $url"
Write-Host "Энэ цонхыг үзүүлэн дуустал ХААХГҮЙ. Хаавал үзүүлэн зогсоно."
Write-Host ""
try { Start-Process $url } catch { Write-Host "Хөтчөө нээгээд дээрх хаягийг бичнэ үү." }
try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext(); $req = $ctx.Request; $res = $ctx.Response
    try {
      $rel = [System.Uri]::UnescapeDataString($req.Url.AbsolutePath).TrimStart("/")
      if ($rel -eq "") { $rel = "index.html" }
      $full = [System.IO.Path]::GetFullPath((Join-Path $root $rel))
      if ($req.HttpMethod -ne "GET" -and $req.HttpMethod -ne "HEAD") { $res.StatusCode = 405 }
      elseif (-not $full.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $full -PathType Leaf)) { $res.StatusCode = 404 }
      else {
        $ext = [System.IO.Path]::GetExtension($full).ToLower()
        $res.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { "application/octet-stream" }
        $res.Headers.Add("Cache-Control", "no-cache")
        $bytes = [System.IO.File]::ReadAllBytes($full)
        $res.ContentLength64 = $bytes.Length
        if ($req.HttpMethod -eq "GET") { $res.OutputStream.Write($bytes, 0, $bytes.Length) }
      }
    } catch { try { $res.StatusCode = 500 } catch {} }
    finally { try { $res.OutputStream.Close() } catch {} }
  }
} finally { $listener.Stop(); $listener.Close() }
