# Servidor local simples para jogar a versão web (pasta web/) no navegador.
# Uso: powershell -ExecutionPolicy Bypass -File servidor_web.ps1   (depois abra http://localhost:8060)
param([int]$Port = 8060)
$root = Join-Path $PSScriptRoot "web"
$types = @{ ".html" = "text/html"; ".js" = "application/javascript"; ".wasm" = "application/wasm";
	".pck" = "application/octet-stream"; ".png" = "image/png"; ".ico" = "image/x-icon"; ".json" = "application/json" }
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://localhost:$Port/")
$l.Start()
Write-Host "Servindo $root em http://localhost:$Port"
while ($l.IsListening) {
	$ctx = $l.GetContext()
	$rel = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart("/"))
	if ($rel -eq "") { $rel = "index.html" }
	$file = [IO.Path]::GetFullPath((Join-Path $root $rel))
	$res = $ctx.Response
	if ($file.StartsWith($root) -and (Test-Path $file -PathType Leaf)) {
		$ext = [IO.Path]::GetExtension($file).ToLower()
		$res.ContentType = if ($types.ContainsKey($ext)) { $types[$ext] } else { "application/octet-stream" }
		$res.Headers.Add("Cross-Origin-Opener-Policy", "same-origin")
		$res.Headers.Add("Cross-Origin-Embedder-Policy", "require-corp")
		$res.Headers.Add("Cache-Control", "no-cache")
		$bytes = [IO.File]::ReadAllBytes($file)
		$res.ContentLength64 = $bytes.Length
		try { $res.OutputStream.Write($bytes, 0, $bytes.Length) } catch {}
	} else {
		$res.StatusCode = 404
	}
	try { $res.Close() } catch {}
}
