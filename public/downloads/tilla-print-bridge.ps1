# Tilla print bridge for Windows tills.
# Receives raw ESC/POS receipt bytes from Tilla in Chrome/Edge and sends them straight
# to a Windows receipt printer (no print dialog). Listens only on this PC (localhost).
#
# Run:   powershell -ExecutionPolicy Bypass -File tilla-print-bridge.ps1
# Pick a printer:   ... -File tilla-print-bridge.ps1 -Printer "EPSON TM-T20III"
# Start with Windows: put a shortcut to the command above in shell:startup
param([string]$Printer = "", [int]$Port = 9123)

Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class TillaRaw {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  public class DOCINFO { public string pDocName; public string pOutputFile; public string pDataType; }
  [DllImport("winspool.drv", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool OpenPrinter(string n, out IntPtr h, IntPtr d);
  [DllImport("winspool.drv", SetLastError = true)] static extern bool ClosePrinter(IntPtr h);
  [DllImport("winspool.drv", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool StartDocPrinter(IntPtr h, int l, DOCINFO d);
  [DllImport("winspool.drv", SetLastError = true)] static extern bool EndDocPrinter(IntPtr h);
  [DllImport("winspool.drv", SetLastError = true)] static extern bool StartPagePrinter(IntPtr h);
  [DllImport("winspool.drv", SetLastError = true)] static extern bool EndPagePrinter(IntPtr h);
  [DllImport("winspool.drv", SetLastError = true)] static extern bool WritePrinter(IntPtr h, byte[] b, int c, out int w);
  public static void Send(string printer, byte[] data) {
    IntPtr h; if (!OpenPrinter(printer, out h, IntPtr.Zero)) throw new Exception("Printer not found: " + printer);
    try {
      if (!StartDocPrinter(h, 1, new DOCINFO { pDocName = "Tilla receipt", pDataType = "RAW" })) throw new Exception("Printer would not start");
      StartPagePrinter(h); int w; WritePrinter(h, data, data.Length, out w); EndPagePrinter(h); EndDocPrinter(h);
      if (w != data.Length) throw new Exception("Printer took only part of the receipt");
    } finally { ClosePrinter(h); }
  }
}
"@

if (-not $Printer) { $Printer = (Get-CimInstance Win32_Printer | Where-Object Default).Name }
if (-not $Printer) { Write-Host "No default printer. Run again with -Printer `"<name>`"."; exit 1 }

$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://localhost:$Port/")
$l.Start()
Write-Host "Tilla print bridge ready on http://localhost:$Port/print -> $Printer (close this window to stop)"

while ($l.IsListening) {
  $ctx = $l.GetContext(); $req = $ctx.Request; $res = $ctx.Response
  $origin = $req.Headers["Origin"]; if (-not $origin) { $origin = "*" }
  $res.Headers["Access-Control-Allow-Origin"] = $origin
  $res.Headers["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
  $res.Headers["Access-Control-Allow-Headers"] = "Content-Type"
  $res.Headers["Access-Control-Allow-Private-Network"] = "true"
  $msg = ""
  try {
    if ($req.HttpMethod -eq "OPTIONS") { $res.StatusCode = 204 }
    elseif ($req.HttpMethod -eq "GET") { $msg = "{`"ok`":true,`"printer`":`"$Printer`"}"; $res.ContentType = "application/json" }
    elseif ($req.HttpMethod -eq "POST" -and $req.Url.AbsolutePath -eq "/print") {
      $ms = New-Object System.IO.MemoryStream; $req.InputStream.CopyTo($ms)
      [TillaRaw]::Send($Printer, $ms.ToArray()); $msg = "printed"
    } else { $res.StatusCode = 404 }
  } catch { $res.StatusCode = 500; $msg = $_.Exception.Message }
  $b = [Text.Encoding]::UTF8.GetBytes($msg); $res.OutputStream.Write($b, 0, $b.Length); $res.Close()
}
