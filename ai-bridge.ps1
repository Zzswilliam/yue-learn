# AI Bridge: local CORS proxy for Zhipu free GLM models
# Listens on http://localhost:8743 and forwards /chat/completions
# to https://open.bigmodel.cn/api/paas/v4/chat/completions
# Your API Key stays in the web page (passed through as-is).
# Usage: double-click ai-bridge.bat (or run this script in PowerShell)

$port = 8743
$upstream = "https://open.bigmodel.cn/api/paas/v4/chat/completions"

Add-Type -AssemblyName System.Net.Http
$client = New-Object System.Net.Http.HttpClient
$client.Timeout = [TimeSpan]::FromSeconds(120)

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Start()
Write-Output ""
Write-Output "  AI bridge running:  http://localhost:$port"
Write-Output "  Forwarding to:      $upstream"
Write-Output "  Free model:         glm-4-flash"
Write-Output ""
Write-Output "  In the web page (AI tab), set:"
Write-Output "    API URL   = http://localhost:$port"
Write-Output "    Model     = glm-4-flash"
Write-Output "    API Key   = your Zhipu key (sk-...)"
Write-Output ""
Write-Output "  Keep this window open while using AI features."
Write-Output "  Press Ctrl+C to stop."
Write-Output ""

while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  try {
    $req = $ctx.Request
    $resp = $ctx.Response
    $resp.Headers.Add("Access-Control-Allow-Origin", "*")
    $resp.Headers.Add("Access-Control-Allow-Methods", "POST, OPTIONS")
    $resp.Headers.Add("Access-Control-Allow-Headers", "Content-Type, Authorization")

    if ($req.HttpMethod -eq "OPTIONS") {
      $resp.StatusCode = 204
      $resp.Close()
      continue
    }
    if ($req.HttpMethod -ne "POST") {
      $resp.StatusCode = 405
      $bytes = [Text.Encoding]::UTF8.GetBytes("405 method not allowed")
      $resp.OutputStream.Write($bytes, 0, $bytes.Length)
      $resp.Close()
      continue
    }

    $body = (New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)).ReadToEnd()
    $hm = New-Object System.Net.Http.HttpRequestMessage([System.Net.Http.HttpMethod]::Post, $upstream)
    $hm.Content = New-Object System.Net.Http.StringContent($body, [Text.Encoding]::UTF8, "application/json")
    $auth = $req.Headers["Authorization"]
    if ($auth) { $hm.Headers.TryAddWithoutValidation("Authorization", $auth) | Out-Null }

    $up = $client.SendAsync($hm).GetAwaiter().GetResult()
    $upBody = $up.Content.ReadAsStringAsync().Result
    $resp.StatusCode = [int]$up.StatusCode
    $resp.ContentType = "application/json; charset=utf-8"
    $bytes = [Text.Encoding]::UTF8.GetBytes($upBody)
    $resp.OutputStream.Write($bytes, 0, $bytes.Length)
  } catch {
    try { $ctx.Response.StatusCode = 502 } catch {}
  } finally {
    try { $ctx.Response.Close() } catch {}
  }
}
