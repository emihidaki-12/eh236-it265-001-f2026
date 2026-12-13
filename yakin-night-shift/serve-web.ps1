# Loopback-only static server for the flat Godot Web export.
param([string]$Directory = "build/web", [int]$Port = 8080)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path $Directory).Path
$types = @{'.html'='text/html'; '.js'='text/javascript'; '.wasm'='application/wasm'; '.png'='image/png'; '.pck'='application/octet-stream'}
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, $Port)
$listener.Start()
Write-Host "Serving http://127.0.0.1:$Port/ (Ctrl+C to stop)"
try {
    while ($true) {
        if (!$listener.Pending()) { Start-Sleep -Milliseconds 15; continue }
        $client = $listener.AcceptTcpClient()
        try {
            $client.ReceiveTimeout = 2000
            $stream = $client.GetStream()
            $reader = [IO.StreamReader]::new($stream)
            $line = $reader.ReadLine()
            if (!$line) { continue }
            while ($reader.ReadLine()) {}
            $url = $line.Split(' ')[1]
            $name = $url.Split('?')[0].TrimStart('/')
            if (!$name) { $name = 'index.html' }
            $status = '404 Not Found'
            $mime = 'text/plain'
            $bytes = [byte[]]@()
            if ($name -match '^[a-zA-Z0-9_-]+[.a-zA-Z0-9_-]*$') {
                $file = Join-Path $root $name
                $ext = [IO.Path]::GetExtension($file)
                if ($types.ContainsKey($ext) -and [IO.File]::Exists($file)) {
                    $bytes = [IO.File]::ReadAllBytes($file)
                    $status = '200 OK'
                    $mime = $types[$ext]
                }
            }
            $headers = "HTTP/1.1 $status`r`nContent-Type: $mime`r`nContent-Length: $($bytes.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
            $raw = [Text.Encoding]::ASCII.GetBytes($headers)
            $stream.Write($raw,0,$raw.Length)
            $stream.Write($bytes,0,$bytes.Length)
        } catch [IO.IOException] {
            # A browser can cancel a pending request on refresh.
        } finally { $client.Dispose() }
    }
} finally { $listener.Stop() }
