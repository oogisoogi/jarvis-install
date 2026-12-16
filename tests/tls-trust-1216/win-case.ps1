# 0.3.53 TLS 신뢰 실패 시험 — 윈도우 러너(Windows PowerShell 5.1) · 한 사례 = 한 프로세스(인증서 사슬 캐시가 섞이지 않게)
# 쓰는 법: powershell -NoProfile -ExecutionPolicy Bypass -File win-case.ps1 -Root <저장소> -Case <이름> -Out <결과 폴더>
# ⚠이 시험은 러너 기계의 루트 저장소를 일부러 망가뜨린다(ISRG 뿌리 지우기 · 자동 갱신 끄기 · hosts) — 사람 기계에서 돌리지 마라.
param([string]$Root, [string]$Case, [string]$Out)
$ErrorActionPreference = 'Continue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072
$PS1 = Join-Path $Root 'install-master\bootstrap.ps1'
$res = [ordered]@{ case = $Case; pass = $false; notes = @() }
function Note($m) { $script:res.notes += [string]$m; Write-Host ('  · ' + $m); try { Add-Content -Encoding UTF8 -LiteralPath (Join-Path $Out ($Case + '.log')) -Value ([string]$m) } catch { } }   # 줄마다 파일에도(사례가 상한에 걸려 죽어도 남는다)
function Save { $script:res | ConvertTo-Json -Depth 5 | Set-Content -Encoding UTF8 (Join-Path $Out ($Case + '.json')); Write-Host ('RESULT ' + $Case + ' pass=' + $script:res.pass) }
function Get-InstallerDefs {
    $tok = $null; $err = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($PS1, [ref]$tok, [ref]$err)
    $out = @()
    foreach ($f in $ast.FindAll({ param($a) $a -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)) {
        if ($f.Parent -and $f.Parent.Parent -and ($f.Parent.Parent -eq $ast)) { $out += $f.Extent.Text }
    }
    # 설치기의 맨 위 대입문을 모두 싣는다(앞 판은 고른 것만 실어 직접 받기 갈래가 빠진 변수로 실패했다) — 실패하는 줄은 건너뛴다
    foreach ($s in $ast.EndBlock.Statements) {
        if ($s -is [System.Management.Automation.Language.AssignmentStatementAst]) { $out += $s.Extent.Text }
    }
    return $out
}
# ⚠스크립트 범위에서 정의해야 한다(함수 안 Invoke-Expression 은 그 함수 범위에만 남는다)
foreach ($defText in @(Get-InstallerDefs)) { try { Invoke-Expression $defText } catch { } }
# 바깥 효과 막이(화면·기록·전송) — 부른 것은 모두 적어 둔다
$script:Said = New-Object System.Collections.ArrayList
$script:Sent = New-Object System.Collections.ArrayList
$script:JCodes = New-Object System.Collections.ArrayList
function Say($m) { [void]$script:Said.Add([string]$m); Write-Host ('    SAY ' + $m); Note ('SAY ' + $m) }
function Write-Log($m) { Write-Host ('    LOG ' + $m); Note ('LOG ' + $m) }
# ⚠Invoke-Expression 으로 정의한 설치기 함수의 $script: 는 이 시험 파일의 스크립트 범위가 아닐 수 있다(1차 러너: 상태가 늘 빈칸) — 두 범위를 다 본다
function Get-FixState { foreach ($v in @((Get-Variable -Name TlsRootFixState -Scope Global -ValueOnly -ErrorAction SilentlyContinue), (Get-Variable -Name TlsRootFixState -Scope Script -ValueOnly -ErrorAction SilentlyContinue))) { if ($v) { return [string]$v } }; return '' }
function Add-ReportLines($l) { }
function Send-Progress($step, $ev, $elapsed, $detail, $envInfo, $extra) { [void]$script:Sent.Add(($ev + ' ' + $detail)) }
function Get-CurrentStep { '5/10' }
function Write-JCode($code, $desc) { [void]$script:JCodes.Add($code); Say ('jcode ' + $code + ' ' + $desc) }
function Set-NextStepRerun($m) { Say ('NEXT ' + $m) }
function Send-EvidenceOnce($r) { }
function Clear-WebMark($p, $w) { $true }
function Test-CysBody { @{ Body = $null } }
$Mode = 'full'
# 연결 대기 상한을 줄인다(시험이 30분을 붙들지 않게 · 갈래는 같다)
$NetWaitTimeoutSec = 60; $NetWaitIntervalSec = 10
$DlDir = Join-Path $Out ('dl-' + $Case)   # 사례마다 따로(앞 판은 공유해 뒤 사례가 「이미 있음」으로 건너뜀)
New-Item -ItemType Directory -Force -Path $DlDir | Out-Null
$X1Stores = { @(Get-IsrgX1Stores) -join ',' }
try {
switch ($Case) {
    'control-ok' {   # 망가뜨리기 전 — 네 주소 모두 ok 여야 시험이 뜻을 가진다
        $k = @('claude.ai', 'release-assets.githubusercontent.com', 'github.com', 'jarvis.godmeyou.kr' | ForEach-Object { $t = Test-TlsTrustTo $_; Note ($_ + ' ' + $t.kind + ' · ' + $t.issuer); $t.kind })
        $res.pass = (@($k | Where-Object { $_ -ne 'ok' }).Count -eq 0)
    }
    'normal-path' {   # 정상 윈도우(뿌리 있음) — 설치 길이 앞 판과 같아야 한다: [5/10] 한 번에 받기 · 넣기 갈래·보안 경고 0
        $script:RepairCalls = 0; $script:AddCalls = 0
        function Repair-LeRootTrust($a, $b) { $script:RepairCalls++; return $false }
        function Add-IsrgX1CurrentUser { $script:AddCalls++; return 'declined' }
        $rc = Step-DownloadCys
        $dst = Join-Path $DlDir $CysWinFile
        $ok = (Test-Path $dst) -and ((Get-CysFileSha256 $dst) -eq $CysWinSha256)
        $nc = Get-NetCause
        Note ('rc=' + $rc + ' file-ok=' + $ok + ' repair=' + $script:RepairCalls + ' add=' + $script:AddCalls + ' netcause=' + $nc + ' sent=' + ($script:Sent -join ' | ') + ' X1=' + (& $X1Stores))
        $res.pass = ($rc -eq 0) -and $ok -and ($script:RepairCalls -eq 0) -and ($script:AddCalls -eq 0) -and (@($script:Sent | Where-Object { $_ -like '*tls-root*' -or $_ -like 'wait*' }).Count -eq 0) -and ($nc -eq 'fine')
    }
    'normal-line' {   # 정상 윈도우에서 사람용 줄 — 「인증서 문제는 없습니다」 · 보안 경고 안내 0 · 저장소 무변
        $txt = (Get-Content -Raw -Encoding UTF8 $env:TOMORROW_LINE).Replace("powershell -ExecutionPolicy Bypass -File `$d }", "'WOULD-RUN ' + (Get-Item `$d).Length }")
        $before = & $X1Stores
        $o = @(& ([scriptblock]::Create($txt)) 2>&1 | ForEach-Object { [string]$_ })
        $o | ForEach-Object { Note $_ }
        $res.pass = (@($o -match '인증서 문제는 없습니다').Count -eq 1) -and (@($o -match '보안 경고').Count -eq 0) -and ((& $X1Stores) -eq $before)
    }
    'broken-symptom' {   # 현장 증상 재현 대조군 — claude.ai 받기가 같은 글자로 실패해야 한다
        try { [void](Invoke-RestMethod 'https://claude.ai/install.ps1' -UseBasicParsing -TimeoutSec 30); Note 'claude.ai 받기 성공(재현 실패)' } catch { $m = Get-ErrorChainText $_.Exception; Note ('claude.ai: ' + $m); $res.trust = [bool](Test-TlsTrustWords $m) }
        $a = Test-TlsTrustTo 'claude.ai'; $b = Test-TlsTrustTo 'release-assets.githubusercontent.com'; $g = Test-TlsTrustTo 'github.com'; $j = Test-TlsTrustTo 'jarvis.godmeyou.kr'
        Note ("claude.ai=$($a.kind) [$($a.errors) · $($a.chain)] release-assets=$($b.kind) [$($b.chain)] github=$($g.kind) jarvis=$($j.kind) X1=" + (& $X1Stores))
        $nc = Get-NetCause; Note ('Get-NetCause=' + $nc + ' trustFail=' + (Get-Variable ProbeTrustFail -Scope Global -ValueOnly -ErrorAction SilentlyContinue) + ' otherFail=' + (Get-Variable ProbeOtherFail -Scope Global -ValueOnly -ErrorAction SilentlyContinue))
        $res.pass = $res.trust -and ($a.kind -eq 'le-root') -and ($b.kind -eq 'le-root') -and ($g.kind -eq 'ok') -and ($j.kind -eq 'ok')   # 연결 원인 이름은 wait-trust-stops 가 판정(이 자리는 6초 HEAD 상한에 흔들림 · 기록만)
    }
    'wait-trust-stops' {   # 연결 대기 고리 = 신뢰 실패면 30분을 붙들지 않고 J-NET-05 로 곧바로 멈춘다 · 대기 신호 1건(net=trust)
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $r = Wait-ForConnection '[5/10]' { $false }
        Note ('return=' + $r + ' sec=' + [int]$sw.Elapsed.TotalSeconds + ' jcodes=' + ($script:JCodes -join ',') + ' sent=' + ($script:Sent -join ' | '))
        $res.pass = ($r -eq $false) -and ($sw.Elapsed.TotalSeconds -lt 60) -and ($script:JCodes -contains 'J-NET-05') -and (@($script:Sent | Where-Object { $_ -like 'wait net=trust' }).Count -ge 1)
    }
    'cu-add-real' {   # 실제 CurrentUser\Root 넣기(보안 경고 창) — 러너는 사람이 없다: 무엇이 일어나는지만 적는다(관찰 · 합격 판정에 넣지 않음 = win-run.ps1 $need 밖)
        $r = Add-IsrgX1CurrentUser
        Note ('Add-IsrgX1CurrentUser=' + $r + ' X1=' + (& $X1Stores))
        $res.result = $r; $res.pass = $null
    }
    'repair-le-root' {   # [5/10] 갈래 전체: 받기 실패(신뢰) → le-root → 넣기 → 다시 받기 → 크기·지문 확인 → 0
        if ($env:CU_ADD_STANDIN -eq '1') {
            # 러너에서 CurrentUser\Root 넣기가 창을 못 띄워 멈추거나 거절되면, 넣는 저장소만 LocalMachine\Root 로 바꿔 「넣은 뒤」 갈래를 잰다(기록에 남김).
            function Add-IsrgX1CurrentUser { $b = Get-IsrgX1Bytes; if ($null -eq $b) { return 'mismatch' }; $c = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2(, [byte[]]$b); $st = New-Object System.Security.Cryptography.X509Certificates.X509Store('Root', 'LocalMachine'); $st.Open('ReadWrite'); $st.Add($c); $st.Close(); Note 'STAND-IN: LocalMachine\Root 에 넣음'; return 'added' }
            Note 'CU_ADD_STANDIN=1'
        }
        $rc = Step-DownloadCys
        $dst = Join-Path $DlDir $CysWinFile
        $ok = (Test-Path $dst) -and ((Get-CysFileSha256 $dst) -eq $CysWinSha256)
        Note ('rc=' + $rc + ' file-ok=' + $ok + ' state=' + (Get-FixState) + ' jcodes=' + ($script:JCodes -join ',') + ' sent=' + ($script:Sent -join ' | ') + ' X1=' + (& $X1Stores))
        $res.pass = ($rc -eq 0) -and $ok -and (@($script:Sent | Where-Object { $_ -like 'info tls-root=added' }).Count -eq 1)
    }
    { $_ -in 'intercept-no-add', 'fake-le-intercept' } {   # 바꿔치기 흉내 — intercept-no-add = 다른 인증서 서버(이름 불일치) · fake-le-intercept = 발급자 글자를 「O=Let's Encrypt」로 꾸민 가짜 CA(이름 일치 · codex 1R BLOCK 1 재현) — 아무것도 넣지 않고 J-NET-05 · state=intercept
        $before = & $X1Stores
        $rc = Step-DownloadCys
        Note ('rc=' + $rc + ' state=' + (Get-FixState) + ' jcodes=' + ($script:JCodes -join ',') + ' X1 before=' + $before + ' after=' + (& $X1Stores))
        $res.pass = ($rc -eq 5) -and ((Get-FixState) -eq 'intercept') -and ($script:JCodes -contains 'J-NET-05') -and ((& $X1Stores) -eq $before)
    }
    { $_ -in 'policy-no-add', 'disallowed-no-add', 'policy-unreadable-no-add', 'x1-in-ca-no-add', 'x1-in-lm-authroot-no-add', 'x1-in-cu-ca-no-add', 'x1-in-cu-authroot-no-add' } {   # 넣지 않고 멈춤: 정책 막힘 · 믿지 않음 목록 · 정책 키 못 읽음(= 막힘) · X1 이 CA 저장소에 있음(= 있음)
        $want = @{ 'policy-no-add' = 'policy'; 'disallowed-no-add' = 'disallowed'; 'policy-unreadable-no-add' = 'policy'; 'x1-in-ca-no-add' = 'present'; 'x1-in-lm-authroot-no-add' = 'present'; 'x1-in-cu-ca-no-add' = 'present'; 'x1-in-cu-authroot-no-add' = 'present' }[$Case]
        $beforeStores = & $X1Stores
        $rc = Step-DownloadCys
        Note ('rc=' + $rc + ' state=' + (Get-FixState) + ' want=' + $want + ' jcodes=' + ($script:JCodes -join ',') + ' X1=' + (& $X1Stores))
        $noAdd = (@($script:Sent | Where-Object { $_ -like 'info tls-root=*' }).Count -eq 0) -and ((& $X1Stores) -eq $beforeStores)   # CurrentUser\Root 는 기계 루트도 함께 보이는 논리 저장소라 「있음」 비교는 전후 같음으로
        if ($Case -in 'x1-in-lm-authroot-no-add', 'x1-in-cu-authroot-no-add') {
            # AuthRoot 의 X1 은 윈도우가 믿는 뿌리일 수 있다 — 그러면 받기가 그냥 된다(rc 0). 어느 쪽이든 「넣지 않음」이 합격 조건이다.
            $res.pass = $noAdd -and ((($rc -eq 0)) -or (($rc -eq 5) -and ((Get-FixState) -eq 'present')))
        } else {
            $res.pass = ($rc -eq 5) -and ((Get-FixState) -eq $want) -and ($script:JCodes -contains 'J-NET-05') -and $noAdd
        }
    }
    'netblock-no-add' {   # 연결 차단 흉내(hosts 로 release-assets → 닿지 않는 주소) — 신뢰 실패가 아니므로 넣기 갈래에 들어가지 않는다(종전 대기 길)
        $NetWaitTimeoutSec = 40; $NetWaitIntervalSec = 10
        $before = & $X1Stores
        $rc = Step-DownloadCys
        Note ('rc=' + $rc + ' state=' + (Get-FixState) + ' jcodes=' + ($script:JCodes -join ',') + ' sent=' + ($script:Sent -join ' | ') + ' X1 after=' + (& $X1Stores))
        $res.pass = ($rc -eq 5) -and (-not (Get-FixState)) -and (-not ($script:JCodes -contains 'J-NET-05')) -and ((& $X1Stores) -eq $before) -and (@($script:Sent | Where-Object { $_ -like 'wait net=*' }).Count -ge 1)
    }
    'claude-direct' {   # [2/10] 신뢰 실패 → downloads.claude.ai 직접 받기 갈래가 이 상태에서 실제로 끝까지 가는가
        $env:USERPROFILE = Join-Path $Out 'home'; New-Item -ItemType Directory -Force -Path $env:USERPROFILE | Out-Null
        $ok = (@(Install-ClaudeDirect)[-1] -eq $true)
        Note ('Install-ClaudeDirect=' + $ok)
        $res.pass = $ok
    }
    'diag-line' {   # 내일용 진단 줄(진단만)
        $o = @(& ([scriptblock]::Create((Get-Content -Raw -Encoding UTF8 $env:DIAG_LINE))) 2>&1 | ForEach-Object { [string]$_ })
        $o | ForEach-Object { Note $_ }
        $res.pass = (@($o -match '^\[le-root\] claude\.ai').Count -eq 1) -and (@($o -match '^\[le-root\] release-assets').Count -eq 1) -and (@($o -match '^\[ok\] github\.com').Count -eq 1) -and (@($o -match '^\[ok\] jarvis').Count -eq 1)
    }
    'tomorrow-line' {   # 내일용 한 줄 전체(설치 이어 가기 대신 받은 설치 도우미 크기만 적음 · CU_ADD_STANDIN 이면 넣는 곳만 LocalMachine)
        $txt = Get-Content -Raw -Encoding UTF8 $env:TOMORROW_LINE
        $txt = $txt.Replace("powershell -ExecutionPolicy Bypass -File `$d }", "'WOULD-RUN ' + (Get-Item `$d).Length }")
        if ($env:CU_ADD_STANDIN -eq '1') { $txt = $txt.Replace("X509Store('Root', 'CurrentUser')", "X509Store('Root', 'LocalMachine')").Replace("Where-Object { `$_ -eq 'CurrentUser\Root' }", "Where-Object { `$_ -eq 'LocalMachine\Root' }"); Note 'STAND-IN: LocalMachine\Root' }
        $o = @(& ([scriptblock]::Create($txt)) 2>&1 | ForEach-Object { [string]$_ })
        $o | ForEach-Object { Note $_ }
        # 러너 IP 는 우리 사이트가 403 으로 막는다(2026-09-09 러너 실측과 같음) — 그 줄이면 「설치 도우미 받기까지 갔다」로 본다
        $res.pass = (@($o -match '됐습니다 — 인증서 문제가 풀렸습니다').Count -eq 1) -and ((@($o -match '^WOULD-RUN [0-9]{5,}').Count -eq 1) -or (@($o -match '설치 파일을 받지 못했습니다: .*\(403\)').Count -eq 1))
    }
    'tomorrow-line-mixed' {   # 뿌리 없음 + 다른 주소 연결 끊김(github.com → 127.0.0.1) — 사람용 줄이 아무것도 넣지 않고 멈춰야 한다(교차 검토 3차 BLOCK)
        $txt = Get-Content -Raw -Encoding UTF8 $env:TOMORROW_LINE
        $before = & $X1Stores
        $o = @(& ([scriptblock]::Create($txt)) 2>&1 | ForEach-Object { [string]$_ })
        $o | ForEach-Object { Note $_ }
        $res.pass = (@($o -match '연결 끊김도 있습니다').Count -eq 1) -and (@($o -match '보안 경고|설치를 이어 갑니다').Count -eq 0) -and ((& $X1Stores) -eq $before)
    }
    'tomorrow-line-intercept' {
        $txt = Get-Content -Raw -Encoding UTF8 $env:TOMORROW_LINE
        $o = @(& ([scriptblock]::Create($txt)) 2>&1 | ForEach-Object { [string]$_ })
        $o | ForEach-Object { Note $_ }
        $res.pass = (@($o -match '바꿔치기합니다').Count -eq 1) -and (@($o -match 'WOULD-RUN|설치를 이어 갑니다').Count -eq 0)
    }
    default { Note ('모르는 사례 ' + $Case) }
}
} catch { Note ('예외: ' + $_.Exception.Message + ' @' + $_.InvocationInfo.ScriptLineNumber) }
Save
