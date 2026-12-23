$root = Join-Path $PSScriptRoot "..\assets"
$l = New-Object Net.HttpListener; $l.Prefixes.Add("http://localhost:8765/"); $l.Start()
while ($l.IsListening) {
  $c = $l.GetContext(); $n = [IO.Path]::GetFileName($c.Request.Url.LocalPath); if (-not $n) { $n = "index.html" }
  $f = Join-Path $root $n
  if (Test-Path $f -PathType Leaf) {
    $b = [IO.File]::ReadAllBytes($f); $c.Response.Headers.Add("Cache-Control","no-store")
    if ($n -like "*.js") { $c.Response.ContentType = "text/javascript; charset=utf-8" } else { $c.Response.ContentType = "text/html; charset=utf-8" }
    $c.Response.OutputStream.Write($b,0,$b.Length)
  } else { $c.Response.StatusCode = 404 }
  $c.Response.Close()
}