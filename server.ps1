$ErrorActionPreference = 'Stop'
$port = 8080
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$indexPath = Join-Path $root 'index.html'

$listener = [System.Net.Sockets.TcpListener]::Create($port)
$listener.Start()
Write-Host "Serving OBE Assessment Blueprint at http://localhost:$port/"
[Console]::Out.Flush()

try {
    while ($true) {
        $client = $listener.AcceptTcpClient()
        try {
            $stream = $client.GetStream()
            $stream.ReadTimeout = 3000
            $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
            $requestLine = $reader.ReadLine()
            if ([string]::IsNullOrEmpty($requestLine)) {
                $client.Close()
                continue
            }
            while ($true) {
                $line = $reader.ReadLine()
                if ([string]::IsNullOrEmpty($line)) { break }
            }

            $parts = $requestLine.Split(' ')
            $path = if ($parts.Length -ge 2) { $parts[1].Split('?')[0] } else { '/' }

            if ($path -eq '/' -or $path -eq '/index.html') {
                $body = [System.IO.File]::ReadAllBytes($indexPath)
                $header = "HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
            } elseif ($path -eq '/health') {
                $body = [System.Text.Encoding]::UTF8.GetBytes('{"status":"ok","port":8080}')
                $header = "HTTP/1.1 200 OK`r`nContent-Type: application/json; charset=utf-8`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
            } else {
                $body = [System.Text.Encoding]::UTF8.GetBytes('404 Not Found')
                $header = "HTTP/1.1 404 Not Found`r`nContent-Type: text/plain; charset=utf-8`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
            }

            $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
            $stream.Write($headerBytes, 0, $headerBytes.Length)
            $stream.Write($body, 0, $body.Length)
            $stream.Flush()
        } catch {
            # Ignore per-request socket disconnects
        } finally {
            $client.Close()
        }
    }
} finally {
    $listener.Stop()
}
