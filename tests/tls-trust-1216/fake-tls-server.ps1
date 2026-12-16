# 시험용 가짜 TLS 서버(127.0.0.1:443) — 인증서 지문을 받아 연결마다 그 인증서로 TLS 를 맺고 닫는다. 부르는 쪽이 프로세스 번호로 끈다.
param([string]$Thumb)
$cert = Get-Item ('Cert:\LocalMachine\My\' + $Thumb)
$l = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 443)
$l.Start()
while ($true) {
    $c = $l.AcceptTcpClient()
    try { $s = New-Object Net.Security.SslStream($c.GetStream(), $false); $s.AuthenticateAsServer($cert, $false, [Security.Authentication.SslProtocols]::Tls12, $false); Start-Sleep -Milliseconds 300 } catch { } finally { $c.Close() }
}
