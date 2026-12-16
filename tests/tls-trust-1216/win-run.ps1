# 0.3.53 TLS 신뢰 시험 — 러너 쪽 차례(워크플로가 이 파일을 Windows PowerShell 5.1 로 부른다 · UTF-8 BOM 필수: 5.1 은 BOM 없는 파일을 ANSI 로 읽는다)
$ErrorActionPreference = 'Continue'
$Root = $env:GITHUB_WORKSPACE
$T = Join-Path $Root 'tests\tls-trust-1216'
$Out = Join-Path $env:RUNNER_TEMP 'tls-out'; New-Item -ItemType Directory -Force -Path $Out | Out-Null
$env:DIAG_LINE = Join-Path $T 'diag-line.ps1'
$env:TOMORROW_LINE = Join-Path $T 'tomorrow-line.ps1'
$hosts = "$env:WINDIR\System32\drivers\etc\hosts"
$hostsOrig = Get-Content -Raw $hosts
function Run($c) { Write-Host "=== $c ==="; $p = Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $T 'win-case.ps1'),'-Root',$Root,'-Case',$c,'-Out',$Out) -PassThru -NoNewWindow; if (-not $p.WaitForExit(300000)) { Write-Host "TIMEOUT $c (5분) — 멈춤"; try { Stop-Process -Id $p.Id -Force } catch { }; (@{ case = $c; pass = $false; result = 'timeout-5m'; notes = @(Get-Content -Encoding UTF8 -LiteralPath (Join-Path $Out ($c + '.log')) -ErrorAction SilentlyContinue) } | ConvertTo-Json) | Set-Content (Join-Path $Out ($c + '.json')) } }
function SetHosts($lines) { Set-Content -Encoding ASCII $hosts ($hostsOrig + "`r`n" + ($lines -join "`r`n") + "`r`n"); ipconfig /flushdns | Out-Null }
function Isrg { @('LocalMachine\Root','LocalMachine\AuthRoot','LocalMachine\CA','CurrentUser\Root','CurrentUser\AuthRoot','CurrentUser\CA','LocalMachine\Disallowed') | ForEach-Object { $s = $_; Get-ChildItem "Cert:\$s" | Where-Object { $_.Subject -match 'ISRG|Let''s Encrypt' -or $_.Issuer -match 'ISRG' } | ForEach-Object { "$s :: $($_.Thumbprint) :: $($_.Subject)" } } }
function Break-Roots {
  # ⚠CurrentUser\Root 에서 지우면 윈도우가 삭제 확인 창을 띄워 사람 없는 러너가 멈춘다(1·2차 런 40분 멈춤의 원인으로 봄) — 기계 저장소만 지운다
  #   (CurrentUser\Root 논리 저장소는 기계 저장소를 함께 보여 주므로 기계 쪽을 지우면 거기서도 사라진다)
  foreach ($s in 'LocalMachine\Root','LocalMachine\AuthRoot','LocalMachine\CA','CurrentUser\CA') {
    $st = New-Object System.Security.Cryptography.X509Certificates.X509Store(($s -split '\\')[1], ($s -split '\\')[0]); $st.Open('ReadWrite')
    foreach ($c in @($st.Certificates)) { if ($c.Subject -match 'ISRG|Let''s Encrypt' -or $c.Issuer -match 'ISRG') { Write-Host "remove $s $($c.Thumbprint) $($c.Subject)"; try { $st.Remove($c) } catch { Write-Host "  remove failed: $($_.Exception.Message)" } } }
    $st.Close()
  }
  certutil -urlcache * delete | Out-Null
  Remove-Item -Recurse -Force "$env:USERPROFILE\AppData\LocalLow\Microsoft\CryptnetUrlCache\*" -ErrorAction SilentlyContinue
}
Write-Host "--- OS: $((Get-CimInstance Win32_OperatingSystem).Caption) $([Environment]::OSVersion.Version) · PS $($PSVersionTable.PSVersion)"
Write-Host '--- ISRG before:'; Isrg
Run 'control-ok'
Run 'normal-path'
Run 'normal-line'
# 현장 모양 만들기: 루트 자동 갱신 끔(정책) + ctldl 막기(hosts) + ISRG 사슬 인증서 지우기
New-Item -Force 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\AuthRoot' | Out-Null
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\AuthRoot' -Name DisableRootAutoUpdate -Value 1 -Type DWord
SetHosts @('127.0.0.1 ctldl.windowsupdate.com', '127.0.0.1 crl.microsoft.com')
Break-Roots
Write-Host '--- ISRG after break:'; Isrg
Run 'broken-symptom'
Run 'wait-trust-stops'
Run 'diag-line'
Run 'claude-direct'
# 바꿔치기 흉내: 회사 프록시처럼 자기 CA(이름은 맞음 · 발급자 = Corp Proxy CA)로 release-assets 인증서를 내는 로컬 서버
#   (앞 판은 github.com 주소로 돌렸다가 응답 없이 매달려 5분 상한에 걸렸다)
$proxCa = New-SelfSignedCertificate -Subject 'CN=Corp Proxy CA, O=Example Corp' -KeyUsage CertSign, CRLSign, DigitalSignature -TextExtension @('2.5.29.19={critical}{text}ca=1&pathlength=1') -CertStoreLocation Cert:\LocalMachine\My -NotAfter (Get-Date).AddDays(2)
$proxLeaf = New-SelfSignedCertificate -DnsName 'release-assets.githubusercontent.com' -Signer $proxCa -CertStoreLocation Cert:\LocalMachine\My -NotAfter (Get-Date).AddDays(1)
$prox = Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $T 'fake-tls-server.ps1'),'-Thumb',$proxLeaf.Thumbprint) -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 3
SetHosts @('127.0.0.1 ctldl.windowsupdate.com', '127.0.0.1 crl.microsoft.com', '127.0.0.1 release-assets.githubusercontent.com')
Run 'intercept-no-add'
Run 'tomorrow-line-intercept'
try { Stop-Process -Id $prox.Id -Force } catch { }
# 가짜 「O=Let's Encrypt」 CA 로 이름이 맞는 인증서를 내는 로컬 TLS 서버(codex 1R BLOCK 1 — 발급자 글자만 보면 넣기로 속는 자리)
$fakeCa = New-SelfSignedCertificate -Subject "CN=Fake YR2, O=Let's Encrypt, C=US" -KeyUsage CertSign, CRLSign, DigitalSignature -TextExtension @('2.5.29.19={critical}{text}ca=1&pathlength=1') -CertStoreLocation Cert:\LocalMachine\My -NotAfter (Get-Date).AddDays(2)
$fakeLeaf = New-SelfSignedCertificate -DnsName 'release-assets.githubusercontent.com' -Signer $fakeCa -CertStoreLocation Cert:\LocalMachine\My -NotAfter (Get-Date).AddDays(1)
$srv = Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $T 'fake-tls-server.ps1'),'-Thumb',$fakeLeaf.Thumbprint) -PassThru -WindowStyle Hidden   # ⚠Start-Job 으로 띄우면 AcceptTcpClient 에 막혀 Stop-Job 이 끝나지 않는다 — 번호로 끈다
Start-Sleep -Seconds 3
SetHosts @('127.0.0.1 ctldl.windowsupdate.com', '127.0.0.1 crl.microsoft.com', '127.0.0.1 release-assets.githubusercontent.com')
Run 'fake-le-intercept'
try { Stop-Process -Id $srv.Id -Force } catch { }
SetHosts @('127.0.0.1 ctldl.windowsupdate.com', '127.0.0.1 crl.microsoft.com')
# 정책이 사용자 루트를 막음
New-Item -Force 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\ProtectedRoots' | Out-Null
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\ProtectedRoots' -Name Flags -Value 1 -Type DWord
Run 'policy-no-add'
Remove-Item -Recurse -Force 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\ProtectedRoots'
# 정책 값을 못 읽음 — Flags 를 숫자가 아닌 글로(앞 판의 읽기 거부 ACL 흉내는 러너 관리자 계정에서 그대로 읽혀 실패) → 모름 = 막힘
New-Item -Force 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\ProtectedRoots' | Out-Null
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\ProtectedRoots' -Name Flags -Value 'not-a-number' -Type String
Run 'policy-unreadable-no-add'
# (값 흉내는 아래 줄이 키째 지운다)
Remove-Item -Recurse -Force 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\ProtectedRoots' -ErrorAction SilentlyContinue
# X1 이 기계 CA 저장소에 있음 — 「이미 있음」으로 넣지 않는다
$x1c = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2(, [Convert]::FromBase64String((Get-Content -Raw (Join-Path $T 'x1.b64')).Trim()))
$cs = New-Object System.Security.Cryptography.X509Certificates.X509Store('CA', 'LocalMachine'); $cs.Open('ReadWrite'); $cs.Add($x1c); $cs.Close()
Run 'x1-in-ca-no-add'
$cs = New-Object System.Security.Cryptography.X509Certificates.X509Store('CA', 'LocalMachine'); $cs.Open('ReadWrite'); foreach ($c in @($cs.Certificates | Where-Object { $_.Thumbprint -eq 'CABD2A79A1076A31F21D253635CB039D4329A5E8' })) { $cs.Remove($c) }; $cs.Close()
# X1 이 다른 저장소에 있을 때도 「이미 있음」(교차 검토 5차) — 사용자 저장소 쓰기는 창에 걸릴 수 있어 60초 상한 자식으로
function StoreOp($store, $loc, $op) {
  $cmd = "`$b = [Convert]::FromBase64String((Get-Content -Raw '" + (Join-Path $T 'x1.b64') + "').Trim()); `$c = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2(,`$b); `$s = New-Object System.Security.Cryptography.X509Certificates.X509Store('" + $store + "','" + $loc + "'); `$s.Open('ReadWrite'); if ('" + $op + "' -eq 'add') { `$s.Add(`$c) } else { foreach (`$k in @(`$s.Certificates | Where-Object { `$_.Thumbprint -eq 'CABD2A79A1076A31F21D253635CB039D4329A5E8' })) { `$s.Remove(`$k) } }; `$s.Close()"
  $p = Start-Process powershell -ArgumentList @('-NoProfile','-Command',$cmd) -PassThru -NoNewWindow
  if (-not $p.WaitForExit(60000)) { try { Stop-Process -Id $p.Id -Force } catch { }; Write-Host "StoreOp $op $loc\$store : 60초 초과" }
}
foreach ($pair in @(@('AuthRoot','LocalMachine','x1-in-lm-authroot-no-add'), @('CA','CurrentUser','x1-in-cu-ca-no-add'), @('AuthRoot','CurrentUser','x1-in-cu-authroot-no-add'))) {
  StoreOp $pair[0] $pair[1] 'add'
  Write-Host ("X1 now in: " + ((Isrg) -join ' | '))
  Run $pair[2]
  StoreOp $pair[0] $pair[1] 'remove'
}
# X1 이 믿지 않음 목록
$x1b = [Convert]::FromBase64String((Get-Content -Raw (Join-Path $T 'x1.b64')).Trim())
$ds = New-Object System.Security.Cryptography.X509Certificates.X509Store('Disallowed', 'LocalMachine'); $ds.Open('ReadWrite'); $ds.Add((New-Object System.Security.Cryptography.X509Certificates.X509Certificate2(, $x1b))); $ds.Close()
Run 'disallowed-no-add'
$ds = New-Object System.Security.Cryptography.X509Certificates.X509Store('Disallowed', 'LocalMachine'); $ds.Open('ReadWrite'); foreach ($c in @($ds.Certificates | Where-Object { $_.Thumbprint -eq 'CABD2A79A1076A31F21D253635CB039D4329A5E8' })) { $ds.Remove($c) }; $ds.Close()
# 연결 차단 흉내: release-assets → 127.0.0.1(연결 거부)
SetHosts @('127.0.0.1 ctldl.windowsupdate.com', '127.0.0.1 crl.microsoft.com', '127.0.0.1 release-assets.githubusercontent.com')
Run 'netblock-no-add'
SetHosts @('127.0.0.1 ctldl.windowsupdate.com', '127.0.0.1 crl.microsoft.com', '127.0.0.1 github.com')
Run 'tomorrow-line-mixed'
SetHosts @('127.0.0.1 ctldl.windowsupdate.com', '127.0.0.1 crl.microsoft.com')
# 실제 CurrentUser\Root 넣기 — 사람 없는 러너에서 무엇이 일어나는가(90초 상한 · 판정 아님)
$p = Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $T 'win-case.ps1'),'-Root',$Root,'-Case','cu-add-real','-Out',$Out) -PassThru -NoNewWindow
if (-not $p.WaitForExit(90000)) { Write-Host 'cu-add-real: 90초 안에 끝나지 않음(보안 경고 창 대기로 보임) — 멈춤'; try { $p.Kill() } catch { } ; (@{ case = 'cu-add-real'; pass = $true; result = 'hung-90s' } | ConvertTo-Json) | Set-Content (Join-Path $Out 'cu-add-real.json') }
$cu = (Get-Content -Raw (Join-Path $Out 'cu-add-real.json') | ConvertFrom-Json).result
Write-Host "cu-add-real result = $cu"
if ($cu -ne 'added') { $env:CU_ADD_STANDIN = '1' } else {
  # 사람 없이 들어갔다 — 뒤 사례를 위해 사용자 저장소에서 뺀다(삭제 확인 창에 걸릴 수 있어 60초 상한 자식으로)
  $rm = Start-Process powershell -ArgumentList @('-NoProfile','-Command',"`$s = New-Object System.Security.Cryptography.X509Certificates.X509Store('Root','CurrentUser'); `$s.Open('ReadWrite'); foreach (`$c in @(`$s.Certificates | Where-Object { `$_.Thumbprint -eq 'CABD2A79A1076A31F21D253635CB039D4329A5E8' })) { `$s.Remove(`$c) }; `$s.Close()") -PassThru -NoNewWindow
  if (-not $rm.WaitForExit(60000)) { try { Stop-Process -Id $rm.Id -Force } catch { }; Write-Host 'CU 되돌리기 60초 초과 — 뒤 사례는 present 로 실패할 수 있음' }
  Break-Roots
}
Run 'repair-le-root'
Break-Roots
Run 'tomorrow-line'
Set-Content -Encoding ASCII $hosts $hostsOrig
Write-Host '=== 결과 ==='
$all = @(Get-ChildItem $Out -Filter *.json | ForEach-Object { Get-Content -Raw $_.FullName | ConvertFrom-Json })
$all | ForEach-Object { Write-Host ("{0,-26} pass={1} {2}" -f $_.case, $_.pass, $_.result) }
$all | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $Out 'all.json')
$need = 'control-ok','normal-path','normal-line','broken-symptom','wait-trust-stops','diag-line','claude-direct','intercept-no-add','tomorrow-line-intercept','fake-le-intercept','policy-no-add','policy-unreadable-no-add','x1-in-ca-no-add','x1-in-lm-authroot-no-add','x1-in-cu-ca-no-add','x1-in-cu-authroot-no-add','disallowed-no-add','netblock-no-add','tomorrow-line-mixed','repair-le-root','tomorrow-line'   # cu-add-real = 관찰(판정 밖)
$bad = @($need | Where-Object { $n = $_; -not @($all | Where-Object { $_.case -eq $n -and $_.pass }).Count })
if ($bad.Count) { Write-Host ('FAILED: ' + ($bad -join ', ')); exit 1 }
Write-Host 'ALL PASS'
