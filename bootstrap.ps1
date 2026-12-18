# 자비스 설치 도우미 — 윈도우
#
# 하는 일 4가지
#   1) 이 컴퓨터의 상태를 살펴 환경 보고 1장을 쓴다
#   2) 클로드 코드가 없거나 낡았으면 공식 설치기로 설치한다
#   3) 로그인 화면을 열고 승인이 끝날 때까지 기다린다
#   4) 자비스를 깨워 환경 보고를 사람 말로 옮겨 준다
# 다시 실행하면 끝난 단계는 건너뛰고 이어서 간다.
#   ⛔사람에게 「같은 줄을 다시 돌려 주십시오」라고 말하지 않는다 — 2026-09-10 실기에서
#     **사용자 막힘으로 확정**된 문구다. 대신 Show-RerunHow 가 창 여는 법과 **명령 전체**를 인쇄한다.
#
# 쓰는 법
#   powershell -File bootstrap.ps1                 전 단계
#   powershell -File bootstrap.ps1 -DetectOnly     살펴보기만 하고 환경 보고 1장을 쓴 뒤 끝낸다
#   powershell -File bootstrap.ps1 -DryRun         판정은 다 하되 바깥을 바꾸는 행위는 하지 않는다
#
# 배포 한 줄 (사람이 붙여넣는 것 — cmd 창과 PowerShell 창 어느 쪽에서도 이 명령이 그대로 돈다)
#   powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Remove-Item ([Environment]::GetFolderPath('UserProfile')+'\install-jarvis.ps1') -ErrorAction SilentlyContinue; irm https://jarvis.godmeyou.kr/install/bootstrap.ps1 -OutFile ([Environment]::GetFolderPath('UserProfile')+'\install-jarvis.ps1') -ErrorAction Stop; powershell -ExecutionPolicy Bypass -File ([Environment]::GetFolderPath('UserProfile')+'\install-jarvis.ps1') } catch { Write-Host '설치 파일을 받지 못했습니다. 인터넷 연결을 확인하신 뒤 이 줄을 다시 붙여 넣어 주십시오.'; exit 1 }"
#   -ExecutionPolicy Bypass 가 없으면 윈도우 기본값(Restricted)에서 스크립트가 로드되지 않는다.
#   왜 이 모양인가 (구판은 cmd 창에 붙여넣으면 안 돌았다)
#     - 구판은 맨 앞이 irm 이라 cmd 창에서는 그런 명령이 없다는 오류가 난다.
#     - 이 줄에는 $ 도 % 도 없다. 자리는 PowerShell 안에서 .NET 으로 직접 구한다.
#       (cmd 는 큰따옴표 안에서 %이름% 만 바꾸고 $ 는 건드리지 않는다. 그래도 둘 다 안 쓰는 편이
#        읽는 사람에게 「이 줄은 어느 창에서든 같다」를 분명히 보여 준다.)
#     - 폴더 경로에 공백이나 우리말이 있어도 괄호 안의 식이 한 덩어리로 넘어가므로 인자가 쪼개지지 않는다.
#     - cmd 는 큰따옴표 안의 ( 와 ' 를 특별하게 보지 않으므로 그대로 통과한다.
#   내려받는 자리를 임시 폴더에서 사용자 폴더로 옮겼다(2026-09-06)
#     - 임시 폴더는 다른 프로그램이나 정책이 언제든 비울 수 있고, 회사 컴퓨터에서는
#       그 자리에서의 실행 자체를 막아 두는 설정이 흔하다. 그러면 받기는 받았는데 실행에서 막힌다.
#     - 사용자 폴더에 두면 나중에 무엇이 걸렸는지 물을 때 그 파일이 그대로 남아 있다.
#     - 자리는 사용자 폴더 바로 아래 한 파일이다. 새 폴더를 만들지 않는다 —
#       한 줄에 만드는 단계를 더하면 그 단계가 또 하나의 시험 안 된 자리가 된다.
#     - 지우는 법은 reset-clean.ps1 이 안다(옛 임시 폴더 자리도 함께 지운다).
#   이 줄은 아직 윈도우 실물에서 돌려 본 적이 없다. 첫 실기에서 확인한다.
#
# 이 파일은 UTF-8 with BOM 으로 저장한다.
#   Windows PowerShell 5.1 은 BOM 없는 .ps1 을 ANSI(cp949)로 읽어 한글 리터럴과 정규식이 깨진다.
#   파싱은 통과하므로 문법 검사로는 안 잡힌다.
#
# 규율: 관리자 권한으로 스스로 승격하지 않는다 · 시스템 설정을 바꾸지 않는다 · 외부 주소는 공식 2곳만 쓴다

param(
    [switch]$DetectOnly,
    [switch]$DryRun
)
# 🔴0.3.36 시험용 함수 묶음 표시를 **읽어 들인 순간에** 고정한다(이종 검토 · 맥 JARVIS_LIB_ONLY_AT_LOAD 짝) — 시험이 읽은 뒤
#   $env:JARVIS_LIB_ONLY = '' 로 비워도(시험 관용구) 라이브 차단(Get-ProgressUrl · $HelpApiUrl)은 풀리지 않는다. 사람이 쓰는 설치 = $false = 무변화.
$script:JarvisLibOnly = ($env:JARVIS_LIB_ONLY -eq '1')

# 🔴2026-11-11: 윈도우 10 미만(7·8·8.1)은 **가장 먼저** 친절하게 멈춘다.
#   왜: 클로드 코드는 윈도우 10 1809 이상만 지원한다(공식 문서 code.claude.com/docs/en/setup 「System requirements」
#     · 2026-11-11 확인). 그 아래에서 끝까지 가면 [2/10] 공식 설치기에서 뜻 모를 오류로 끝난다.
#   판 판별 = 레지스트리 CurrentBuildNumber(윈도우 10 첫 빌드 = 10240 · 8.1 = 9600 · 8 = 9200 · 7 = 7601).
#     [Environment]::OSVersion 은 쓰지 않는다 — Windows PowerShell(.NET Framework)에서는 호환 모드일 때 틀린 판을
#     돌려줄 수 있다(learn.microsoft.com/dotnet/api/system.environment.osversion 「Remarks」 · 2026-11-11 확인).
#     그 틀린 값(6.2)으로 막으면 멀쩡한 윈도우 10 을 막는다 ⇒ 레지스트리를 못 읽으면 막지 않고 지나간다(fail-open).
#   이 블록은 PowerShell 2.0 문법만 쓴다(윈도우 7·8.1 기본 PowerShell 은 2.0·4.0).
#   ⚠단 PowerShell 은 파일 전체를 먼저 해석하므로, 파일 어딘가에 옛 PowerShell 이 못 읽는 문법이 있으면 이 블록까지 오지 못한다 — 윈 실기 몫.
#     겨냥 = 윈도우 8·8.1 기본(PowerShell 3.0·4.0): 파일에 PS5 전용 해석 문법(class·enum·using)을 넣지 않는다(tests/winver-gate-run.sh ⓔ).
#     윈도우 7 기본(PowerShell 2.0)은 설치 줄의 irm 이 없어 이 파일을 받기 전에 끝난다 — 그 갈래의 안내는 설치 줄 쪽 몫이다(이 블록 밖).
function Test-WinTooOld([int]$Build) {
    return (($Build -gt 0) -and ($Build -lt 10240))
}
function Get-WinTooOldLines([int]$Build) {
    return @(
        '',
        ('이 컴퓨터의 윈도우(빌드 ' + $Build + ')에는 자비스를 설치할 수 없습니다. 자비스는 윈도우 10 이상이 필요합니다.'),
        '윈도우 10 또는 11 컴퓨터에서 받은 설치 줄을 붙여 넣어 주십시오.',
        '붙여 넣을 때는 창 안에서 마우스 오른쪽 단추를 한 번 누르면 됩니다.',
        '이 컴퓨터의 설정은 아무것도 바꾸지 않았습니다(받아 둔 설치 파일 1개만 사용자 폴더에 남아 있습니다).',
        ''
    )
}
if ((-not $script:JarvisLibOnly) -and ([Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT)) {
    $winBuildNo = 0
    try {
        $winBuildNo = [int]((Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name 'CurrentBuildNumber' -ErrorAction Stop).CurrentBuildNumber)
    } catch { $winBuildNo = 0 }
    if (Test-WinTooOld $winBuildNo) {
        foreach ($winOldLine in (Get-WinTooOldLines $winBuildNo)) { Write-Host $winOldLine }
        exit 1
    }
}

# 🔴2026-09-17(c8 · 09-17 19:49 실기 · 도움 7NBPKA79 · J-PATH-01 오판정):
#   64비트 윈도우에서 시작 메뉴의 「Windows PowerShell (x86)」(32비트 프로세스)로 이 파일을 열면
#   [1-1] 환경 보고는 64bit=True 를 정확히 찍으면서도(OS 판정) 그 32비트 프로세스 안에서
#   공식 클로드 설치기가 3초 만에·종료 코드 미판독으로 조용히 실패한다(같은 날 AMD64 기기는 정상) —
#   우리 안내가 아니라 그 프로세스 자체의 문제라 여기서 못 고친다. 가장 이른 자리(사람이 무엇을 보기도
#   전)에서 64비트 PowerShell 로 **같은 한 줄**을 자동으로 다시 열어 넘긴다.
# ★판정·인자 조립을 함수로 뺀다 — [Environment] 정적 값을 직접 묻는 한 줄이면, 32비트 프로세스가
#   없는 이 기계(pwsh 는 64비트뿐)에서는 그 갈래를 흉내로 재는 길이 없다. 값을 인자로 받는 순수
#   함수라야 시험이 값을 주입해 갈래를 강제로 태울 수 있다(installer-0325 c8-mutate.ps1).
function Test-Ps32OnWin64([bool]$IsOsX64, [bool]$IsProcX64) {
    return ($IsOsX64 -and (-not $IsProcX64))
}
function Build-Ps32RelaunchArgs([string]$ScriptPath, [bool]$DetectOnlyFlag, [bool]$DryRunFlag) {
    # 🔴경로는 큰따옴표로 감싸서 넘긴다(dbg-D5 F7) — Start-Process 는 배열 원소를 따옴표 없이 공백으로
    #   이어 붙인다. 사용자 폴더 이름에 공백이 있으면(C:\Users\홍 길동) -File 경로가 쪼개져 다시 연 창이 파일을 못 찾는다.
    #   윈도우 파일 이름에는 큰따옴표가 들어갈 수 없으므로 감싸기만으로 충분하다(tests/d5-f7-relaunch-space-path.sh).
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $ScriptPath + '"'))
    if ($DetectOnlyFlag) { $a += '-DetectOnly' }
    if ($DryRunFlag) { $a += '-DryRun' }
    return $a
}
if (Test-Ps32OnWin64 ([Environment]::Is64BitOperatingSystem) ([Environment]::Is64BitProcess)) {
    $sysnative = Join-Path $env:WINDIR 'sysnative\WindowsPowerShell\v1.0\powershell.exe'
    if ((Test-Path -LiteralPath $sysnative) -and $PSCommandPath) {
        Write-Host '32비트 PowerShell 에서 열렸습니다 — 64비트 PowerShell 로 이어서 엽니다.'
        $reArgs = Build-Ps32RelaunchArgs $PSCommandPath $DetectOnly.IsPresent $DryRun.IsPresent
        $relaunch = Start-Process -FilePath $sysnative -ArgumentList $reArgs -NoNewWindow -Wait -PassThru
        exit $relaunch.ExitCode
    }
    # sysnative 경로가 없거나(옛 윈도우) 이 파일로 직접 돌고 있지 않으면(예: -Command 로 안에서 호출)
    # 재실행을 못 한다 — 여기서 조용히 넘기면 [2/10] 이 J-PATH-01(재시작 처방·이 원인에 안 맞음)로
    # 오판정한다. 표지만 남겨 [2/10] 판정 분기(J-PS32-01)가 원인을 정확히 말하게 한다.
    $script:Ps32NoRelaunch = $true
}

# $ErrorActionPreference = 'Stop' 을 쓰지 않는다: 이 스크립트는 실패를 죽음이 아니라 판정값(enum)으로 적는다.
$ErrorActionPreference = 'Continue'

$BootstrapVersion = 'v1'
$ReportHead = '[자비스] 환경 보고 v0'   # ④단 첫 응답의 고정 첫 줄

# ── 핀 (외부 URL은 이 두 줄이 전부다) ─────────────────────────────
$ClaudeInstallUrl = 'https://claude.ai/install.ps1'
# 🔴공식 설치기가 **실제로 파일을 받아 오는 자리**다(설치기 0.3.28 · 2026-09-21).
#   09-20 22:1x 깨끗한 기계 3대(MT3G4UWR·JV9PAQ5X·2JZH3G77)에서 [2/10] 이 1초 만에 끝나고 파일이 안 생겼다.
#   그때 1-7 망 점검은 claude.ai 와 우리 릴리스 두 곳만 봤다 — **정작 받아 오는 이 자리는 안 봤다.**
#   답은 판번 한 줄(예: 2.1.278)이다 — 200 만으로는 로그인 담벼락·오류 쪽 200 과 갈리지 않는다.
$ClaudeDownloadProbeUrl = 'https://downloads.claude.ai/claude-code-releases/stable'
# 🔴v0.3.18 — 참가자 클로드는 **stable 채널**로 깔고 그 채널에 묶는다(자동 판올림으로 참가자 화면이 수업 중에 바뀌지 않게).
#   공식 문서(code.claude.com/docs/en/setup · 2026-09-15 확인): 설치기는 `stable` 인자를 받고 「설치 때 고른 채널이 자동 판올림의 기본값이 된다」 ·
#   설정 열쇠 = settings.json 의 "autoUpdatesChannel": "stable"(약 1주 늦고 큰 퇴행 판을 건너뜀). ⇒ 설치 인자 + 설정 열쇠 둘 다.
$ClaudeChannel    = 'stable'
# 「설치기가 시작하자마자 죽었다」의 경계(초) — 09-20 실기 3대는 전부 1초였다. 32비트 갈래(J-PS32-01)와 같은 값을 쓴다.
$ClaudeInstallFastExitSec = 3
$script:NetFailed = $false   # 1-7 네트워크 점검에 실패 행이 있었나(v0.3.32 · [2/10] J-DL-07 갈래가 읽는다)
$CysSiteUrl       = 'https://github.com/oogisoogi/cys-ro/releases/latest'   # 손으로 받을 때의 자리 = 우리 릴리스 페이지

# ── 자리 ──────────────────────────────────────────────────────────
$JarvisHome = if ($env:JARVIS_HOME) { $env:JARVIS_HOME } else { Join-Path $env:USERPROFILE 'install-jarvis' }
# 🔴꼬리 빗금을 한 번에 걷어낸다(맥판과 같은 까닭 · 교차 검토 1차 NEW-1 · 2026-09-11).
while ($JarvisHome.Length -gt 1 -and ($JarvisHome.EndsWith('\') -or $JarvisHome.EndsWith('/'))) {
    $JarvisHome = $JarvisHome.Substring(0, $JarvisHome.Length - 1)
}
$LogFile       = Join-Path $JarvisHome 'bootstrap.log'
$ReportFile    = Join-Path $JarvisHome 'env-report.md'
$DirectiveFile = Join-Path $JarvisHome 'install-directive.md'
# 설치가 끝까지 섰다는 표지(C1) — 성공 두 자리(Set-FleetFinished)에서만 쓴다 · 내용 = 한 줄(시각·설치 도우미 판·cys 판).
#   다음 실행이 이 파일의 **쓰인 시각**을 보고 「방금 끝난 설치」인지 가른다(Test-RecentInstallDone).
$InstallDoneFile = Join-Path $JarvisHome 'install-done.txt'
$RerunDoneWindowSec = 600   # 완료 뒤 이 시간(10분) 안의 재실행만 「이미 끝나 있습니다」로 끝낸다(master#eeaa7413 A안) · 그 뒤 재실행은 정상 진행
$DlDir         = Join-Path $JarvisHome 'dl'

# cys 설치 파일 — 판본을 파일 이름에 박아 배포하므로 여기에 핀한다.
# 크기가 안 맞으면 받다 끊긴 것이거나 배포가 바뀐 것이다. 어느 쪽이든 진단하고 멈춘다.
# ★2026-09-09 자체 배포 전환(윈도우): 받을 곳 = 우리가 서명해 발행한 릴리스. 벤더 판을 깔면 그 뒤의
#   업데이트도 벤더 궤도를 타서 우리 수리가 그 기계에 닿지 않는다(노트북 실기 2026-09-09).
#   맥(bootstrap.sh)은 우리 빌드가 무서명이라 아직 벤더 dmg 그대로다.
# ★★릴리스 핀 자리(v0.3.18) — 다음 판(cysr 1.0.0 · 앱+팩 단일 판번)으로 올릴 때 고치는 곳은 **이 블록뿐**이다:
#   $CysDisplayName · $CysVersion · $CysWinFile(자산 이름이 바뀌면) · $CysWinBytes · $CysWinSha256 — 값은 발행 뒤 SHA256SUMS.txt 와 대조(tests/win-pin-release.sh).
#   화면 머리글은 이 값으로 「<이름> <판> · 설치 도우미 <설치기 판>」 을 찍는다(설치기 판 = $InstallerVersion · 별도 semver).
$CysDisplayName = 'cysr'
# 0.3.34: 핀 = 1.1.5 드래프트 발행 자산 실측값(2026-09-23 · 1.1.4 미발행 승계 · 9차 절단 fd356c06)
# 0.3.35: 핀 값 = 1.1.5 11차 절단 발행 자산 실측값(태그 커밋 526325bf · SUMS 418a1b6e · 11차 재핀에서 채움) · 바뀐 것 = 맥: 저희 자산 404 의 원작자 판 폴백 제거(J-DL-05 · F1) · 재설치가 「지웁니다」를 묻지 않음(F2) · [5/10]~[8/10] 막힘 뒤 각성 금지(F3) / 윈: 배포 한 줄이 받기 실패면 옛 파일을 안 돌림(F5) · [2/10] 빠른 종료 판정 수리(F6) · 32비트 창 재실행 경로 인용(F7) · 끝맺음 오류 가르기 캐시(F9) · [5/10]~[8/10] 막힘 뒤 각성 금지(F3 짝 · r2 결정 A) / 양쪽: 코드 없는 실패 끝에도 실패 이벤트(F10①) · 맥 407 즉시 끝(F10③) · dbg-D5
# 0.3.36: 핀 값 그대로(1.1.5 · 태그 커밋 526325bf) · SUMS 주석만 발행본 값으로 · 바뀐 것 = 재설치 끝 rc 25 뒤 60초 다시 보기(X-5) · 재설치 끝 안내를 「다음에 할 일」 한 줄로(F13)
# 0.3.36(윈 핀 올림): 1.1.6 드래프트 자산 실측값(2026-09-25 · 릴리스 API 자산 digest·크기 + 인증 받기 실물 sha256 대조 · 드래프트라 SHA256SUMS.txt 자산 없음 → 발행 때 함께 올라야 tests/win-pin-release.sh 가 초록) · 맥 핀은 그대로(맥 자산 산출 뒤 따로)
# 0.3.36(재절단 핀): 1.1.6 재절단 드래프트(2026-09-26 · 릴리스 id 396787705 · 대상 커밋 76d2b5e9 · build_id 76d2b5e9d2c2.20260925T1540Z) 자산 실측값으로 윈·맥 함께 교체 · 판번 1.1.6 그대로
# 0.3.37: 핀 값 그대로(cysr 1.1.6 재절단) · 바뀐 것 = 원격 해결만: 윈 파일·폴더 읽기는 연 핸들로만(연 핸들의 최종 경로가 작업 폴더 아래일 때만 · 이음줄을 따라가지 않고 엶) · 깨우기 성공 = 종료 코드 0 그리고 surface: · 오래돼 보이는 실행 기록 잠금을 추측으로 치우지 않음
# 0.3.38: 핀 값 그대로(cysr 1.1.6) · 바뀐 것 = 윈 설치 결함 묶음(2026-09-30 노트북): 설치 확인 = 파일 판 · 설치 자리 = /D 한 자리 · 설치 창 폴백 0 · 창 실행 파일 확인 · 백신 보류 1분 판정 · 쓸 수 없는 자리를 가리키는 옛 설치 자리 기억 정리 / 맥: 코드 변경 0(한 릴리스 = 한 판번)
# 0.3.39: cysr 1.1.7 과 함께 내는 판(핀은 1.1.7 절단 뒤 · 그 전까지 1.1.6) · 바뀐 것 = 0.3.38 위에 [7/10]·창 찾기·원격 해결이 [6/10] 본체 폴더를 먼저 · 같은 판 덮어 깔기 기다림 · 옛 설치 자리 기억 정리 보강(숨김 파일 · 원래 값 기록 못 하면 안 지움) · 백신 창 단추 안내 = 본 창 기준 · 버린 설치 목록 후보 기록 1줄 · 없는 드라이브 항목 오류 0 / 맥: 원격 해결의 cys 도 [7/10] 이 고른 것 먼저
# 0.3.40: cysr 1.1.8 핀(값은 0.3.39 뒤 편입분 그대로) · 바뀐 것 = 자동 새 판 바꾸기와의 잠금 참가·위임 + 되돌림 파일 챙기기(진단 코드 J-UPD-01~03) · 지우개: 참가 자리가 ~\.cys 안이어도 그것만 제자리에 두고 나머지는 보관 폴더로 / 맥: 같은 잠금 참가·위임 · 인텔 맥 핀 대조 시험
# 0.3.41: cysr 1.1.9 핀(발행 2026-10-17 · 릴리스 SHA256SUMS.txt 403a8be0…) · 코드 변경 0 — 핀 값과 판번만
# 0.3.43(2026-10-30): 핀 그대로(cysr 1.1.10) — 도움 사례 진단 갈래(J-INST-01 · J-DL-08 · J-NET-04 · J-APP-02) · 로그인 대기 입력 수집 = 사용 여부만 + 첫 화면 고지 1구절
# 0.3.42: cysr 1.1.10 핀(발행 2026-10-23 · 값 = 발행할 자산 실물 실측 · 릴리스 SHA256SUMS.txt 대조는 발행 뒤 tests/win-pin-release.sh) · 코드 변경 0 — 핀 값과 판번만
# 0.3.44: cysr 1.1.14 핀(발행 2026-11-06 · 값 = 발행 자산 실물 실측 · 릴리스 SHA256SUMS.txt 대조 = tests/win-pin-release.sh) · 코드 변경 0 — 핀 값과 판번만
# 0.3.45(2026-11-09): 핀 그대로(cysr 1.1.14) — 윈 사례 Q6LNC844 수리(설치 창 그림 형식 등록 · 로그인 대기 중 Ctrl+C 를 글자로 · 그림 별도 프로세스 10초 상한 · WT_SESSION 판별)
# 0.3.46(2026-11-22): cysr 1.1.16 핀(발행 2026-11-22 · 값 = 발행 자산 실물 실측 · 릴리스 SHA256SUMS.txt 대조 = tests/win-pin-release.sh) · 코드 변경 0 — 핀 값과 판번만
# 0.3.47(2026-11-23): 설치·갱신 직후 본부 자비스(master)만 RC 켬(write_master_wake_settings · Write-MasterWakeSettings) · cysr 1.1.17 핀(값 = 태그 런 release 45072298565 의 발행 자산 · 릴리스 공개 전이라 SHA256SUMS.txt 대조는 공개 뒤 tests/win-pin-release.sh)
# 0.3.49(2026-11-25): cysr 1.1.19 핀(발행 2026-11-25 · 값 = 공개 릴리스 v1.1.19 SHA256SUMS.txt(그 파일 자신의 sha256 = c41c6ff3f51203f4b877df4dee795fc5721610c69e30e9fce30f19d9d3086125 · 1162 B · 13행) 줄과 바이트 일치) · 코드 변경 0 — 핀 값과 판번만
# 0.3.50(2026-11-26 · 후보): 가림 v3 이식 + 미발행 r13 고침 편입(r13/scrub-v3-port 에서 「0.3.46(2026-11-15)」로 적혔던 판 — 공개된 적 없음 · 라이브 0.3.46(11-22)과 다른 판): 11-15 적대 검토 확정 지적 수리(사용자 PATH 값 종류 유지 · 설정 파일 바꿔 끼우기 · trust-seed 합치기 · J-RM-01 정상 갈래 · 함수형 원격 명령 · 글자 첨부 지우기 · 폴링 출처 헤더) + 윈도우 10 미만 맨 앞 멈춤 · 가림 v3 · 사람이 멈춘 대기 끝 = info 표식
#   0.3.50 에 함께 든 것: 윈 [3/10] 90초 첫 점검·「다시 실행하지 마십시오」·대기 하트비트 표지(50267f8) · 윈 관리자 창 설치에서도 [9/10] 앱 창을 일반 권한으로(1d078f1) · [9/10] 데몬 자동 복원이 끝나기를 기다린 뒤 master 자리(맥 76a1231 · 윈 3cc4031)
#   핀 = cysr 1.1.23(발행 2026-12-18 · 값 = 공개 릴리스 v1.1.23 SHA256SUMS.txt(그 파일 자신의 sha256 = 2a6370236001738c92827d9b26c27834df55f7c4f1fab4139329da7920780882) 줄과 바이트 일치 · 같은 값 = 묶음 2a pin1123.py)
# 0.3.53(2026-12-16 · 도움 K3JSZXRF·73K4PQZN): 핀 그대로(cysr 1.1.22) — 인증서 신뢰 실패 갈래(J-NET-05 · [5/10] ISRG Root X1 사용자 저장소 넣기 · [2/10] downloads.claude.ai 직접 받기 · 연결 대기 하트비트)
# 0.3.54(2026-12-18): cysr 1.1.23 핀(값 = 공개 릴리스 v1.1.23 SHA256SUMS.txt(그 파일 자신의 sha256 = 2a6370236001738c92827d9b26c27834df55f7c4f1fab4139329da7920780882) 줄과 바이트 일치) · 코드 변경 0 — 핀 값과 판번만(0.3.53 인증서 고침 그대로)
$CysVersion     = '1.1.23'
$CysDownloadDir = "https://github.com/oogisoogi/cys-ro/releases/download/v${CysVersion}/"
# ✅아래 세 값 = v1.1.6 재절단 드래프트 릴리스(2026-09-26 · 릴리스 id 396787705 · 대상 커밋 76d2b5e9) 의 자산에서 **실측으로 채웠다**(첫 절단 값(a8ab563b · 140837194 · 릴리스 id 396500235)을 대신한다).
#   출처 = 릴리스 SHA256SUMS.txt(그 파일 자신의 sha256 = ca54d259b460340f33541181b1711e0183e036dc6a1c3110771480c2496b4ff2 · 1157 B · 13행 · 재절단 드래프트 자산) · 크기·지문은 릴리스 API 자산 digest·SUMS 줄·인증 받기 실물 sha256 과 대조(3/3 일치).
#   (이전 기록 · 첫 절단 1.1.6) v1.1.6 드래프트 릴리스(2026-09-25 · 릴리스 id 396500235) 의 자산 실측(1.1.5 값(66343d9f · 140687576)을 대신했다).
#   (이전 기록) v1.1.5 드래프트 릴리스(2026-09-24 · 11차 절단 · 태그 커밋 526325bf) 의 자산 실측(11차 재핀 · 10차 값(9d695ec8)을 대신했다).
#   (이전 기록 · 1.1.5 출처) 릴리스 SHA256SUMS.txt(그 파일 자신의 sha256 = d424a3d72e8f5493bc8410129721c4507689007d0714259d57f02782ce02338c · 13행 · 2026-09-24 14:32 발행본 재측정 — 발행 뒤 알림 문구 정정으로 latest.json 줄 하나만 바뀌어 파일 지문이 드래프트 값 418a1b6e… → 발행 d9b61ee0… → 지금 값으로 옮겼다 · 설치 자산 줄 3개와 위 핀 값은 그대로) · 크기·지문은 릴리스 API 자산 digest·받은 실물과 대조(3/3 일치).
#   ⚠판을 올릴 때 이 세 값을 그대로 두면 받기가 반드시 실패한다 — 대조는 tests/win-pin-release.sh 가 릴리스를 때려서 진다.
# ⚠파일 이름 줄은 **선언 한 줄·뒤에 아무것도 없어야** 한다(tests/win-pin-release.sh 가 줄 끝까지 맞춰 읽는다).
#   `${CysVersion}` 를 그대로 두는 것이 정본이다 — 판을 올릴 때 이름이 함께 따라 오르고, 뮤턴트 M508 이 그 따라오름을 잰다.
#   지금 값은 풀면 cysr_1.1.6_x64-setup.exe = 릴리스 자산 이름과 글자 그대로 같다.
$CysWinFile     = "cysr_${CysVersion}_x64-setup.exe"
$CysWinBytes    = 153569228
$CysWinSha256   = 'd077af9f87a18d270ba8980b1a296f80e0a2de6095598e91c19e428178b1965f'   # 릴리스 v1.1.23 SHA256SUMS.txt 의 그 줄과 바이트 일치(tests/win-pin-release.sh 가 릴리스를 때려 다시 잰다)
$CysDownloadUrl = $CysDownloadDir + $CysWinFile

$LoginPollInterval = 2     # 초 — 승인 프로세스가 끝난 뒤 로그인을 다시 확인하는 간격
$LoginConfirmTries = 3     # 승인 프로세스가 끝난 뒤 몇 번 확인하고 곧바로 갈래를 정하는가(v0.3.17 · 예전 10분 폴링을 대신한다)
# 🔴★승인 대기 구간에는 **상한이 없었다**(2026-09-11 맥 Tart 실기 · 두 OS 같은 구조).
#   벤더의 `claude auth login` 이 코드 입력을 기다리며 **2시간 32분 동안 화면에 0바이트**를 찍고 섰다.
#   ⇒ 20분이면 이 기다림을 끝낸다(그 뒤는 이미 있는 J-LOGIN-01 회복 경로).
#   v0.3.17: 로그인은 새로 뜬 창에서 한다 — 기다리는 동안 이 설치 창에는 찍지 않고 경과는 창 제목에만 적는다.
$LoginSayInterval  = 60    # 초 — 기다리는 동안 설치 창 제목의 경과(분)를 고치는 간격
$LoginWaitTimeout  = 1200  # 초 (20분) — 승인 대기 자체의 상한 · 벽시계로 잰다 (그 뒤 질문 1분 + 확인 3회 ⇒ 최악 약 21분으로 닫힌다)
$LoginCheckpointSec  = 300 # 초 (5분) — 브라우저에 로그인 화면이 떴는지 한 번 묻는 자리
# 0.3.50(11-25 윈 실기): 사람은 로그인 창을 연 지 62초·123초 만에 설치를 다시 시작했다(진행 기록 관측)
#   — 첫 도움말이 5분에야 나와서다. ⇒ 그보다 앞에 한 번 더 말한다(5분 점검은 그대로 둔다).
$LoginEarlyCheckSec  = 90  # 초 — 첫 점검(주소 붙여넣기 + 「다시 실행하지 마십시오」) 자리 · $LoginCheckpointSec 보다 작아야 말한다
$LoginStatusEverySec = 30  # 초 — 로그인 창이 살아 있는 동안 확인 명령을 부르는 간격(로그인 파일은 5초마다 본다)
$LoginAskWaitSec     = 60  # 초 — 상한에 닿았을 때 숫자 하나를 기다리는 상한
$LoginStatusWaitMs   = 20000 # ms — 확인 명령 한 번의 상한(벤더 도구가 멈춰도 20분 상한이 살아 있게)
$LoginTickMs         = 2000  # ms — 로그인을 기다리는 한 바퀴(이 사이에 복사된 코드·설치 창에 붙여넣은 코드·로그인 파일을 본다)
$LoginProgressEverySec = 60  # 초 — 로그인 대기 하트비트(3/10 wait) 간격(계약 3절 · 0.3.50 에서 상수로 뺐다 — 흉내 시험이 짧게 잰다)
$LoginClipMaxSends   = 3     # 한 번 연 로그인에서 복사된 코드를 넣는 최대 횟수(같은 코드는 한 번만 · 서로 다른 코드만 센다)
$LoginTypedMaxSends  = 3     # 한 번 연 로그인에서 설치 창에 붙여넣은 코드를 넣는 최대 횟수
# 🔴로그인 카드(2026-09-14 워크숍 · 로그인 막힘 9건) — 승인을 두 번 누르거나 주소창 주소를 붙여넣어 코드가 무효가 됐다(사진 · 400).
#   「코드를 복사해 붙여넣으라」 한 줄로는 어느 코드·어느 단추인지 몰랐다 ⇒ 로그인 화면을 열기 전에 한 번.
# 🔴v0.3.17(2026-09-15): ①첫 줄 = 유료 구독 조건(사이트와 같은 말 · 무료 계정은 승인이 끝나지 않아 20분을 그대로 섰다)
#   ②붙여넣을 곳 = 새로 뜬 로그인 창 ③브라우저가 완료를 보이면 붙여넣지 않는다 ④브라우저가 안 열리면 그 창의 주소
#   ⑤「Ctrl-C 를 누르시면」 대신 「기다리셔도 됩니다」 — 기다리는 동안 이 창에 되풀이하지 않는다(화면이 밀리지 않게).
$LoginCardLines = @(
    '     Claude 유료 구독 계정(Pro 이상)이어야 합니다 — 무료 계정으로는 로그인 승인이 끝나지 않습니다.',
    '     로그인은 이렇게 해 주십시오 (3가지만):',
    '     1) 열려 있는 Claude 탭을 모두 닫고, 브라우저에서 「승인」은 한 번만 누르십시오 (두 번 누르면 앞 코드가 무효가 됩니다).',
    '     2) 「Authentication code」 화면이 뜨면 복사 단추로 코드를 복사만 하십시오 — 붙여넣지 않으셔도 이 설치 창이 몇 초 안에 알아서 넣습니다 (주소창의 주소는 안 됩니다).',
    '     3) 「코드를 로그인에 넣었습니다」가 안 나오면: 이 설치 창을 한 번 누르고 마우스 오른쪽 단추로 붙여넣은 뒤 Enter 를 누르십시오 — 5분 안에.',
    '     브라우저가 안 열리면: 이 설치 창에 보이는 https:// 주소를 복사해 브라우저 주소창에 붙여넣으십시오.',
    '     주소를 마우스로 긁을 수 없으면: 이 설치 창에서 Alt+Space → E → K 를 누른 뒤 주소를 끌어 선택하고 Enter 를 누르십시오(복사됩니다).',
    '     이 설치 창은 닫지 마시고, 설치를 다시 실행하지도 마십시오(다시 하면 로그인 화면이 처음부터 다시 열립니다). 기다리셔도 됩니다 — 20분 뒤 저절로 다음 안내가 나옵니다.'
)
# 로그인이 끝내 안 됐을 때 사람이 스스로 푸는 길(윈도우 · 2026-09-15 샌드박스에서 이 길로 로그인이 됐다)
$LoginSelfFixLines = @(
    '     스스로 푸는 법: 새 PowerShell 창을 열고 claude 를 입력해 Enter 를 누른 뒤, 그 창에서 로그인을 끝내 주십시오.',
    '     로그인이 끝나면 그 창은 닫으셔도 됩니다. 그다음 아래 「다시 하시는 법」대로 다시 실행하시면 로그인은 건너뛰고 이어서 갑니다.'
)

# 설치기를 기다리는 한도. 한도가 없으면 백신 경고 창 같은 것이 떠 있는 동안 영원히 서 있게 된다.
$InstallWaitMs    = 300000   # 조용한 설치 (5분)
$InstallGuiWaitMs = 900000   # 설치 창을 띄웠을 때 (15분 · 사람이 누르는 시간)
# 🔴2026-09-09 실사용자 3호 실기 — 클로드 설치기가 백신 창에 붙들려 **아무 말 없이** 멈췄다.
#   그 자리에는 상한도 안내도 없었다(설치기를 부르고 그냥 기다렸다). 사람은 화면이 멈춘 것만 보고,
#   정작 눌러야 할 창은 다른 곳에 떠 있었다. ⇒ 기다리는 동안 말을 하고, 끝이 있는 기다림으로 바꾼다.
$ClaudeInstallWaitMs  = 600000   # 클로드 설치 상한 (10분 · 넘으면 조용히 다음으로 가지 않는다)
$InstallNoteEverySec  = 30       # 기다리는 동안 몇 초마다 한 줄을 적는가
# 🔴2026-09-14 워크숍 — 한 기기에서 공식 설치기가 30분 동안 3회 모두 10분 상한에 닿아 끝내 설치하지 못했다.
#   ⇒ 같은 자리(J-AV-01)에서 이미 막혔던 컴퓨터는 상한을 5분으로 줄이고, 상한에 닿으면 멈추기 전에 같은 공식 파일을 직접 받아 끝까지 간다.
$ClaudeInstallRetryWaitMs  = 300000   # 같은 자리에서 다시 막힌 실행의 상한 (5분)
$ClaudeDirectBaseUrl       = 'https://downloads.claude.ai/claude-code-releases'   # 공식 설치기(install.ps1)가 받는 자리 그대로
$ClaudeDirectInstallWaitMs = 180000   # 받은 파일로 공식 설치(install 하위명령)를 한 번 더 해 볼 때의 상한 (3분)
$ClaudeVersionWaitMs       = 90000    # 제자리에 둔 파일이 판본을 답하기까지의 상한
$ClaudeDirectDownloadWaitMs = 900000  # 직접 받기(자식 PowerShell) 한 번의 상한 (15분 · 받는 동안 1분 판정이 돌게 고리의 시계로 잰다)
# 0.3.38 백신 보류 1분 판정(2026-09-30 노트북) — 받는 파일이 이만큼 안 늘고 진행 전송도 연달아 실패하면 백신이 붙든 것으로 보고,
#   붙든 파일을 지우고 한 번 다시 받는다(백신 확인 창이 다시 뜬다 · 누르는 것은 사람 · 백신 설정을 바꾸는 코드는 없다).
$AvHoldJudgeMs     = 60000
$ClaudeVendorDlDir = Join-Path $env:USERPROFILE '.claude\downloads'   # 공식 설치기(install.ps1)가 파일을 받아 두는 자리(원문의 DOWNLOAD_DIR)
# 백신 「예외(허용)」 안내에 싣는 폴더 = 설치 중 claude 파일이 떨어지는 자리만, 폴더마다 가장 좁게(상위·사용자 폴더 전체·임시 폴더 금지)
#   ① 공식 설치기가 받아 두는 자리 ② 공식 설치(install)가 풀어 두는 자리 ③ 우리 직접 받기가 받아 두는 자리 — 근거 줄 = 설계 DESIGN-defect-0930 의 폴더 표.
$AvExceptDirs      = @($ClaudeVendorDlDir, (Join-Path $env:USERPROFILE '.local\bin'), $DlDir)
# 떠 있는 창 제목 가운데 백신 창으로 보이는 것(읽기만 · 짐작이다 — 틀릴 수 있다)
$AvWindowPattern = '\bV3\b|AhnLab|안랩|알약|ALYac|이스트시큐리티|ESTsecurity|Avast|\bAVG\b|Norton|McAfee|Kaspersky|카스퍼스키|Bitdefender|\bESET\b|Defender|백신|보안 알림|실행 알림|분석 요청'
# ── 멈추지 않는 설치기 (2026-09-09) ───────────────────────────────
#   못 나가는 단계에서 침묵하거나 즉시 실패하지 않는다. 원인을 갈라 말하고, 기다리고, 이어간다.
$NetWaitTimeoutSec   = 1800      # 30분 — 이 한 줄이 기다림의 상한이다
$NetWaitIntervalSec  = 30        # 다시 해 보는 간격이자 화면에 한 줄 적는 간격
$HelpCodeUrl         = 'https://jarvis.godmeyou.kr/help/'
# 우리 자리(배포 한 줄이 가리키는 곳). 새 바깥 주소가 아니라 이미 쓰던 우리 주소를 상수로 올린 것이다 —
# 연결이 끊겼을 때 「우리 쪽인가 바깥인가」를 가르려면 우리 주소를 물어볼 수 있어야 한다.
$JarvisSiteUrl       = 'https://jarvis.godmeyou.kr/install/'

$Mode = if ($DetectOnly) { 'detect' } elseif ($DryRun) { 'dry' } else { 'full' }

# 바깥 프로그램이 우리말로 낸 글자가 깨져 보이지 않게 한다.
# 깨지면 보기 흉한 데서 끝나지 않는다 — 막힌 자리의 오류 문구를 읽을 수 없게 된다.
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }
# 위 한 줄은 「우리가 화면에 쓰는 글자」만 정한다. 바깥 프로그램이 낸 글자를 우리가 받아
# 기록 파일로 옮길 때 쓰는 것은 이쪽이다. 한쪽만 맞추면 화면은 멀쩡한데 기록만 깨진다.
$OutputEncoding = [System.Text.Encoding]::UTF8


# 백신이 PowerShell 자체를 종료시키면 이 스크립트는 한마디도 남기지 못하고 사라진다(2026-09-05 실측).
# 그때 유일하게 남는 것이 기록 파일의 마지막 줄이다 — 그래서 이번 실행이 한 줄이라도 적기 전에 떠 둔다.
$script:PrevTail = ''
$script:PrevDoneAt = $null   # 지난 실행이 「설치가 끝났습니다」로 끝났으면 그 줄의 시각(표지 파일이 없는 옛 판 완료 기록 · installer-0326 C1)
$script:PrevRunState = ''   # 지난 실행이 어디까지 갔나 — '' 모름 · closed 끝맺음까지 · wait 원격 해결 대기 중 · answer 처방을 받은 뒤 · ended 원격 해결이 스스로 끝남
if (Test-Path $LogFile) {
    # 기록은 UTF-8 로 쓴다(Write-Log · v0.3.18) — 같은 글자표로 읽는다
    $prevLines = @(Get-Content $LogFile -ErrorAction SilentlyContinue -Encoding UTF8 | Where-Object { $_ -ne '' })
    if ($prevLines.Count -gt 0) {
        $script:PrevTail = $prevLines[-1]
        # 🔴2026-09-14 워크숍 — 처방을 받고 창을 닫은 실행에도 「창이 갑자기 닫혔다(J-AV-03)」가 붙었고, 처방 500자가 첫 화면을 덮었다.
        #   ⇒ 마지막 실행(마지막 머리글 줄 뒤)이 어디까지 갔는지 본다. 뒤에 적힌 줄이 앞의 것을 이긴다.
        $from = 0
        for ($i = $prevLines.Count - 1; $i -ge 0; $i--) { if ($prevLines[$i] -match '=== 자비스 설치 도우미 ') { $from = $i; break } }
        for ($i = $from; $i -lt $prevLines.Count; $i++) {
            $ln = $prevLines[$i]
            if ($ln -match '^\S+\s+다음에 할 일: ') { $script:PrevRunState = 'closed' }
            elseif ($ln -match '^\S+\s+remote help: report [A-Z2-9]{8}') { $script:PrevRunState = 'wait' }
            elseif ($ln -match '^\S+\s+처방(\(조치 [0-9]+\))?: ') { $script:PrevRunState = 'answer' }
            elseif ($ln -match '^\S+\s+(원격 해결 시간\([0-9]+분\)이 끝나 멈춥니다|원격 해결이 끝났습니다)') { $script:PrevRunState = 'ended' }
            # 성공 끝맺음 줄(Set-FleetFinished 문구) — 마지막 실행 안에 있을 때만 그 시각을 쥔다
            if ($ln -match '^(\S+)\s+다음에 할 일: 없습니다 — 설치가 끝났습니다') {
                try { $script:PrevDoneAt = [datetimeoffset]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture) } catch { $script:PrevDoneAt = $null }
            }
        }
    }
}

function Write-Log($msg) {
    $ts = Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz'
    # 🔴v0.3.18 — 글자표를 박아 적는다. Add-Content 의 기본 글자표는 Windows PowerShell 5.1 에서 시스템 ANSI(한국어 윈도우 = CP949)라
    #   UTF-8 로 읽는 자리(첨부 전송 · 사람이 연 편집기)에서 「→」가 「��」로 깨졌다(2026-09-15 윈 실기 bootstrap.log · 두 바이트 = 두 글자).
    #   ⇒ BOM 없는 UTF-8 로 덧붙이고, 이 파일을 읽는 두 자리(지난 실행 꼬리 · 원격 해결 보고)도 UTF-8 로 읽는다.
    #   ⚠앞 판이 ANSI 로 적어 둔 기록은 첫 실행 한 번만 한글 줄이 깨져 읽힌다(지난 실행 상태를 「모름」으로 본다).
    #   줄 끝은 Add-Content 와 같게 운영체제의 줄바꿈이다(윈도우 CRLF) — 이 파일을 읽는 흉내·도구의 줄 모양을 바꾸지 않는다.
    try { [System.IO.File]::AppendAllText($LogFile, "$ts $msg" + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding $false)) } catch { }
}
# 적은 것이 꼭 남아야 하는 한 줄(되돌리기용 원래 값 등) — Write-Log 와 같은 모양으로 적되, 못 적었으면 $false 를 돌려준다(부르는 쪽이 멈춘다).
function Write-LogChecked($msg) {
    $ts = Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz'
    try { [System.IO.File]::AppendAllText($LogFile, "$ts $msg" + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding $false)); return $true } catch { return $false }
}
# Write-Output 을 쓰면 안 된다 — PowerShell 함수는 출력 스트림에 나간 것 전부가 반환값이라
#   `$rc = Step-InstallClaude` 가 종료 코드가 아니라 「안내문 여러 줄 + 0」 배열을 받는다.
#   안 찍힌 것이 아니다 — 클로드 TUI 가 화면을 새로 그리면서 덮은 것이다(로그에는 남아 있다).
#   ⇒ 「한 줄씩 더 찍자」는 처방이 안 듣는다. 같은 화면에 찍으면 같이 지워진다.
#   대신 지나온 단계를 보고서에 적는다 — 보고서는 자비스가 읽어 사람에게 다시 보여 준다.
$script:StepLog = New-Object System.Collections.ArrayList
function Say($msg) {
    Write-Host $msg
    Write-Log $msg
    # 단계 수는 늘어난다(4 → 9 → 10). 숫자를 박아 두면 늘어난 순간 이 기록이 조용히 빈다.
    if ($msg -match '^\[\d+/\d+\]') { [void]$script:StepLog.Add($msg) }
    # ⓕ③ v0.3.20 — 창에 오류 글이 뜨면 그 자리에서 찍는다(이유 × 단계마다 한 번 · fail-open).
    #   ⚠$script:CaptureReady 를 보는 까닭: 이 함수는 파일 위쪽(196줄)인데 캡처 블록은 아래쪽에서 값을 잡는다.
    #     그 전에 Say 가 불리면 아직 없는 변수를 보게 된다 — 그래서 **다 읽힌 뒤에만** 이 줄이 산다.
    #   ⚠$script:CaptureInSay 를 보는 까닭: 증거를 보내는 쪽이 다시 Say 를 부르면 끝없이 돈다.
    if ($script:CaptureReady -and (-not $script:CaptureInSay) -and ([string]$msg -imatch $CaptureErrorTextPattern)) {
        $script:CaptureInSay = $true
        try { Send-CaptureEvidence 'error-text' ([string]$msg) } finally { $script:CaptureInSay = $false }
    }
}

#   `Set-Content -Encoding UTF8` 은 Windows PowerShell 5.1 에서 BOM 을 붙인다. 우리가 쓰는 `.claude.json` 을
#   같은 실행 안에서 폴더 신뢰 질문이 그대로 떴다 · 맥 실물 `.claude.json` 선두 3바이트 = `7b 0a 20` = BOM 없음).
#   같은 함수가 이 파일 자신에게는 반대로 작동한다 — `.ps1` 은 BOM 이 있어야 5.1 이 한글을 안 깨뜨린다(위 헤더).
# 살펴보기만 하는 호출은 데몬을 깨우지 않는다.
# 데몬이 꺼져 있으면 cys 호출이 디스크에 있는 실행 파일로 데몬을 그 자리에서 켜는데,
# 설치 직후나 파일이 반쯤 풀린 상태에서 그러면 서로 다른 판본의 데몬이 겹칠 수 있다.
# 바깥 프로그램을 부르고 그 출력을 화면과 기록 파일 양쪽에 남긴다.
# 화면은 덮이고 지워지지만 파일은 남는다. 실패한 명령의 출력일수록 남겨야 한다.
# 출력을 그대로 흘리지 않고 Say 로만 내보낸다 — 흘리면 그것이 함수의 반환값에 섞인다.
function Invoke-Logged($what, $cmd, $cmdArgs) {
    $out = & $cmd @cmdArgs 2>&1
    $code = $LASTEXITCODE
    foreach ($ln in $out) { Say "       $ln" }
    Write-Log "[$what] rc=$code"
    return $code
}

# ── 자동 시작 등록을 「말」이 아니라 「자리」로 잰다 (6차 검토 · 2026-09-10) ────────────
# 🔴실기에서 화면이 스스로 모순됐다: 팩이 「작업 스케줄러 등록 완료(ONLOGON + RestartOnFailure)」를
#   찍은 **바로 다음 줄에** 설치기가 「자동으로 켜지도록 등록하지는 못했습니다」를 찍었다.
#   그리고 재부팅 실측 = cys 는 저절로 켜지지 않았다(쓰시는 분이 손으로 여셨다).
#   ⇒ 두 줄 다 **추정**이었다. 팩은 자기가 부른 명령의 종료값을 말했고, 설치기는 「데몬이 안 답한다」를
#     「등록 실패」로 옮겨 적었다. ★둘 다 등록된 자리를 직접 본 적이 없다.
#   ⇒ 여기서 **작업 그 자체를 묻는다.** 이 함수의 답만이 등록 여부의 사실이다.
#   ⚠「등록됨」과 「다음 로그온에 실제로 뜬다」는 다른 명제다 — 우리는 앞의 것만 말한다(뒤는 실기 몫).
function Get-CysAutoStartState {
    param([string]$CysCli = '')
    # 🔴🔴돌려주는 값은 **다섯**이다 — 'yes' · 'off' · 'other' · 'no' · 'unknown'.
    #   ⑴앞 판(1차 검토)은 $true/$false 둘뿐이라 **「모른다」를 「없다」로 바꿔** 말했다.
    #   ⑵그 다음 판(2차 검토 지적)은 XML 을 **글자로** 봤다 — `<Command>` 안에 `cysd` 라는 조각만 있으면
    #     'yes' 였다. 달력 trigger 로 `C:\Other\cysd.exe` 를 도는 남의 작업도 「다음 로그온부터
    #     저절로 켜집니다」가 됐다. ⇒ 재부팅해도 안 켜지는데 등록 완료라고 안내한다.
    #   ⇒ **구조로 읽는다.** 'yes' 는 세 가지가 **모두** 참일 때만이다:
    #     ①실행 파일이 **우리가 깐 그 자리의 cysd.exe** 다(경로 비교 · 이름 조각이 아니다)
    #     ②**지금 이 사용자**의 **로그온 trigger** 가 있고 그것이 켜져 있다
    #     ③작업 자체가 켜져 있다
    #   ⚠XML 을 못 읽거나 어느 하나를 확인할 수 없으면 **'unknown'** 이다 — 모르는 것은 모른다고 한다.
    $xml = ''
    $rc = 1
    try {
        $xml = (& schtasks /Query /TN cysd /XML 2>&1) -join "`n"
        $rc = $LASTEXITCODE
    } catch {
        return 'unknown'
    }
    if ($rc -ne 0) {
        # 「그런 작업이 없다」와 「물어보지 못했다」는 다른 답이다. 섞으면 위 사고가 되풀이된다.
        if ($xml -match '찾을 수 없|cannot find|does not exist|ERROR: The system cannot find') { return 'no' }
        return 'unknown'
    }
    $doc = $null
    try {
        $body = $xml.Substring($xml.IndexOf('<'))   # schtasks 는 앞에 BOM·빈 줄을 붙이기도 한다
        $doc = [xml]$body
    } catch { return 'unknown' }
    if ($null -eq $doc -or $null -eq $doc.Task) { return 'unknown' }

    # ① 실행 파일 — 우리가 깐 **그 자리**의 cysd.exe 여야 한다.
    #   0.3.38(윈 결함 묶음 ⓒ): 기대 경로 = 실제 본체 폴더(Test-CysBody = 파일로 찾은 설치 자리) · 부르는 길이 전체 경로면 그 폴더.
    #   앞 판은 %LOCALAPPDATA%\cys · Programs\cys 를 늘 우리 것으로 보아, 새 판이 다른 자리에 깔린 뒤에도 옛 폴더의 옛 cysd 를 가리키는
    #   작업을 「등록됨」으로 셌다 → 다시 등록하지 않아 다음 로그온에 옛 데몬이 떴다.
    #   0.3.38: [6/10] 이 이번 실행에서 확정한 본체 폴더(설치한 /D 자리 또는 건너뛴 자리)가 있으면 **그 폴더 하나만** 본다 —
    #   설치와 자동 시작이 같은 값을 쓴다(등록 목록을 다시 읽으면 옛 항목이 먼저 잡혀 옛 cysd 를 우리 것으로 셀 수 있다).
    $wantList = @()
    if ($script:CysBodyDir) {
        $wantList += (Join-Path $script:CysBodyDir 'cysd.exe')
    } else {
        try { $bb = Test-CysBody; if ($bb.Body -and $bb.Path) { $wantList += (Join-Path $bb.Path 'cysd.exe') } } catch { }
        if ($CysCli -and (Split-Path $CysCli -Parent)) {
            try { $wantList += (Join-Path (Split-Path $CysCli -Parent) 'cysd.exe') } catch { }
        }
    }
    $cmds = @()
    try { foreach ($a in @($doc.Task.Actions.Exec)) { if ($a -and $a.Command) { $cmds += [string]$a.Command } } } catch { return 'unknown' }
    if ($cmds.Count -eq 0) { return 'other' }
    $mine = $false
    foreach ($c in $cmds) {
        $c2 = $c.Trim().Trim('"')
        try { $c2 = [System.IO.Path]::GetFullPath($c2) } catch { }
        foreach ($w in $wantList) {
            $w2 = $w
            try { $w2 = [System.IO.Path]::GetFullPath($w) } catch { }
            if ($c2 -and $w2 -and ($c2 -eq $w2)) { $mine = $true }
        }
    }
    if (-not $mine) { return 'other' }

    # ③ 작업 자체가 켜져 있는가
    try {
        if ($doc.Task.Settings -and ($doc.Task.Settings.Enabled -eq 'false')) { return 'off' }
    } catch { return 'unknown' }

    # ② 지금 이 사용자의 로그온 trigger 가 있고 켜져 있는가
    $logon = $null
    try { $logon = @($doc.Task.Triggers.LogonTrigger) } catch { return 'unknown' }
    if ($null -eq $logon -or $logon.Count -eq 0 -or $null -eq $logon[0]) { return 'off' }
    # 🔴🔴**사람을 이름으로 견주지 않는다 — SID 로 견준다**(3차 검토 ⑤ 확정 2026-09-10).
    #   앞 판은 세 가지를 이름으로 비교했고 **양쪽으로 틀렸다**:
    #     ⑴`\<이름>` 접미사만 같아도 통과 ⇒ 지금 계정이 `ACME\alice` 인데 trigger 가 `OTHER\alice`
    #       여도 「다음 로그온부터 저절로 켜집니다」였다. **도메인이 다르면 다른 사람이다.**
    #     ⑵작업 스케줄러의 `UserId` 는 **사용자명일 수도 SID 일 수도 있다**(Microsoft 문서 명시).
    #       SID 로 적힌 정상적인 내 작업이 이름 비교에서 안 맞아 `off` 로 오판됐다.
    #   ⇒ **두 형태를 한 축(SID)으로 모아** 견준다: `S-1-…` 이면 그대로, 이름이면 `NTAccount→SID` 변환.
    #   ⚠변환을 못 하면(도메인에 못 닿는 등) **모른다고 한다** — 「아니다」로 단정하지 않는다.
    $mySid = ''
    try { $mySid = [string][System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value } catch { $mySid = '' }
    if (-not $mySid) { return 'unknown' }
    $ok = $false
    $unresolved = $false
    foreach ($t in $logon) {
        if ($null -eq $t) { continue }
        if ($t.Enabled -eq 'false') { continue }
        $uid = ''
        try { $uid = ([string]$t.UserId).Trim() } catch { $uid = '' }
        # UserId 가 없으면 「누가 로그온하든」이라는 뜻이다 — 우리도 거기 포함된다.
        if (-not $uid) { $ok = $true; continue }
        $sid = ''
        if ($uid -match '^S-1-') {
            $sid = $uid
        } else {
            try {
                $sid = [string](New-Object System.Security.Principal.NTAccount($uid)).Translate([System.Security.Principal.SecurityIdentifier]).Value
            } catch { $sid = ''; $unresolved = $true }
        }
        if ($sid -and ($sid -eq $mySid)) { $ok = $true }
    }
    if (-not $ok) {
        # 「내 것이 아니다」와 「누구 것인지 못 알아봤다」는 다른 답이다. 섞으면 또 거짓 단정이 된다.
        if ($unresolved) { return 'unknown' }
        return 'off'
    }
    return 'yes'
}
# 사람에게 할 말은 한 자리에서만 만든다 — 상태가 다섯인데 문장이 자리마다 갈리면 또 모순이 난다.
function Get-AutoStartWords($state) {
    switch ($state) {
        'yes'   { return '자동 시작 등록됨 (작업 이름 cysd · 다음 로그온부터 저절로 켜집니다).' }
        'off'   { return '자동 시작 작업은 있는데 꺼져 있습니다 — 컴퓨터를 켜실 때 cysr 을 한 번 열어 주십시오.' }
        'other' { return 'cysd 라는 이름의 작업이 있지만 우리 것이 아닙니다 — 자동 시작은 등록되지 않았습니다.' }
        'no'    { return '자동으로 켜지도록 등록되지 않았습니다(까닭은 이 화면만으로는 갈리지 않습니다).' }
        default { return '자동 시작 등록 여부를 확인하지 못했습니다(이 컴퓨터의 정책이 조회를 막았을 수 있습니다).' }
    }
}

function Invoke-CysProbe {
    param([string]$Cli, [string[]]$CysArgs)
    $prev = $env:CYS_NO_AUTOSTART
    $env:CYS_NO_AUTOSTART = '1'
    try { return (& $Cli @CysArgs 2>&1) } finally { $env:CYS_NO_AUTOSTART = $prev }
}

function Write-TextNoBom($path, $text) {
    #   `$env:JARVIS_HOME` 이 상대 경로로 주어진 경우) ⇒ 상대 경로가 오면 엉뚱한 자리에 쓰거나 유실된다.
    #   `WriteAllText` 는 PowerShell 위치를 모른다 — 넘기기 전에 절대 경로로 푼다.
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path)
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($full, $text, $enc)
}

# 남의 설정 파일(~\.claude.json · ~\.claude\settings.json)은 제자리에 쓰지 않는다 — 옆에 다 쓴 뒤 바꿔 끼운다(review-fix-jarvis-1115 · c0-input-3).
#   WriteAllText 는 파일을 먼저 비우고 쓴다 ⇒ 쓰는 도중 실패(디스크 가득 · 백신 차단)하면 참가자의 설정이 잘린 채 남았다.
#   바꿔 끼우기 전에 실패하면 원래 파일은 한 바이트도 바뀌지 않는다 · 임시 파일은 지우고 같은 예외를 다시 던진다(부르는 쪽 catch 그대로).
#   🔴임시 이름은 실행마다 다르고 **새로 만들기만** 한다(검증 F9) — 고정 이름(.jarvis-tmp)은 그 자리에 미리 놓인 링크를 따라
#     링크가 가리키는 파일을 새 설정 글로 덮었다. CreateNew 는 그 이름에 무엇이든(링크 포함) 이미 있으면 실패한다.
function New-TextFileExclusive($path, $text) {
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes([string]$text)
    $fs = New-Object System.IO.FileStream($path, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    try { $fs.Write($bytes, 0, $bytes.Length); $fs.Flush() } finally { $fs.Dispose() }
}
# 바꿔 끼우기 한 번(시험이 이 함수만 바꿔 끼워 실패 갈래를 만든다)
function Invoke-FileSwap($Tmp, $Full) {
    # ⚠백업 이름 자리는 진짜 null([NullString]::Value) — $null 은 빈 글로 바뀌어 Replace 가 던진다(help-attempts.json 과 같은 함정)
    if ([System.IO.File]::Exists($Full)) { [System.IO.File]::Replace($Tmp, $Full, [NullString]::Value) } else { [System.IO.File]::Move($Tmp, $Full) }
}
function Write-TextNoBomAtomic($path, $text) {
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path)
    $tmp = $full + '.jarvis-tmp-' + [guid]::NewGuid().ToString('N')
    $written = $false
    try {
        New-TextFileExclusive $tmp $text
        $written = $true   # 임시 파일을 끝까지 다 썼다 — 이 뒤의 실패만 「바꿔 끼우기 실패」다
        Invoke-FileSwap $tmp $full
    } catch {
        # 🔴원래 자리가 비었는데 새 내용이 임시 이름에만 있으면 지우지 않고 원래 자리로 옮긴다(검증 F2 · ReplaceFile 오류
        #   1176 = 원래 파일은 이미 없고 새 내용은 임시 이름에만 · 1177 = 원래 파일은 다른 이름으로 숨음). 지우면 설정 자리가 빈다.
        #   옮겨 살렸으면 던지지 않는다 — 부르는 쪽의 되읽기 확인(→ 실패면 사본 복원)이 그대로 판정한다.
        #   ⚠**임시 파일을 끝까지 쓴 뒤의 실패에서만**($written · 2차 검증 N1) — 쓰기 도중 실패한 반쪽 글을 원래 자리(원래 파일이 없던
        #   새 컴퓨터의 settings.json·.claude.json)로 옮기면 깨진 설정이 「성공」으로 남는다 ⇒ 그때는 지우고 던진다(앞 판과 같은 깨끗한 실패).
        if ($written -and -not [System.IO.File]::Exists($full) -and [System.IO.File]::Exists($tmp)) {
            try { [System.IO.File]::Move($tmp, $full); Write-Log ('atomic-write: 바꿔 끼우기 실패 뒤 임시 파일을 원래 자리로 옮김 - ' + (Redact $full)); return }
            catch { Write-Log ('atomic-write: 원래 자리가 비었고 옮기기도 실패 — 새 내용은 ' + (Redact $tmp) + ' 에 남김'); throw }
        }
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        throw
    }
}

# 사람 손 계수 — 「개입 목록」을 기억이 아니라 로그에서 만든다(맥판과 같은 축).
$script:HumanHands = 0
function Human($who, $what) {
    $script:HumanHands++
    # 🔴「강제」를 뺀다(1차 검토 BLOCK ③ 확정 2026-09-10). 이 칸의 뜻은 「누가 이 손을 시키는가」이지
    #   「우리가 사람을 강제한다」가 아니다. 앞 판은 자리마다 문구를 순화해 놓고 **이 공통 래퍼가
    #   여전히 「강제: 자비스」를 인쇄**해서, 화면에는 순화가 하나도 나타나지 않았다.
    #   ★자리마다 고치고 공통 자리를 안 고치면 아무것도 안 고친 것이다.
    Say "[사람 손 #$($script:HumanHands) · 시킨 쪽: $who] $what"
}

# 지난 실행이 끝을 알리지 않고 사라졌으면 그 사실과 마지막 줄을 사람에게 보여 준다.
# ⛔진단만 한다 — 백신을 피하거나 끄거나 예외로 등록하지 않는다(이 파일 아래 「우회하지 않는다」 참조).
function Show-PrevRunNote {
    if (-not $script:PrevTail) { return }
    if ($script:PrevTail -match '\[9/9\]|끝냅니다') { return }
    # 끝맺음까지 간 실행 · 원격 해결이 스스로 끝난 실행 = 「갑자기 닫힘」이 아니다(끝맺음이 이미 다음에 할 일을 알렸다)
    if (($script:PrevRunState -eq 'closed') -or ($script:PrevRunState -eq 'ended')) { Write-Log ('prevrun ' + $script:PrevRunState + ' - no J-AV-03'); return }
    # 원격 해결을 기다리던 중에 닫힌 창 = 사람이 처방을 보고 새로 실행한 것이다 — J-AV-03 을 붙이지 않고 한 줄로 알린다
    if (($script:PrevRunState -eq 'answer') -or ($script:PrevRunState -eq 'wait')) {
        if ($script:PrevRunState -eq 'answer') { Say '지난번 실행 기록: (운영팀 처방을 받은 뒤 창이 닫혔습니다)' }
        else { Say '지난번 실행 기록: (원격 해결을 기다리던 중에 창이 닫혔습니다)' }
        Write-Log ('prevrun ' + $script:PrevRunState + ' - no J-AV-03')
        Say '     이어서 진행합니다 — 이미 끝난 단계는 다시 하지 않습니다.'
        return
    }
    Say '지난번 실행이 끝을 알리지 않고 멈춘 자리가 있습니다. 그때 마지막으로 적힌 줄입니다:'
    # 🔴Write-JCode 를 쓰지 않는다(2026-09-14 도움 채널 3건) — $script:JCode 에 넣으면 이번 실행이 다른 까닭으로 끝나도
    #   끝맺음 보고에 이 코드가 실려 「백신이 창을 닫았다」는 엉뚱한 안내가 나갔다. 지난 실행 표시는 별도 칸이다.
    $script:PrevRunCode = 'J-AV-03'
    Say '     지난 실행의 진단 코드: J-AV-03 — 지난 실행이 끝을 알리지 않고 멈췄습니다(창이 갑자기 닫혔을 수 있습니다)'
    Say ('     이 코드로 찾아보실 수 있습니다: ' + $HelpCodeUrl + 'J-AV-03')
    Write-Log 'prevrun J-AV-03'
    # 마지막 줄이 길면 새 실행의 첫 화면이 덮인다(2026-09-14 · 처방 500자가 통째로 찍혔다) — 120자에서 자른다
    $tail = [string]$script:PrevTail
    if ($tail.Length -gt 120) { $tail = $tail.Substring(0, 120) + '…' }
    Say "       $tail"
    Say '     창이 갑자기 닫힌 것이었다면 백신이 PowerShell 을 종료한 것일 수 있습니다.'
    Say '     이어서 진행합니다 — 이미 끝난 단계는 다시 하지 않습니다.'
}

# ── 진단 코드 (J-<축>-<두 자리>) ──────────────────────────────────
# ★같은 문자열이 세 자리에 남아야 한다 — 화면 · 환경 보고 · 기록 파일.
#   자리마다 다른 이름을 쓰면 그 셋을 맞춰 보는 일이 사람 몫이 된다.
$script:JCode = ''
$script:NextStep = ''
$script:PrevRunCode = ''    # 지난 실행 표시(Show-PrevRunNote) — 이번 실행의 코드와 섞지 않는다
function Write-JCode($code, $desc) {
    $script:JCode = $code
    Say ("     진단 코드: " + $code + " — " + $desc)
    Say ("     이 코드로 찾아보실 수 있습니다: " + $HelpCodeUrl + $code)
    Write-Log ("jcode " + $code + " " + $desc)
    Send-Progress (Get-CurrentStep) 'fail' $null $code $null   # 막힌 자리를 자동으로 알린다(fail-open)
    Send-EvidenceOnce 'fail'   # v0.3.18 — 실패 증거(설치 창 끝부분 · 마스킹 뒤)
}

# ── 안전 연결 신뢰 실패 가르기 · Let's Encrypt 뿌리 인증서 넣기 (0.3.53 · 도움 K3JSZXRF·73K4PQZN 2026-12-16) ──
# 🔴실사례(사무실 윈도우 10 19041 · 표준 계정): claude.ai 와 github 파일 서버(release-assets.githubusercontent.com) 두 곳만
#   「트러스트 관계를 설정할 수 없습니다」였고, github.com(Sectigo)·downloads.claude.ai·우리 서버(Google→GlobalSign)는 정상이었다.
#   실패한 두 곳은 모두 Let's Encrypt 사슬(맨 위 = ISRG Root X1)이다 — 그 기기 인증서 저장소에 ISRG Root X1 이 없는 모양이다.
#   앞 판은 이것을 [5/10] 에서 「바깥 서버가 응답하지 않아서」라 부르며 30분을 기다렸다(기다려도 풀리지 않는 원인이다).
# ⛔인증서 검사를 끄거나 건너뛰는 길은 없다 — 아래 확인 콜백은 OS 판정을 기록만 하고 그대로 돌려준다.
# ⛔넣는 것은 ISRG Root X1 하나 · 지문 고정 · 이 사용자 저장소(CurrentUser\Root)만 · 윈도우 보안 경고 창은 사람이 누른다.
#   넣지 않는 때 = 서버가 보낸 사슬이 **암호로** 이 X1 에 닿지 않음(가운데서 바꿔치기 · 발급자 글자는 위조할 수 있어 판정에 쓰지 않는다 — 교차 검토 1차 BLOCK)
#   · 이미 믿는 저장소에 있음 · 믿지 않음 목록에 있음 · 사용자 루트를 정책이 막음 · 저장소·정책을 읽지 못함(모름 = 넣지 않음).
$IsrgX1Thumb  = 'CABD2A79A1076A31F21D253635CB039D4329A5E8'
$IsrgX1Sha256 = '96bcec06264976f37460779acf28c5a7cfe8a3c0aae11a8ffcee05c0bddf08c6'
# 받는 곳 1 = 마이크로소프트 루트 자동 갱신이 쓰는 공식 자리(같은 파일) · 못 받으면 아래 같은 바이트(1391 B)를 쓴다.
#   대조 2026-12-16(맥): ctldl 파일 = letsencrypt.org/certs/isrgrootx1.der = macOS 시스템 루트 — sha256 셋 다 위 값.
$IsrgX1Url    = 'http://ctldl.windowsupdate.com/msdownload/update/v3/static/trustedr/en/CABD2A79A1076A31F21D253635CB039D4329A5E8.crt'
$IsrgX1B64    = 'MIIFazCCA1OgAwIBAgIRAIIQz7DSQONZRGPgu2OCiwAwDQYJKoZIhvcNAQELBQAwTzELMAkGA1UEBhMCVVMxKTAnBgNVBAoTIEludGVybmV0IFNlY3VyaXR5IFJlc2VhcmNoIEdyb3VwMRUwEwYDVQQDEwxJU1JHIFJvb3QgWDEwHhcNMTUwNjA0MTEwNDM4WhcNMzUwNjA0MTEwNDM4WjBPMQswCQYDVQQGEwJVUzEpMCcGA1UEChMgSW50ZXJuZXQgU2VjdXJpdHkgUmVzZWFyY2ggR3JvdXAxFTATBgNVBAMTDElTUkcgUm9vdCBYMTCCAiIwDQYJKoZIhvcNAQEBBQADggIPADCCAgoCggIBAK3oJHP0FDfzm54rVygch77ct984kIxuPOZXoHj3dcKi/vVqbvYATyjb3miGbESTtrFj/RQSa78f0uoxmyF+0TM8ukj13Xnfs7j/EvEhmkvBioZxaUpmZmyPfjxwv60pIgbz5MDmgK7iS4+3mX6UA5/TR5d8mUgjU+g4rk8Kb4Mu0UlXjIB0ttov0DiNewNwIRt18jA8+o+u3dpjq+sWT8KOEUt+zwvo/7V3LvSye0rgTBIlDHCNAymg4VMk7BPZ7hm/ELNKjD+Jo2FR3qyHB5T0Y3HsLuJvW5iB4YlcNHlsdu87kGJ55tukmi8mxdAQ4Q7e2RCOFvu396j3x+UCB5iPNgiV5+I3lg02dZ77DnKxHZu8A/lJBdiB3QW0KtZB6awBdpUKD9jf1b0SHzUvKBds0pjBqAlkd25HN7rOrFleaJ1/ctaJxQZBKT5ZPt0m9STJEadao0xAH0ahmbWnOlFuhjuefXKnEgV4We0+UXgVCwOPjdAvBbI+e0ocS3MFEvzG6uBQE3xDk3SzynTnjh8BCNAw1FtxNrQHusEwMFxIt4I7mKZ9YIqioymCzLq9gwQbooMDQaHWBfEbwrbwqHyGO0aoSCqI3Haadr8faqU9GY/rOPNk3sgrDQoo//fb4hVC1CLQJ13hef4Y53CIrU7m2Ys6xt0nUW7/vGT1M0NPAgMBAAGjQjBAMA4GA1UdDwEB/wQEAwIBBjAPBgNVHRMBAf8EBTADAQH/MB0GA1UdDgQWBBR5tFnme7bl5AFzgAiIyBpY9umbbjANBgkqhkiG9w0BAQsFAAOCAgEAVR9YqbyyqFDQDLHYGmkgJykIrGF1XIpu+ILlaS/V9lZLubhzEFnTIZd+50xx+7LSYK05qAvqFyFWhfFQDlnrzuBZ6brJFe+GnY+EgPbk6ZGQ3BebYhtF8GaV0nxvwuo77x/Py9auJ/GpsMiu/X1+mvoiBOv/2X/qkSsisRcOj/KKNFtY2PwByVS5uCbMiogziUwthDyC3+6WVwW6LLv3xLfHTjuCvjHIInNzktHCgKQ5ORAzI4JMPJ+GslWYHb4phowim57iaztXOoJwTdwJx4nLCgdNbOhdjsnvzqvHu7UrTkXWStAmzOVyyghqpZXjFaH3pO3JLF+l+/+sKAIuvtd7u+Nxe5AW0wdeRlN8NwdCjNPElpzVmbUq4JUagEiuTDkHzsxHpFKVK7q4+63SM1N95R1NbdWhscdCb+ZAJzVcoyi3B43njTOQ5yOf+1CceWxG1bQVs5ZufpsMljq4Ui0/1lvh+wjChP4kqKOJ2qxq4RgqsahDYVvTH9w7jXbyLeiNdd8XM2w9U/t7y0Ff/9yi0GE44Za4rF2LN9d11TPAmRGunUHBcnWEvgJBQl9nJEiU0Zsnvgc/ubhPgXRR4Xq37Z0j4r7g1SgEEzwxA57demyPxgcYxn/eR44/KJ4EBs+lVDR3veyJm+kXQ99b21/+jh5Xos1AnX5iItreGCc='
$TlsRootFixEnabled = $true    # 끄면 [le-root] 여도 넣지 않고 사실대로 멈춘다(운영 손잡이 · 사람이 쓰는 길이 아니다)
$TlsRootFixState = ''         # 마지막 판정(환경 보고·기록용): added · present · disallowed · policy · intercept · net · declined · mismatch · failed · off
# 안전 연결 실패가 **인증서 신뢰** 실패인가(프로토콜·암호 협상 실패와 가른다 · 교차 검토 1차 MAJOR — 예외 종류 이름만으로 세지 않는다)
function Test-CertTrustFailText([string]$text) {
    return ($text -match '트러스트 관계|trust relationship|TrustFailure|remote certificate is invalid|원격 인증서')
}
# 서버가 보낸 사슬이 고정한 ISRG Root X1 에 서명으로 닿는가 — 이 기계 저장소와 무관하게 X1 을 덧붙인 사슬을 따로 세워 본다.
#   참 = 끝 인증서의 지문이 X1 이고 · 상태가 「뿌리를 믿지 않음」 말고는 없다(서명 불일치·기한 지남·폐기 등이 하나라도 있으면 거짓).
function Test-ChainEndsAtIsrgX1($leaf, $certs) {
    if ($null -eq $leaf) { return $false }
    $ch = $null
    try {
        $x1 = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2(, [Convert]::FromBase64String($IsrgX1B64))
        if (($x1.Thumbprint -ne $IsrgX1Thumb) -or ((Get-Sha256Hex $x1.RawData) -cne $IsrgX1Sha256)) { return $false }
        $ch = New-Object System.Security.Cryptography.X509Certificates.X509Chain($false)
        $ch.ChainPolicy.RevocationMode = [System.Security.Cryptography.X509Certificates.X509RevocationMode]::NoCheck
        $ch.ChainPolicy.VerificationFlags = [System.Security.Cryptography.X509Certificates.X509VerificationFlags]::AllowUnknownCertificateAuthority
        [void]$ch.ChainPolicy.ExtraStore.Add($x1)
        foreach ($c in @($certs)) { if ($c) { [void]$ch.ChainPolicy.ExtraStore.Add($c) } }
        $built = $ch.Build($leaf)
        $n = $ch.ChainElements.Count
        if ((-not $built) -or ($n -lt 2)) { return $false }
        $end = $ch.ChainElements[$n - 1].Certificate
        if (($end.Thumbprint -ne $IsrgX1Thumb) -or ((Get-Sha256Hex $end.RawData) -cne $IsrgX1Sha256)) { return $false }   # 끝 = 고정한 X1 바이트 그대로(SHA-1 지문만 보지 않는다 · 교차 검토 2차)
        $bad = @($ch.ChainStatus | Where-Object { ([string]$_.Status) -notin @('UntrustedRoot', 'NoError') })
        foreach ($el in $ch.ChainElements) { $bad += @($el.ChainElementStatus | Where-Object { ([string]$_.Status) -notin @('UntrustedRoot', 'NoError') }) }
        return ($bad.Count -eq 0)
    } catch { return $false } finally { if ($ch) { try { $ch.Reset() } catch { } } }
}
# 한 주소에 안전 연결을 맺어 보고 OS 판정을 그대로 받는다. 돌려주는 것 = @{ kind; issuer; chain; msg }
#   kind = ok · le-root(발급 = Let's Encrypt · 사슬을 못 믿음) · intercept(발급이 다른 곳 · 못 믿음) · net(인증서까지 못 감)
function Test-TlsTrustTo([string]$hostName) {
    $res = @{ kind = 'net'; issuer = ''; chain = ''; errors = ''; msg = '' }
    $script:TlsSeenIssuer = ''; $script:TlsSeenChain = ''; $script:TlsSeenErrors = ''; $script:TlsSeenLeaf = $null; $script:TlsSeenCerts = @()
    $tcp = $null; $ssl = $null
    try {
        $tcp = New-Object Net.Sockets.TcpClient
        $ar = $tcp.BeginConnect($hostName, 443, $null, $null)
        if (-not $ar.AsyncWaitHandle.WaitOne(10000)) { $res.msg = '10초 안에 연결되지 않음'; return $res }
        $tcp.EndConnect($ar)
        $tcp.ReceiveTimeout = 15000; $tcp.SendTimeout = 15000
        $cb = [Net.Security.RemoteCertificateValidationCallback] {
            param($o, $cert, $chain, $errors)
            try { $script:TlsSeenIssuer = [string]$cert.Issuer } catch { }
            try { $script:TlsSeenChain = (@($chain.ChainStatus | ForEach-Object { [string]$_.Status }) -join ',') } catch { }
            $script:TlsSeenErrors = [string]$errors
            try { $script:TlsSeenLeaf = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($cert) } catch { }
            try { $script:TlsSeenCerts = @($chain.ChainElements | ForEach-Object { New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($_.Certificate) }) } catch { }
            return ($errors -eq [Net.Security.SslPolicyErrors]::None)   # OS 판정 그대로
        }
        $ssl = New-Object Net.Security.SslStream($tcp.GetStream(), $false, $cb)
        try {
            $ssl.AuthenticateAsClient($hostName)
            $res.kind = 'ok'
        } catch {
            $res.msg = [string]$_.Exception.GetBaseException().Message
            if (-not $script:TlsSeenIssuer) { $res.kind = 'net' }
            # le-root = 틀린 것은 사슬뿐(이름 불일치 없음)이고 · 서버가 보낸 사슬이 고정한 ISRG Root X1 에 **서명으로** 닿을 때만.
            #   그 밖은 모두 intercept(아무것도 넣지 않는다). 발급자 글자(O=Let's Encrypt)는 위조할 수 있어 화면 표시에만 쓴다.
            elseif (($script:TlsSeenErrors -eq 'RemoteCertificateChainErrors') -and (Test-ChainEndsAtIsrgX1 $script:TlsSeenLeaf $script:TlsSeenCerts)) { $res.kind = 'le-root' }
            else { $res.kind = 'intercept' }
        }
    } catch {
        $res.msg = [string]$_.Exception.GetBaseException().Message
    } finally {
        if ($ssl) { try { $ssl.Dispose() } catch { } }
        if ($tcp) { try { $tcp.Close() } catch { } }
    }
    $res.issuer = [string]$script:TlsSeenIssuer; $res.chain = [string]$script:TlsSeenChain; $res.errors = [string]$script:TlsSeenErrors
    return $res
}
# ISRG Root X1 이 들어 있는 저장소 이름들(읽기만)
#   읽지 못한 저장소는 「unknown:<이름>」으로 돌려준다 — 부르는 쪽은 그것이 하나라도 있으면 넣지 않는다(모름 = 막힘 · 교차 검토 1차 MAJOR).
function Get-IsrgX1Stores {
    $out = @()
    # 중간 인증서 저장소(CA)에 있어도 「이미 있음」으로 보고 넣지 않는다(보수 쪽 · 교차 검토 3차)
    foreach ($s in @('LocalMachine\Root', 'LocalMachine\AuthRoot', 'CurrentUser\Root', 'CurrentUser\AuthRoot', 'LocalMachine\CA', 'CurrentUser\CA', 'LocalMachine\Disallowed', 'CurrentUser\Disallowed')) {
        try {
            if (@(Get-ChildItem ('Cert:\' + $s) -ErrorAction Stop | Where-Object { $_.Thumbprint -eq $IsrgX1Thumb }).Count -gt 0) { $out += $s }
        } catch { $out += ('unknown:' + $s) }
    }
    return $out
}
# 정책이 사용자 루트를 막았는가(ProtectedRoots Flags 의 1 = CERT_PROT_ROOT_DISABLE_CURRENT_USER_FLAG) — 막혔으면 넣어도 소용없다
#   참 = 막힘 또는 읽지 못함(모름 = 막힘) · 거짓 = 키가 없거나 그 비트가 꺼져 있음
function Test-CuRootPolicyBlocked {
    $k = 'HKLM:\SOFTWARE\Policies\Microsoft\SystemCertificates\Root\ProtectedRoots'
    # 키가 「확실히 없음」(ItemNotFound)일 때만 열림 — 접근 거부 등 그 밖의 읽기 실패는 막힘으로 본다(교차 검토 2차 BLOCK · Test-Path 는 거부를 「없음」으로 돌려준다)
    $p = $null
    try { $p = Get-ItemProperty -LiteralPath $k -ErrorAction Stop }
    catch [System.Management.Automation.ItemNotFoundException] { return $false }
    catch { return $true }
    try {
        if ($null -eq $p.Flags) { return $false }
        return ((([int]$p.Flags) -band 1) -ne 0)
    } catch { return $true }
}
function Get-Sha256Hex([byte[]]$bytes) {
    $h = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($h.ComputeHash($bytes)) -replace '-', '').ToLower() } finally { $h.Dispose() }
}
# 지문이 맞는 ISRG Root X1 바이트 — 공식 자리에서 받고, 못 받거나 다르면 이 파일 안의 같은 바이트. 둘 다 아니면 $null.
function Get-IsrgX1Bytes {
    $b = $null
    try { $wc = New-Object Net.WebClient; $b = $wc.DownloadData($IsrgX1Url) } catch { $b = $null }
    if ($b -and ((Get-Sha256Hex $b) -ceq $IsrgX1Sha256)) { Write-Log 'tls-root: X1 bytes from ctldl (sha ok)'; return ,$b }
    $b = $null
    try { $b = [Convert]::FromBase64String($IsrgX1B64) } catch { $b = $null }
    if ($b -and ((Get-Sha256Hex $b) -ceq $IsrgX1Sha256)) { Write-Log 'tls-root: X1 bytes from embedded copy (sha ok)'; return ,$b }
    return $null
}
# 돌려주는 것 = added · declined(사람이 [아니요] · 창 닫음) · mismatch(지문 다름 · 안 넣음) · failed
function Add-IsrgX1CurrentUser {
    $bytes = Get-IsrgX1Bytes
    if ($null -eq $bytes) { return 'mismatch' }
    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2(, [byte[]]$bytes)
    if ($cert.Thumbprint -ne $IsrgX1Thumb) { return 'mismatch' }
    # 넣기 바로 앞에서 다시 본다(앞 판정과 넣기 사이에 상태가 바뀌었으면 넣지 않는다 · 교차 검토 1차 MAJOR TOCTOU)
    $now = @(Get-IsrgX1Stores)
    if (@($now | Where-Object { $_ -like 'unknown:*' -or $_ -like '*Disallowed' }).Count -or @($now).Count -or (Test-CuRootPolicyBlocked)) { Write-Log ('tls-root: recheck refused stores=' + ($now -join ',')); return 'failed' }
    $st = New-Object System.Security.Cryptography.X509Certificates.X509Store('Root', 'CurrentUser')
    try {
        $st.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)
        $st.Add($cert)   # 여기서 윈도우 「보안 경고」 창이 뜬다 — 사람이 [예] 를 눌러야 들어간다
    } catch {
        Write-Log ('tls-root: add threw - ' + $_.Exception.Message)
    } finally { $st.Close() }
    if (@(Get-IsrgX1Stores) -contains 'CurrentUser\Root') { return 'added' }
    return 'declined'
}
# 이번 실행이 넣은 X1 을 되돌린다(넣은 뒤에도 안 될 때 · 윈도우가 삭제 확인 창을 띄울 수 있다)
function Remove-IsrgX1CurrentUser {
    $st = New-Object System.Security.Cryptography.X509Certificates.X509Store('Root', 'CurrentUser')
    try {
        $st.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)
        foreach ($c in @($st.Certificates | Where-Object { $_.Thumbprint -eq $IsrgX1Thumb })) { $st.Remove($c) }
    } catch { Write-Log ('tls-root: rollback threw - ' + $_.Exception.Message) } finally { $st.Close() }
    return (-not (@(Get-IsrgX1Stores) -contains 'CurrentUser\Root'))
}
# [5/10] 등에서 받기가 「안전 연결 신뢰 실패」로 끝났을 때 부른다. $true = 이제 그 주소를 믿는다(바로 다시 받으면 된다).
#   $false = 넣지 않았거나 넣어도 안 됨 — 까닭은 화면·기록·환경 보고에 남기고 $TlsRootFixState 에 둔다(부르는 쪽이 코드를 남기고 멈춘다).
function Repair-LeRootTrust([string]$tag, [string]$hostName) {
    $t = Test-TlsTrustTo $hostName
    $stores = @(Get-IsrgX1Stores)
    Write-Log ('tls-root: probe ' + $hostName + ' kind=' + $t.kind + ' issuer=' + $t.issuer + ' errors=' + $t.errors + ' chain=' + $t.chain + ' x1=' + ($stores -join ','))
    Add-ReportLines @('', ('## ' + $tag + ' 안전 연결 신뢰 실패 가르기'), ('- 주소: ' + $hostName + ' · 판정: ' + $t.kind), ('- 발급: ' + $t.issuer + ' · 사슬 상태: ' + $t.chain), ('- ISRG Root X1 이 있는 저장소: ' + $(if ($stores.Count) { $stores -join ', ' } else { '없음' })))
    if ($t.kind -eq 'ok')  { $script:TlsRootFixState = 'ok'; return $true }
    if ($t.kind -eq 'net') { $script:TlsRootFixState = 'net'; return $false }
    # 저장소를 못 읽었거나 X1 이 믿지 않음 목록에 있으면 — 사슬 판정(le-root·intercept)과 무관하게 먼저 그 사실로 멈춘다
    #   (믿지 않음 목록의 X1 은 사슬 확인도 실패시켜 「바꿔치기」로 잘못 불릴 수 있다)
    if (@($stores | Where-Object { $_ -like 'unknown:*' }).Count) {
        $script:TlsRootFixState = 'unknown'
        Say ($tag + ' 이 컴퓨터의 인증서 저장소를 읽지 못해 아무것도 바꾸지 않았습니다.')
        return $false
    }
    if (@($stores | Where-Object { $_ -like '*Disallowed' }).Count) {
        $script:TlsRootFixState = 'disallowed'
        Say ($tag + ' 이 컴퓨터는 Let''s Encrypt 뿌리 인증서(ISRG Root X1)를 「믿지 않음」 목록에 넣어 두었습니다 — 바꾸지 않았습니다.')
        return $false
    }
    if ($t.kind -eq 'intercept') {
        $script:TlsRootFixState = 'intercept'
        Say ($tag + ' 이 인터넷(또는 보안 프로그램)이 ' + $hostName + ' 와의 안전 연결을 가운데서 다른 인증서로 바꿔 보내고 있습니다.')
        Say ('     받은 인증서 발급: ' + $t.issuer)
        Say '     이것은 인증서를 넣어서 풀 일이 아니라 아무것도 넣지 않았습니다.'
        return $false
    }
    # le-root — 서버 사슬이 고정한 ISRG Root X1 에 서명으로 닿는데 이 컴퓨터가 그 사슬을 믿지 못한다
    if (@($stores | Where-Object { $_ -notlike '*Disallowed' }).Count) {
        $script:TlsRootFixState = 'present'
        Say ($tag + ' 이 컴퓨터에 ISRG Root X1 이 이미 있는데도 ' + $hostName + ' 를 믿지 못합니다 (사슬 상태: ' + $t.chain + ').')
        return $false
    }
    if (Test-CuRootPolicyBlocked) {
        $script:TlsRootFixState = 'policy'
        Say ($tag + ' 이 컴퓨터에 Let''s Encrypt 뿌리 인증서(ISRG Root X1)가 없고, 관리 정책이 사용자 인증서 추가를 막아 두었습니다.')
        return $false
    }
    if (-not $TlsRootFixEnabled) { $script:TlsRootFixState = 'off'; return $false }
    Say ($tag + ' 이 컴퓨터에 Let''s Encrypt 의 뿌리 인증서(ISRG Root X1)가 없어 ' + $hostName + ' 를 믿지 못합니다.')
    Say '     윈도우가 원래 자동으로 받아 오는 공식 인증서입니다. 이 사용자에게만 넣습니다(지문 확인 · 관리자 권한 불필요).'
    Say '     >>> 곧 「보안 경고」 창이 뜹니다. 이름이 ISRG Root X1 인지 보시고 [예] 를 눌러 주십시오.'
    Say '         (창이 안 보이면 화면 아래 작업 표시줄에서 깜박이는 것을 눌러 주십시오.)'
    Send-Progress (Get-CurrentStep) 'info' $null 'tls-root=ask' $null
    $r = Add-IsrgX1CurrentUser
    $script:TlsRootFixState = $r
    Write-Log ('tls-root: add result=' + $r)
    if ($r -eq 'declined') { Say '     인증서가 들어가지 않았습니다([예] 를 누르지 않으셨거나 창이 닫혔습니다).'; return $false }
    if ($r -eq 'mismatch') { Say '     인증서 지문이 맞지 않아 넣지 않았습니다.'; return $false }
    if ($r -ne 'added') { Say '     넣기 직전에 다시 보니 이 컴퓨터 상태가 바뀌어(인증서 저장소·정책) 넣지 않았습니다.'; return $false }
    Say '     ISRG Root X1 을 이 사용자 인증서 저장소(CurrentUser\Root)에 넣었습니다.'
    Add-ReportLines @(('- 넣음: ISRG Root X1 → CurrentUser\Root (sha256 ' + $IsrgX1Sha256 + ') · ' + (Get-Date -Format s)))
    Send-Progress (Get-CurrentStep) 'info' $null 'tls-root=added' $null
    $t2 = Test-TlsTrustTo $hostName
    Write-Log ('tls-root: after add ' + $hostName + ' kind=' + $t2.kind)
    if ($t2.kind -eq 'ok') { Say ('     이제 ' + $hostName + ' 와 안전한 연결이 됩니다 — 이어서 받습니다.'); return $true }
    $script:TlsRootFixState = 'failed'
    Say ('     넣은 뒤에도 아직 믿지 못합니다 (사슬 상태: ' + $t2.chain + ') — 이번에 넣은 인증서를 다시 뺍니다(확인 창이 뜨면 [예]).')
    $rb = Remove-IsrgX1CurrentUser
    Write-Log ('tls-root: rollback removed=' + $rb)
    Add-ReportLines @(('- 넣은 뒤에도 안 되어 되돌림: ' + $(if ($rb) { '뺐음' } else { '못 뺐음(남아 있음)' })))
    return $false
}

# ── 연결 원인 판별 (3프로브) ──────────────────────────────────────
# ⛔「서버 사정」 한 문장으로 뭉뚱그리지 않는다 — 백신이 파일을 붙든 것(J-AV)과 섞여 거짓 안내가 된다
#   (2026-09-09 3호 실기의 교훈). 셋을 갈라 묻고, 셋 다 답하면 「연결은 된다」고 사실대로 말한다.
# 🔴러너 로그로 확정한 결함(2026-09-09 run 34292566443 · 진단 커밋 e0908ef)
#   묻는 것은 「서버가 **답하는가**」이지 「서버가 우리를 **좋아하는가**」가 아니다.
#   러너에서 우리 주소는 **403** 을 돌려줬다(TCP 443 = True · 86ms · pwsh 7 과 5.1 둘 다 동일 ·
#   curl.exe 도 403 rc 0). 서버는 분명히 답했다. 그런데 앞 판은 2xx 가 아닌 것을 전부 예외로 받아
#   「응답 없음」으로 읽었고 ⇒ 멀쩡한 서버에 대고 **「우리 서버가 응답하지 않아서」**라고 말했다.
#   그것이 바로 이 작업이 없애려던 거짓 안내다(하네스가 「막기 전인데 ours」로 잡아냈다).
#   ⚠맥판은 처음부터 이 성질을 갖고 있었다 — `curl -sS -I` 는 -f 를 안 쓰므로 403 이든 404 든 rc 0 이다.
#     두 OS 가 같은 뜻을 갖게 맞춘 것이지 새 규칙을 만든 것이 아니다.
function Get-CysFileSha256($path) {
    # 지문 도구가 없는 기계(러너에서 본 자리)를 위해 .NET 으로 폴백한다. 못 재면 $null — 호출자가 「확인 없이 설치 안 함」으로 다룬다.
    try { return (Get-FileHash -Algorithm SHA256 -LiteralPath $path -ErrorAction Stop).Hash.ToLower() } catch { }
    $sha = $null; $fs = $null
    try {
        $sha = [System.Security.Cryptography.SHA256]::Create()
        $fs = [System.IO.File]::OpenRead($path)
        return ([System.BitConverter]::ToString($sha.ComputeHash($fs)) -replace '-','').ToLower()
    } catch { return $null } finally {
        if ($fs)  { $fs.Dispose() }
        if ($sha) { $sha.Dispose() }
    }
}
# 예외에 딸려 온 HTTP 상태코드(서버나 가운데 프록시가 답한 숫자)를 돌려준다. 답 자체가 없었으면 0 —
#   이름을 못 찾았거나 연결이 거부·끊겼거나 시간이 다 된 경우다. 기다려서 풀릴 수 있는 것은 이 0 쪽이다.
function Get-WebErrorStatus($err) {
    try { if ($err.Exception.Response) { return [int]$err.Exception.Response.StatusCode } } catch { }
    return 0
}
function Test-UrlReachable($url) {
    try {
        [void](Invoke-WebRequest -Uri $url -Method Head -TimeoutSec 6 -UseBasicParsing -ErrorAction Stop)
        return $true
    } catch {
        # 407 = 가운데 프록시가 로그인을 요구하며 막은 것이다. 목적지가 답한 것이 아니므로 「닿았다」로 세지 않는다.
        $st = Get-WebErrorStatus $_
        $script:ProbeOtherFail += [int]($st -eq 407)   # 0.3.53: 407 = 못 닿은 까닭이 신뢰 아님
        if ($st -eq 407) { return $false }
        # 상태코드가 딸려 온 예외 = 서버가 답한 것이다(403·404·405 …). 그것은 「닿았다」로 센다.
        try { if ($_.Exception.Response) { return $true } } catch { }
        # 0.3.53: 못 닿은 까닭을 센다 — 안전 연결 신뢰 실패는 「응답 없음」이 아니다(Get-NetCause 가 trust 로 가른다 · 도움 73K4PQZN)
        if (Test-CertTrustFailText (Get-ErrorChainText $_.Exception)) { $script:ProbeTrustFail++ } else { $script:ProbeOtherFail++ }
        return $false
    }
}
# 🔴순서가 아니라 **종합**으로 판단한다(검토 지적 채택 2026-09-09).
#   회사·학교 망은 1.1.1.1 같은 주소만 막고 프록시로 웹은 되게 하는 일이 흔하다 ⇒ 앞 판은 인터넷이
#   멀쩡한 사람에게 30분 동안 「인터넷이 없습니다」라고 우겼을 것이다. 목적지 둘을 먼저 믿는다.
function Get-NetCause {
    $ours   = Test-UrlReachable $JarvisSiteUrl
    $script:ProbeTrustFail = 0; $script:ProbeOtherFail = 0   # 바깥 둘만 센다(우리 주소 결과는 위에서 이미 받았다)
    # 바깥 서버 = 클로드 설치 원 + cys 릴리스 자산(최종 호스트가 다른 곳으로 넘어가므로 자산 주소 자체를 짚는다 · 검토 지적 2026-09-09)
    $c1 = Test-UrlReachable $ClaudeInstallUrl; $c2 = Test-UrlReachable $CysDownloadUrl   # 0.3.53: 둘 다 잰다(실패 까닭을 둘 다 세려고 · 앞 판은 -and 로 첫 실패에서 멈췄다)
    $theirs = $c1 -and $c2
    if ($ours -and $theirs)        { return 'fine' }
    # 0.3.53: 바깥이 안 된 까닭이 **모두** 「이 컴퓨터가 인증서를 못 믿음」이면 그렇게 부른다 — 기다려서 풀리는 일이 아니다.
    #   하나라도 다른 까닭(못 닿음)이면 종전대로 theirs(기다림) — 섞인 경우를 trust 로 부르면 풀릴 수 있는 기다림을 끊는다.
    if ($ours -and -not $theirs)   { if (($script:ProbeTrustFail -gt 0) -and ($script:ProbeOtherFail -eq 0)) { return 'trust' }; return 'theirs' }
    if ($theirs -and -not $ours)   { return 'ours' }
    if ((Test-UrlReachable 'https://1.1.1.1') -or (Test-UrlReachable 'https://8.8.8.8')) { return 'unknown' }
    return 'none'
}
function Get-NetCauseWords($cause) {
    switch ($cause) {
        'none'   { return '인터넷 연결이 없어서' }
        'ours'   { return '우리 서버가 응답하지 않아서' }
        'theirs' { return '설치 파일을 받는 바깥 서버가 응답하지 않아서' }
        'trust'  { return '이 컴퓨터가 설치 파일 서버의 인증서를 믿지 못해서(서버는 답합니다)' }
        'fine'   { return '연결은 되는데 이 단계가 진행되지 않아서' }
        default  { return '연결 상태를 확인하지 못해서' }
    }
}
function Get-NetCauseCode($cause) {
    switch ($cause) {
        'none'   { return 'J-NET-01' }
        'ours'   { return 'J-NET-02' }
        'theirs' { return 'J-NET-03' }
        'trust'  { return 'J-NET-05' }
        default  { return 'J-UNK-00' }
    }
}

# ── 연결 대기 (모든 연결 단계가 이 한 자리를 쓴다) ────────────────
#   $Tag = 단계 표시 · $Try = 다시 해 볼 일(성공하면 $true 를 돌려주는 스크립트 블록)
#   $true = 성공(이어간다) · $false = 상한 초과(부르는 쪽이 정직하게 멈춘다)
# ⚠기다리는 동안 말을 한다. 침묵은 「멈췄다」로 읽히고, 그때 사람이 창을 닫는다.
# 🔴0.3.36 F12: 지난 시간은 시계로 잰다(시작 시각 · 매 시도 뒤 다시 잰다). 앞 판은 쉬는 간격(30초)만 더해,
#   다시 해 보는 일 자체가 걸린 시간(받기 한 번에 최대 900초)을 빼먹었다 — 화면은 「N분 지남」인데 실제로는
#   몇 시간을 기다릴 수 있었다. 상한(30분)과 화면의 분 수가 같은 시계를 본다(맥판 wait_for_connection 과 같다).
# ⚠남은 자리(이 판에서 안 고침 · 이 맥에서 미측정): 5.1 Invoke-WebRequest 의 -TimeoutSec 은 흐름이 멎은 받기(본문 도중
#   정지)를 끊지 못할 수 있다 — 그러면 한 번의 시도가 이 고리로 돌아오지 않는다. 받기 방식을 바꾸는 일은 따로 한다.
function Get-NowSec {
    # 멈추지 않는 시계(Stopwatch 틱) — 벽시계 조정(시간 동기화)에 흔들리지 않는다 · 5.1(.NET Framework)에도 있다
    return [int64][Math]::Floor([System.Diagnostics.Stopwatch]::GetTimestamp() / [System.Diagnostics.Stopwatch]::Frequency)
}
function Wait-ForConnection($Tag, [scriptblock]$Try) {
    $start = Get-NowSec
    $waited = 0
    $beat = -60
    while ($waited -lt $NetWaitTimeoutSec) {
        $cause = Get-NetCause
        # 0.3.53(도움 73K4PQZN): 30분 동안 진행 신호가 0건이었다 — 기다리는 동안에도 1분마다 「대기」를 보낸다(원인 이름과 함께)
        if (($waited - $beat) -ge 60) { $beat = $waited; Send-Progress (Get-CurrentStep) 'wait' ([int]$waited) ('net=' + $cause) $null }
        if ($cause -eq 'trust') {
            # 기다려도 풀리지 않는 원인이다 — 30분을 붙들지 않고 사실대로 멈춘다(부르는 쪽 Set-NextStepRerun 이 다음 할 일을 적는다)
            Say ($Tag + ' ' + (Get-NetCauseWords $cause) + ' 진행할 수 없습니다. 이것은 기다려서 풀리는 일이 아니라 여기서 멈춥니다.')
            Write-JCode (Get-NetCauseCode $cause) ((Get-NetCauseWords $cause) + ' 진행하지 못했습니다')
            return $false
        }
        Say ($Tag + ' 현재 ' + (Get-NetCauseWords $cause) + ' 진행할 수 없습니다. 다시 연결이 되면 이어서 진행하겠습니다.')
        Say '     창을 닫지 말고 기다려 주십시오. 다른 작업을 하셔도 괜찮습니다.'
        Say ('     (' + [int][Math]::Floor($waited / 60) + '분 지남 · 최대 ' + [int]($NetWaitTimeoutSec / 60) + '분 · ' + $NetWaitIntervalSec + '초마다 다시 해 봅니다)')
        Start-Sleep -Seconds $NetWaitIntervalSec
        $ok = $false
        try { $ok = [bool](& $Try) } catch { $ok = $false }
        if ($ok) { return $true }
        $waited = (Get-NowSec) - $start
    }
    $cause = Get-NetCause
    Say ($Tag + ' ' + [int][Math]::Floor($waited / 60) + '분을 기다렸지만 연결되지 않았습니다.')
    Write-JCode (Get-NetCauseCode $cause) ((Get-NetCauseWords $cause) + ' 진행하지 못했습니다')
    return $false
}

# ── 반복 막힘 단계별 안내 (v0.3.15 · 2026-09-12) ─────────────────────
# 같은 자리에서 또 막히면 같은 말만 되풀이하지 않는다 — 2회째는 다른 방법, 3회째부터는 담당자와 직접.
# ★문구 정본 = tests/help-escalation.tsv(글자 그대로 · checks.sh 가 잰다). 맥판(bootstrap.sh)과 같은 규칙이다.
# ★센 기록 = 작업 폴더의 help-attempts.json(고정 모양 · 줄 단위 정규식으로 읽는다 — 맥에 JSON 도구가 없어 두 OS 가 같은 방법을 쓴다).
$HelpContactPhone = '010-7745-5885'
$HelpAttemptsFile = Join-Path $JarvisHome 'help-attempts.json'
$HelpStage2Lines = @(
    '  같은 자리에서 다시 막히셨네요. 난감하시겠어요. 이렇게 한 번 해 보세요.',
    '<WAY>',
    '  그래도 같으면 다음에는 담당자 연락처를 안내해 드리겠습니다.'
)
$HelpStage3Lines = @(
    '  계속 같은 자리에서 막히셔서 많이 불편하셨지요.',
    '  개발자와 직접 이야기해 보시면 어떨까요?',
    '  담당자 전화 <PHONE> (문자나 전화 · 편하신 시간에)',
    '  진단 코드 <CODE> 만 말씀해 주시면 됩니다.'
)
$HelpSentOkLine = '  막힌 자리 정보는 방금 자동으로 전달됐습니다.'
$HelpSentNoLine = '  전화하실 때 이 화면을 사진으로 보내 주시면 더 빠릅니다.'
$HelpWays = @{
    'J-AV-01'    = @('백신의 보호 기록(격리함)에 claude 가 있으면 [복원]을 골라 주십시오.', '안 되면 백신 알림에 나온 파일(또는 그 폴더)을 백신의 「예외(허용)」에', '추가하신 뒤 다시 실행해 주십시오. 설치 뒤 예외에서 지우시면 원래대로입니다.')
    'J-AV-02'    = @('백신의 보호 기록(격리함)에 cysr 설치 파일이 있으면 [복원]을 골라 주십시오.', '안 되면 install-jarvis 폴더를 백신의 「예외(허용)」에 추가하신 뒤', '다시 실행해 주십시오. 설치 뒤 예외에서 지우시면 원래대로입니다.')
    'J-AV-03'    = @('백신 알림 기록에 install-jarvis.ps1 을 막은 기록이 있으면 그 파일을', '백신의 「예외(허용)」에 추가하신 뒤 다시 실행해 주십시오.', '설치 뒤 예외에서 지우시면 원래대로입니다.')
    'J-NET-01'   = @('휴대폰 핫스팟 같은 다른 인터넷에 연결하신 뒤 다시 실행해 주십시오.')
    'J-NET-02'   = @('10분쯤 뒤에 다시 실행해 주십시오.', '휴대폰 핫스팟 같은 다른 인터넷으로 바꿔 보셔도 됩니다.')
    'J-NET-03'   = @('회사·학교 망은 바깥 서버를 막아 둔 경우가 있습니다.', '휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤 다시 실행해 주십시오.')
    'J-RM-01'    = @('재설치 명령을 한 번 더 실행해 주십시오.', '열려 있는 cysr 은 재설치가 스스로 닫습니다.')
    'J-PATH-01'  = @('컴퓨터를 한 번 다시 시작하신 뒤 새 창에서 다시 실행해 주십시오.')
    'J-INST-01'  = @('열려 있는 설치 창을 모두 닫고 컴퓨터를 한 번 다시 시작하신 뒤,', '새 창에서 다시 실행해 주십시오.')
    'J-PS32-01'  = @('시작 메뉴에서 (x86) 이 붙지 않은 「Windows PowerShell」을 찾아 여신 뒤,', '아래 「다시 하시는 법」대로 다시 실행해 주십시오.')
    'J-LOGIN-01' = @('브라우저가 뜨지 않았거나 다른 브라우저에 로그인돼 있으면,', '화면에 보이는 https:// 로 시작하는 로그인 주소를 복사해', '로그인된 브라우저 주소창에 붙여넣어 주십시오.')
    'J-LOGIN-02' = @('브라우저 창을 모두 닫으신 뒤 다시 실행해 주십시오.', '승인은 한 번만 누르시고 코드를 복사하면 설치가 이어집니다.', '안 이어지면 설치 창을 한 번 클릭한 뒤 Ctrl+V 로 붙여넣어 주십시오.')
    'J-HOME-01'  = @('창을 닫고 새 창을 여신 뒤(남은 설정이 따라오지 않습니다)', '다시 실행해 주십시오.')
    'J-PERM-01'  = @('컴퓨터를 한 번 다시 시작하신 뒤 다시 실행해 주십시오.', '저장 공간이 3GB 이상 남았는지도 함께 봐 주십시오.')
    'J-DISK-01'  = @('휴지통을 비우시고, 설정의 저장 공간 화면에서 큰 파일을', '정리하신 뒤 다시 실행해 주십시오.')
    'J-VER-01'   = @('컴퓨터를 한 번 다시 시작하신 뒤 새 창에서 다시 실행해 주십시오.')
    'J-CYS-01'   = @('컴퓨터를 한 번 다시 시작하신 뒤 다시 실행해 주십시오.')
    'J-APP-01'   = @('컴퓨터를 한 번 다시 시작하신 뒤 다시 실행해 주십시오.')
    'J-UNK-00'   = @('컴퓨터를 한 번 다시 시작하신 뒤 다시 실행해 주십시오.')
    'J-DL-03'    = @('컴퓨터를 한 번 다시 시작하신 뒤 새 창에서 다시 실행해 주십시오.')
    'J-DL-04'    = @('휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤 다시 실행해 주십시오.')
    'J-DL-07'    = @('클로드를 내려받는 서버에 닿지 못했습니다.', '휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤 다시 실행해 주십시오.', '회사·학교 망이면 그 망이 막아 둔 것일 수 있습니다.')
    'J-DL-08'    = @('인터넷이 잘 되는 곳(공유기 가까이 · 다른 와이파이 · 휴대폰 핫스팟)으로', '옮기신 뒤 다시 실행해 주십시오. 끝난 단계는 건너뜁니다.')
    'J-NET-05'   = @('이 컴퓨터가 설치 파일 서버의 인증서를 믿지 못했습니다.', '다시 실행하시고 「보안 경고」 창이 뜨면', '이름이 ISRG Root X1 인지 보신 뒤 [예] 를 눌러 주십시오.', '창이 뜨지 않으면 휴대폰 핫스팟 같은 다른 인터넷으로', '연결하신 뒤 다시 실행해 주십시오.')
    'J-NET-04'   = @('휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤 다시 실행해 주십시오.', '회사·학교 컴퓨터라면 전산 담당자께', 'claude.ai 접속이 막혀 있는지 여쭈어 보셔도 됩니다.')
    'J-APP-02'   = @('컴퓨터를 한 번 다시 시작하신 뒤 다시 실행해 주십시오.')
    # 1.1.8 U5: 새 판 바꾸기 기다림 — 두 번째에도 같으면 더 기다리기(01) · 다시 켜기(02) · 03 은 기다려도 안 풀려 곧바로 담당자($HelpDirectCodes)
    'J-UPD-01'   = @('10분쯤 뒤에 다시 실행해 주십시오.')
    'J-UPD-02'   = @('컴퓨터를 한 번 다시 시작하신 뒤 다시 실행해 주십시오.')
}
$HelpDirectCodes = @('J-DL-05', 'J-UPD-03')   # 다른 방법이 없는 코드 = 2회째부터 곧바로 담당자 안내
$script:HelpStage      = 1
$script:HelpFirst      = ''    # 셈을 한 실행만 채운다(비어 있으면 보고서에 「같은 진단 코드」 줄이 없다)
$script:HelpPrevReport = ''
$script:HelpStage3     = $false
$script:HelpSentSaid   = $false

# 시각 = +0900 모양(맥판 date '+%Y-%m-%dT%H:%M:%S%z' 와 같게 · 문화권 구분자에 흔들리지 않게 고정 문화권)
function Get-HelpNow {
    $d = Get-Date
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    return ($d.ToString('yyyy-MM-ddTHH:mm:ss', $inv) + ($d.ToString('zzz', $inv) -replace ':', ''))
}

# 돌려주는 것 = @{ Codes = @{ 코드 = @{ N; First; Last; Step } }; Report = $null 또는 @{ Id; At; Code } }
#   파일이 없으면 빈 상태 · 첫 줄이 모양이 아니거나 못 읽으면 빈 상태 + 기록 한 줄(설치를 막지 않는다)
#   ⚠칸 이름을 count 로 두지 않는다 — 해시표의 .Count 와 섞인다.
function Read-HelpAttempts {
    $state = @{ Codes = @{}; Report = $null }
    if (-not (Test-Path -LiteralPath $HelpAttemptsFile)) { return $state }
    $lines = @()
    try {
        $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($HelpAttemptsFile)
        $lines = @([System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8) -split "\r?\n")
    } catch { $lines = @() }
    if ($lines.Count -eq 0 -or $lines[0] -cne '{"v":1,') {
        Write-Log 'help attempts: unreadable - reset'
        return $state
    }
    foreach ($ln in $lines) {
        if ($ln -cmatch '^"(J-[A-Z]+-[0-9]{2})":\{"count":([0-9]{1,4}),"first":"([^"]*)","last":"([^"]*)","step":"([0-9]{1,2})"\},?$') {
            $state.Codes[$Matches[1]] = @{ N = [int]$Matches[2]; First = $Matches[3]; Last = $Matches[4]; Step = [int]$Matches[5] }
        } elseif ($ln -cmatch '^"last_report":\{"id":"([A-Z2-9]{8})","at":"([^"]*)","code":"(J-[A-Z]+-[0-9]{2})"\}$') {
            $state.Report = @{ Id = $Matches[1]; At = $Matches[2]; Code = $Matches[3] }
        }
    }
    return $state
}

# 고정 모양으로 쓴다(코드 이름순 · LF · BOM 없음) — 임시 파일에 쓴 뒤 바꿔 끼운다 · 못 쓰면 기록 한 줄만 남기고 넘어간다
function Save-HelpAttempts($State) {
    $keys = [string[]]@($State.Codes.Keys)
    [Array]::Sort($keys, [System.StringComparer]::Ordinal)
    $out = New-Object System.Collections.ArrayList
    [void]$out.Add('{"v":1,')
    [void]$out.Add('"codes":{')
    for ($i = 0; $i -lt $keys.Count; $i++) {
        $c = $State.Codes[$keys[$i]]
        $ln = '"' + $keys[$i] + '":{"count":' + $c.N + ',"first":"' + $c.First + '","last":"' + $c.Last + '","step":"' + $c.Step + '"}'
        if ($i -lt $keys.Count - 1) { $ln += ',' }
        [void]$out.Add($ln)
    }
    if ($null -ne $State.Report) {
        [void]$out.Add('},')
        [void]$out.Add('"last_report":{"id":"' + $State.Report.Id + '","at":"' + $State.Report.At + '","code":"' + $State.Report.Code + '"}')
    } else {
        [void]$out.Add('}')
    }
    [void]$out.Add('}')
    $tmp = $HelpAttemptsFile + '.tmp'
    try {
        Write-TextNoBom $tmp (($out -join "`n") + "`n")
        $fullTmp = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($tmp)
        $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($HelpAttemptsFile)
        # ⚠백업 이름 자리에 $null 을 넘기면 PowerShell 이 빈 글("")로 바꿔 넘긴다 → Replace 가 「올바르지 않은 경로」로 던진다(첫 쓰기만 되고 그 뒤 셈이 조용히 멈춘다) — 진짜 null 은 [NullString]::Value
        if ([System.IO.File]::Exists($full)) { [System.IO.File]::Replace($fullTmp, $full, [NullString]::Value) } else { [System.IO.File]::Move($fullTmp, $full) }
    } catch {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        Write-Log 'help attempts: write failed'
    }
}

# 끝맺음이 한 번 부른다 — 이 실행의 진단 코드를 세어 단계(= 그 코드의 횟수)를 $script:HelpStage 에 둔다.
function Update-HelpAttempts {
    $script:HelpStage = 1
    $script:HelpFirst = ''
    $script:HelpPrevReport = ''
    if ($Mode -ne 'full') { return }    # 미리보기·감지만 = 세지도 읽지도 쓰지도 않는다
    if (-not (Test-Path -LiteralPath $JarvisHome -PathType Container)) { return }   # 자리를 못 만든 끝
    # 우리 표식이 없는 폴더(거절한 남의 폴더·구판 폴더)에는 새 파일을 두지 않는다 — 두면 구판 지문이 깨진다
    if (-not (Test-JarvisOwnerMark)) { return }
    $code = [string]$script:JCode
    if ($code -and -not ($code -cmatch '\AJ-[A-Z]+-[0-9]{2}\z')) { return }
    if (-not $code -and -not $script:ReachedWake) { return }
    # 현재 단계 번호 n = 이 실행이 마지막으로 찍은 [n/10] (없으면 0 · 원격 해결 보고와 같은 방법)
    $n = 0
    for ($i = $script:StepLog.Count - 1; $i -ge 0; $i--) {
        if ([string]$script:StepLog[$i] -cmatch '\A\[([0-9]{1,2})/[0-9]{1,2}\]') { $n = [int]$Matches[1]; break }
    }
    if (-not $code) {
        # 깨우기까지 간 성공 끝 = 막힌 기록을 모두 지운다(보고 기록은 남긴다)
        if (-not (Test-Path -LiteralPath $HelpAttemptsFile)) { return }
        $state = Read-HelpAttempts
        $state.Codes = @{}
        Save-HelpAttempts $state
        return
    }
    $state = Read-HelpAttempts
    $now = Get-HelpNow
    # 다른 코드 가운데 더 앞 단계에서 난 것 = 그 단계는 지나갔다 ⇒ 지운다
    foreach ($k in @($state.Codes.Keys)) {
        if ($k -cne $code -and $state.Codes[$k].Step -lt $n) { $state.Codes.Remove($k) }
    }
    $prev = $state.Codes[$code]
    if ($null -eq $prev) {
        $entry = @{ N = 1; First = $now; Last = $now; Step = $n }
    } else {
        $cnt = $prev.N
        if ($cnt -lt 9999) { $cnt++ }    # 읽기 정규식이 네 자리까지다 — 넘기면 다음 실행이 못 읽는다
        $entry = @{ N = $cnt; First = $prev.First; Last = $now; Step = $n }
    }
    $state.Codes[$code] = $entry
    Save-HelpAttempts $state
    $script:HelpStage = $entry.N
    $script:HelpFirst = $entry.First
    if ($null -ne $state.Report) {
        $same = '같은 코드'
        if ($state.Report.Code -cne $code) { $same = '다른 코드 ' + $state.Report.Code }
        $script:HelpPrevReport = $state.Report.Id + ' (' + $state.Report.At + ' · ' + $same + ')'
    }
    Write-Log ('help attempts: ' + $code + ' count=' + $entry.N + ' step=' + $n)
}

# 끝맺음의 「진단 코드:」 줄 바로 다음에 부른다 — 2회째 = 다른 방법 · 3회째부터(곧바로 연락 코드는 2회째부터) = 담당자
function Write-HelpEscalation {
    $script:HelpStage3 = $false
    $code = [string]$script:JCode
    if (-not $code -or $script:HelpStage -lt 2) { return }
    if ($script:HelpStage -ge 3 -or ($HelpDirectCodes -ccontains $code)) {
        Say ''
        foreach ($t in $HelpStage3Lines) { Say ($t.Replace('<PHONE>', $HelpContactPhone).Replace('<CODE>', $code)) }
        $script:HelpStage3 = $true
        return
    }
    if (-not $HelpWays.ContainsKey($code)) { return }    # 두 번째 방법이 없는 코드 = 1회째처럼 둔다
    Say ''
    foreach ($t in $HelpStage2Lines) {
        if ($t -cne '<WAY>') { Say $t; continue }
        $ws = @($HelpWays[$code])
        for ($i = 0; $i -lt $ws.Count; $i++) {
            if ($i -eq 0) { Say ('   - ' + $ws[$i]) } else { Say ('     ' + $ws[$i]) }
        }
    }
}

# 보고 번호를 받은 직후 부른다 — 다음 실행이 「이전 보고」를 말할 수 있게(같은 실행에서 여러 번 보내도 매번 갱신)
function Save-HelpLastReport {
    if ($Mode -ne 'full') { return }
    if (-not (Test-Path -LiteralPath $JarvisHome -PathType Container)) { return }
    if (-not (Test-JarvisOwnerMark)) { return }
    if (-not ([string]$script:RhId -cmatch '\A[A-Z2-9]{8}\z')) { return }
    if (-not ([string]$script:JCode -cmatch '\AJ-[A-Z]+-[0-9]{2}\z')) { return }
    $state = Read-HelpAttempts
    $state.Report = @{ Id = [string]$script:RhId; At = (Get-HelpNow); Code = [string]$script:JCode }
    Save-HelpAttempts $state
}

# ── 끝맺음 (어느 끝에서도 「다음에 할 일」이 있다) ────────────────
# ⚠맥판은 이 줄을 EXIT 트랩에 매달았다(끝나는 자리가 여럿이라 기억에 맡기지 않기 위해서다).
#   PowerShell 에는 그 트랩이 없으므로 본문을 try/finally 로 감싸 **같은 성질**을 만든다 —
#   모양은 다르고 보증은 같다. 어느 경로로 끝나도 이 블록을 지난다.
$script:ClosingDone = $false
# 🔴v0.3.18 — 조용히 넘긴 확인에서 난 오류인가를 **글자가 아니라 구문으로** 가른다.
#   v0.3.17 은 오류가 난 줄의 글자에서 「-ErrorAction SilentlyContinue」를 찾았다. 실측(pwsh 7.6 · 2026-09-15)으로 그 필터를 빠져나간 형태 =
#   ⑴-EA 0 ⑵-ErrorAction:SilentlyContinue ⑶여러 줄에 걸친 명령(오류의 줄 글자는 명령의 첫 줄뿐이다 · Test-CysBody 의 목록 읽기가 이 모양)
#   ⑷2>$null · 2>&1 로 받아 둔 바깥 명령(& cys … 2>$null — cys 가 아직 없으면 「명령을 찾지 못함」이 쌓인다).
#   ⇒ 오류가 난 자리(스크립트 · 줄 · 칸)를 감싸는 가장 작은 명령을 구문 트리에서 찾아, 그 명령의 ErrorAction 값과 오류 흐름 돌리기를 본다.
#   ⚠구문 트리를 못 얻거나 자리를 못 찾으면 「조용하지 않음」이다 — 앞 판처럼 참고로 적는다(모르는 것을 지우지 않는다).
$script:QuietAstCache = @{}
# 🔴0.3.35(dbg-D5 F9): 명령 목록(FindAll)은 파일마다 **한 번만** 뜨고, 판정은 오류 자리(파일·줄·칸)마다 한 번만 한다.
#   앞 판은 오류 기록 1건마다 구문 트리 전체를 새로 훑었고 끝맺음이 그것을 두 번(조용/그냥) 불렀다 — 기록 250건이면
#   약 250×2×0.28초(이 맥 pwsh 7 실측 1회 277ms) ≈ 2분 동안 끝맺음이 멈춘 것처럼 보였다(tests/d5-f9-closing-error-scan-cost.sh).
#   판정은 자리에만 달렸으므로(같은 자리 = 같은 줄 글자·같은 감싸는 명령) 자리로 기억해도 값이 바뀌지 않는다.
$script:QuietCmdCache = @{}
$script:QuietHitCache = @{}
function Test-QuietErrorRecord($e) {
    $ii = $null
    try { $ii = $e.InvocationInfo } catch { }
    if (-not $ii) { return $false }
    # 줄 글자 필터는 구문 트리를 못 쓸 때만 쓴다 — 한 줄에 명령이 여럿이면 다른 명령의 -EA 로 거짓 통과한다(교차 검토 1차 F3).
    $lineQuiet = ([string]$ii.Line -match '-(ErrorAction|EA)\s+(SilentlyContinue|Ignore)')
    $file = [string]$ii.ScriptName; $ln = [int]$ii.ScriptLineNumber; $col = [int]$ii.OffsetInLine
    if (-not $file -or $ln -le 0 -or $col -le 0) { return $lineQuiet }
    if (-not $script:QuietAstCache.ContainsKey($file)) {
        $ast = $null
        try { $ast = [System.Management.Automation.Language.Parser]::ParseFile($file, [ref]$null, [ref]$null) } catch { }
        $script:QuietAstCache[$file] = $ast
    }
    $ast = $script:QuietAstCache[$file]
    if (-not $ast) { return $lineQuiet }
    $spot = $file + '|' + $ln + '|' + $col
    if ($script:QuietHitCache.ContainsKey($spot)) { return $script:QuietHitCache[$spot] }
    if (-not $script:QuietCmdCache.ContainsKey($file)) {
        $script:QuietCmdCache[$file] = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true))
    }
    $verdict = Test-QuietAstSpot $script:QuietCmdCache[$file] $ln $col $lineQuiet
    $script:QuietHitCache[$spot] = $verdict
    return $verdict
}
function Test-QuietAstSpot($cmds, [int]$ln, [int]$col, [bool]$lineQuiet) {   # 오류 자리를 감싸는 가장 작은 명령부터 바깥으로 — 조용한 확인인가
    $hit = $null
    foreach ($c in $cmds) {
        $x = $c.Extent
        $afterStart = ($ln -gt $x.StartLineNumber) -or ($ln -eq $x.StartLineNumber -and $col -ge $x.StartColumnNumber)
        $beforeEnd  = ($ln -lt $x.EndLineNumber) -or ($ln -eq $x.EndLineNumber -and $col -le $x.EndColumnNumber)
        if ($afterStart -and $beforeEnd -and ((-not $hit) -or ($x.Text.Length -lt $hit.Extent.Text.Length))) { $hit = $c }
    }
    if (-not $hit) { return $lineQuiet }
    # 감싸는 명령을 바깥으로 올라가며 본다 — `& { … } 2>$null` 처럼 바깥 명령에서 막은 경우도 조용한 확인이다(교차 검토 1차 F4).
    for ($node = $hit; $node; $node = $node.Parent) {
        if ($node -isnot [System.Management.Automation.Language.CommandAst]) { continue }
        # 2>$null · *>$null · 2>&1 — 오류 흐름을 버리거나 받아 둔 명령이다
        foreach ($r in $node.Redirections) { if ([string]$r.FromStream -in @('Error', 'All')) { return $true } }
        $els = $node.CommandElements
        for ($i = 0; $i -lt $els.Count; $i++) {
            $pa = $els[$i]
            if ($pa -isnot [System.Management.Automation.Language.CommandParameterAst]) { continue }
            $pn = [string]$pa.ParameterName
            if (-not (($pn -ieq 'EA') -or ($pn.Length -ge 6 -and 'ErrorAction'.StartsWith($pn, [System.StringComparison]::OrdinalIgnoreCase)))) { continue }
            $arg = if ($pa.Argument) { $pa.Argument } elseif ($i + 1 -lt $els.Count) { $els[$i + 1] } else { $null }
            $v = if ($arg) { ([string]$arg.Extent.Text).Trim().Trim("'", '"') } else { '' }
            if ($v -match '^(SilentlyContinue|Ignore|0|4)$') { return $true }
        }
    }
    return $false
}
function Write-ClosingNote {
    if ($script:ClosingDone) { return }
    $script:ClosingDone = $true
    # 「다음에 할 일」을 아무도 안 적은 끝 = 우리가 예상 못 한 자리다. 그때가 안내가 가장 필요한 때이므로
    #   기본값을 「다시 실행」으로 두고 **깃발도 함께 세운다**(문구만 두면 방법이 안 나온다).
    if (-not $script:NextStep) {
        $script:NextStep = '아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        $script:ShowRerun = $true
        # 🔴본문 try/finally 에 catch 가 없어 오류 문구는 화면에만 나가고 기록 파일엔 한 줄도 안 남았다(2026-09-14 3건).
        #   마지막 오류를 적는다 — 끝난 원인이 아닐 수 있고, Ctrl-C 중단은 여기에 안 잡힌다.
        # 🔴v0.3.17 — 조용히 넘긴 확인(-ErrorAction SilentlyContinue)의 오류도 여기에 쌓인다. 그 줄을 원인처럼 적어 오진을 불렀다
        #   (2026-09-15 · 로그인 확인 중에 끝난 실행에 「cys 를 찾지 못했다」가 적혔다 — 그것은 [1/10] 의 정상 확인이었다).
        #   ⇒ 그런 줄은 빼고 적는다. 남은 것이 없으면 「오류 기록 없음」이라고 적는다 — Ctrl-C 중단 같은 끝일 수 있다. 원인은 단정하지 않는다.
        #   ⚠try/catch 로 잡아 넘긴 오류는 여기서 가를 수 없어 남는다(교차 검토 지적) — 그래서 이름표가 「참고 · 끝난 원인이 아닐 수 있음」이다.
        #   🔴v0.3.18 — 가르는 일은 Test-QuietErrorRecord 가 한다(글자 필터가 놓친 네 형태 · 그 함수 머리 주석).
        $quietErr = @($Error | Where-Object { Test-QuietErrorRecord $_ })
        $loudErr  = @($Error | Where-Object { -not (Test-QuietErrorRecord $_) })
        if ($loudErr.Count -gt 0) {
            $e0 = $loudErr[0]
            $why = (($e0 | Out-String) -replace '\s+', ' ').Trim()
            $etype = if ($e0.Exception) { $e0.Exception.GetType().FullName } else { $e0.GetType().FullName }
            Write-Log ('unexpected end: last error (참고 · 끝난 원인이 아닐 수 있음) = ' + $etype + ' - ' + $why.Substring(0, [Math]::Min(300, $why.Length)))
        } else {
            Write-Log 'unexpected end: no error recorded (Ctrl-C 중단 같은 끝일 수 있음)'
        }
        if ($quietErr.Count -gt 0) { Write-Log ('unexpected end: skipped ' + $quietErr.Count + ' quietly handled check error(s)') }
        if ($script:LoginStage) { Write-Log ('unexpected end: last login stage = ' + $script:LoginStage) }
        # 코드가 비면 원격 해결(Invoke-RemoteHelp)이 보고를 보내지 않는다 ⇒ 설치 모드·깨우기 전의 끝만 「분류 못 함」으로 채운다.
        # 0.3.35(dbg-D5 F10 ①): 채운 코드를 진행 이벤트로도 보낸다 — 앞 판은 여기서 코드만 채우고 실패 이벤트는 0 이었다(운영이 셀 수 없음).
        if ((-not $script:JCode) -and ($Mode -eq 'full') -and (-not $script:ReachedWake)) { $script:JCode = 'J-UNK-00'; Write-Log 'jcode J-UNK-00 unexpected end'; Send-Progress (Get-CurrentStep) 'fail' $null 'J-UNK-00' $null }
    }
    $next = $script:NextStep
    Say ''
    Say ('다음에 할 일: ' + $next)
    # 반복 막힘 셈 — 끝맺음 이 한 자리에서 한 번만 센다
    Update-HelpAttempts
    if ($script:JCode) {
        Say ('  진단 코드: ' + $script:JCode + '  (' + $HelpCodeUrl + $script:JCode + ')')
        # 🔴화면과 보고서가 갈리지 않게 한다(검토 지적 채택) — 단계가 코드를 남기고 그 자리에서 끝나면
        #   보고서에는 옛 코드나 빈칸이 남는다. 끝나기 직전에 그 줄만 지금 값으로 맞춘다.
        if (Test-Path $ReportFile) {
            try {
                $keep = @(Get-Content $ReportFile -Encoding UTF8 -ErrorAction Stop | Where-Object { $_ -notmatch '^- 진단 코드: ' })
                # 셈의 두 줄도 같은 방법으로 지우고 다시 붙인다(원격 해결 보고보다 앞 · 두 번 끝맺어도 한 줄씩)
                $keep = @($keep | Where-Object { $_ -notmatch '^- (같은 진단 코드|이전 보고|지난 실행 진단 코드)' })
                $keep += ('- 진단 코드: **' + $script:JCode + '** (' + $HelpCodeUrl + $script:JCode + ')')
                if ($script:PrevRunCode) { $keep += ('- 지난 실행 진단 코드(참고 · 이번 끝의 코드가 아님): ' + $script:PrevRunCode) }
                if ($script:HelpFirst) { $keep += ('- 같은 진단 코드: ' + $script:HelpStage + '회째 (이 컴퓨터 · 첫 기록 ' + $script:HelpFirst + ')') }
                if ($script:HelpPrevReport) { $keep += ('- 이전 보고: ' + $script:HelpPrevReport) }
                Write-TextNoBom $ReportFile (($keep -join "`r`n") + "`r`n")
            } catch { }
        }
        Write-HelpEscalation
    }
    # ⚠없는 파일을 보내 달라고 하지 않는다 — 자리 자체를 못 만든 끝에서는 그 두 줄이 거짓이다.
    if ((Test-Path $ReportFile) -or (Test-Path $LogFile)) {
        Say ('  막히면 이 두 파일을 보내 주십시오: ' + (Redact $ReportFile) + ' · ' + (Redact $LogFile))
        Say ('  여는 법: 탐색기 주소창에 ' + (Redact $JarvisHome) + ' 를 붙여넣으십시오')
    } else {
        Say '  기록 파일은 아직 만들어지지 않았습니다 — 이 화면을 사진으로 남겨 주십시오.'
    }
    # 원격 해결 — 막혀 멈춘 끝이면 여기서 진단을 보내고 창을 연 채 운영팀을 기다린다([1/10] 고지를 보여 드린 실행만).
    # 🔴v0.3.17 — 원격 해결은 창을 최대 2시간 붙든다. 그 **앞에도** 「다시 하시는 법」을 한 번 보여 준다 — 기다리지 않고 바로 다시 해 볼 수 있게.
    #   맨 끝의 한 번은 그대로 둔다(사람이 마지막으로 보는 화면에 명령이 있어야 복사할 수 있다). 조건은 원격 해결이 실제로 도는 관문과 같다.
    if ($script:NoticeShown -and $script:ShowRerun -and $script:JCode -and ($Mode -eq 'full') -and (-not $script:ReachedWake)) { Show-RerunHow }
    if ($script:NoticeShown) { Invoke-RemoteHelp }
    # 담당자 안내를 보인 끝에서 자동 전달을 못 했으면(미동의·전송 실패·원격 해결 안 돎) 사진을 부탁드린다
    if ($script:HelpStage3 -and -not $script:HelpSentSaid) { Say $HelpSentNoLine }
    # ★안내는 **맨 마지막**에 둔다 — 사람이 마지막으로 보는 화면에 명령이 있어야 복사할 수 있다.
    if ($script:ShowRerun) { Show-RerunHow }
}

# ── 다시 하시는 법 — 「같은 줄」이라고 말하지 않는다 (2026-09-10 실기에서 고친 것) ─────
# 🔴막힌 자리마다 「같은 한 줄을 다시 돌려 주십시오」라고 적어 왔다. 실기에서 그것이 **사용자
#   막힘으로 확정**됐다 — 「줄」이 무엇인지, 「돌린다」가 무슨 뜻인지 모르고, 무엇보다 그 명령이
#   화면 어디에도 없었다. 창이 닫힌 뒤 사이트를 다시 찾는 것 자체가 손 하나이고, 사이트에는
#   명령이 둘(지우기·재설치)이라 어느 쪽인지 사람이 고를 수도 없다.
#   ⇒ 끝맺음에서 ①창 여는 법 ②복사 ③붙여넣기+Enter 를 적고 **명령 전체를 인쇄한다.**
# ★어느 명령을 인쇄할지는 **들어온 길**이 정한다(재설치가 JARVIS_ENTRY=reinstall 로 알려 준다).
# ⚠아래 두 줄은 사이트가 게시하는 명령과 **글자까지 같아야 한다** — checks.ps1 이 아니라
#   checks.sh 가 머리글의 한 줄과 이 상수의 동일성을 잰다(둘이 갈리면 사람이 복사한 것이 달라진다).
$JarvisRerunBootstrap = @'
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Remove-Item ([Environment]::GetFolderPath('UserProfile')+'\install-jarvis.ps1') -ErrorAction SilentlyContinue; irm https://jarvis.godmeyou.kr/install/bootstrap.ps1 -OutFile ([Environment]::GetFolderPath('UserProfile')+'\install-jarvis.ps1') -ErrorAction Stop; powershell -ExecutionPolicy Bypass -File ([Environment]::GetFolderPath('UserProfile')+'\install-jarvis.ps1') } catch { Write-Host '설치 파일을 받지 못했습니다. 인터넷 연결을 확인하신 뒤 이 줄을 다시 붙여 넣어 주십시오.'; exit 1 }"
'@
$JarvisRerunReinstall = @'
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Remove-Item ([Environment]::GetFolderPath('UserProfile')+'\reinstall-jarvis.ps1') -ErrorAction SilentlyContinue; irm https://jarvis.godmeyou.kr/install/reinstall.ps1 -OutFile ([Environment]::GetFolderPath('UserProfile')+'\reinstall-jarvis.ps1') -ErrorAction Stop; powershell -ExecutionPolicy Bypass -File ([Environment]::GetFolderPath('UserProfile')+'\reinstall-jarvis.ps1') } catch { Write-Host '설치 파일을 받지 못했습니다. 인터넷 연결을 확인하신 뒤 이 줄을 다시 붙여 넣어 주십시오.'; exit 1 }"
'@
$script:ShowRerun = $false
function Get-RerunCmd {
    if ($env:JARVIS_ENTRY -eq 'reinstall') { return $JarvisRerunReinstall }
    return $JarvisRerunBootstrap
}
# 「다시 실행하면 풀린다」고 말하는 자리는 **전부 이 함수로** 적는다 — 문구와 깃발이 갈리면
#   화면은 다시 하라는데 그 방법은 안 나오는 끝이 생긴다(그것이 실기에서 난 일이다).
function Set-NextStepRerun($text) {
    $script:NextStep = $text
    $script:ShowRerun = $true
}
function Show-RerunHow {
    Say ''
    Say '  == 다시 하시는 법 (이대로 따라 하시면 됩니다) =='
    Say '   1) ⊞ 윈도우 키(키보드 왼쪽 아래, Ctrl과 Alt 사이)를 누르고 powershell 이라고 치신 뒤 [Windows PowerShell] 을 여십시오.'
    Say '   2) 아래 명령을 처음부터 끝까지 마우스로 끌어 선택한 뒤 Ctrl+C 를 누르십시오.'
    Say '   3) 그 창을 한 번 누르고 마우스 오른쪽 단추를 눌러 붙여넣은 뒤 Enter 를 누르십시오.'
    Say ''
    Say (Get-RerunCmd)
    Say ''
    Say '  끝난 단계는 건너뛰고 막힌 자리부터 이어서 갑니다.'
}

# 백신이 파일을 붙들었을 때 하는 말은 한 자리에서만 만든다 — 두 곳(설치 대기·받은 파일 사라짐)에서
# 같은 일이 나는데 문장이 갈리면, 같은 사고를 두 가지 이름으로 배우게 된다.
# ⛔백신을 통째로 끄라는 안내는 어느 단계에도 넣지 않는다 · 우리가 대신 예외로 등록하지도 않는다.
#   이 자리는 「막혔다」를 알아볼 수 있게 적어 두는 것뿐이다. 사람이 직접 「예외(허용)」에 추가하는 법과
#   되돌리는 법은 같은 자리에서 2회째 막혔을 때만 반복 막힘 안내(J-AV-* 두 번째 방법)가 보여 드린다(운영자 결정 2026-09-12).
function Say-AntivirusHold($what) {
    Say '     백신이 그 파일을 붙들고 있는 것으로 보입니다.'
    Say ("     대상 = " + $what)
    Say '     작업 표시줄과 화면 오른쪽 아래에 백신 창이 떠 있는지 확인해 주십시오.'
    Say '     「클라우드 자동 분석 요청」 창이면 [파일 전송] 을, 실행 알림이면 [실행] 을 누르시고 창을 닫지 마십시오.'
    Say '     그 뒤 아래 「다시 하시는 법」대로 다시 실행하시면 여기서부터 이어서 갑니다.'
    $script:ShowRerun = $true
}

function Redact($s) {
    if ($null -eq $s) { return '' }
    return ([string]$s).Replace($env:USERPROFILE, '~')
}

#   `claude auth status` 로 프로브하면 안 된다: 낡은 판본은 그 문자열을 질문으로 읽고 세션을 띄운다
#   판본 숫자로 재지 않는 이유 = 클로드는 자동 판올림이 돌아 「요구 최소 판본」 상수가 곧 낡는다.
# 🔴(C1 · 09-18 UHHFFFZJ) `& claude` 를 **맨몸으로 부르지 않는다.** 명령이 「있다」(Get-Command 가 npm 의
#   claude.ps1 을 찾는다)고 해서 부를 수 있는 것이 아니었다 — 그 claude.ps1 이 가리키는 실행 파일(node_modules\…\claude.exe)이
#   없으면 부르는 순간 「그런 명령이 없다」 오류가 나고, 본문 try 안이라 **설치 도우미가 [1/10] 에서 통째로 끝났다**(J-UNK-00 거짓 카드).
#   ⇒ 부르기를 이 한 곳에 모아 그 오류를 여기서 받는다. 받으면 공식 설치 자리(~\.local\bin\claude.exe)를 직접 불러 본다.
#   그것도 없으면 $null — 부르는 쪽은 「판본을 못 읽었다」로 적고 다음으로 간다(죽지 않는다).
function Invoke-ClaudeCli {
    try { return @(& claude @args 2>$null) } catch {
        try { Write-Log ('claude call failed (' + ($args -join ' ') + '): ' + $_.Exception.GetType().Name) } catch { }
    }
    $exe = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
    if (Test-Path -LiteralPath $exe -PathType Leaf) {
        try { Write-Log ('claude call fallback: ' + (Redact $exe)); return @(& $exe @args 2>$null) } catch {
            try { Write-Log ('claude call fallback failed: ' + $_.Exception.GetType().Name) } catch { }
        }
    }
    return $null
}
function Test-ClaudeAuthCmd {
    # 🔴**부르기 전에 있는지 본다**(2026-09-09 러너 실측으로 드러난 결함).
    #   클로드가 없는 기계에서 `& claude` 는 「그런 명령이 없다」로 **던진다**. 본문이 try 로 감싸여
    #   있어 그 순간 catch 로 튀고 스크립트가 끝난다 — 미리보기(-DryRun)가 **[2/10] 에서 멈추고**
    #   영어 오류 한 줄을 남겼다(러너 로그 실측). 사람이 보는 화면으로는 「설치가 깨졌다」로 읽힌다.
    #   ⚠맥판은 같은 자리에서 안 죽는다(없는 명령은 종료값 127 로 지나간다) — **두 OS 가 갈리던 자리다.**
    #   ★없는 것을 물으면 답은 「모른다」여야지 죽음이면 안 된다.
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { return $false }
    $h = (Invoke-ClaudeCli --help) -join "`n"
    return ($h -match '(?m)^\s*auth\s')
}

#   cys 쪽 능력도 같은 까닭으로 `--help` 로 묻는다(판본 숫자를 게이트로 쓰지 않는다).
#   묻는 것 = 자리를 열 때 「이 자리에서 무엇을 띄우는지」를 적어 두는 칸이 있는가.
#   그 칸이 있어야 컴퓨터를 껐다 켠 뒤 복원이 자비스 자리를 「무엇을 띄울지 모름」으로 건너뛰지 않는다.
#   ⚠판본에 따라 그 칸이 없다 — 없는 판본에 붙이면 자리가 아예 안 열린다(2026-09-04 실측: 0.14.29 에 없었다).
#     ★그래서 이 주석에 「지금 배포된 판본은 X」라고 적지 않는다 — 핀이 올라가는 날 그 문장만 낡는다.
#   그래서 붙이기 전에 물어본다. 한 번만 묻고 그 답을 기록 파일에 한 줄 남긴다.
#   ⚠답을 기억해 두지 않는다. 이 스크립트가 도는 동안 cys 는 **없다가 생기고 낡았다가 새로워진다** —
#   설치 전에 물어 둔 답을 설치 뒤에 그대로 쓰면 옛 판본에 대고 판정하는 셈이 된다.
#   기록은 한 줄만 남긴다(답이 바뀐 때만 또 남긴다 — 바뀌었다는 것 자체가 알 값이다).
$script:CysAgentFlag = ''    # 마지막으로 기록한 답 · '' 아직 기록 안 함
function Test-CysAgentFlag {
    $cli = if ($script:CysCli) { $script:CysCli } else { 'cys' }
    $h = ''
    if (Get-Command $cli -ErrorAction SilentlyContinue) {
        # 읽기만 하는 물음이므로 데몬을 깨우지 않는다(이 파일이 이미 쓰는 감싸개를 그대로 쓴다 —
        # 남이 켜 둔 값을 지우지 않고 되돌려 준다).
        $h = (Invoke-CysProbe $cli @('new-surface', '--help')) -join "`n"
    }
    $ans = if ($h -match '--agent') { 'yes' } else { 'no' }
    if ($ans -ne $script:CysAgentFlag) {
        $script:CysAgentFlag = $ans
        Write-Log "cys new-surface --agent supported: $ans"
    }
    return ($ans -eq 'yes')
}

# 이 컴퓨터의 cys 가 스스로 말하는 판본 한 줄(없으면 빈 글자).
function Get-CysVersionLine {
    $cli = if ($script:CysCli) { $script:CysCli } else { 'cys' }
    if (Get-Command $cli -ErrorAction SilentlyContinue) {
        return ((Invoke-CysProbe $cli @('--version')) | Select-Object -First 1)
    }
    return ''
}

# cys 가 이 컴퓨터에 있는가 — 세 가지는 서로 다른 질문이다.
#   등록  = 설치된 적이 있다   (설치 목록)
#   몸통  = 지금 실행 파일이 있다
#   명령  = 이 창에서 부를 수 있다
# 설치 목록만 보고 「있다」고 판정하면 안 된다. 지난 설치가 끝까지 못 간 컴퓨터에서 실제로 어긋난다.
# 받는 자리 점검(1-7)의 답을 사람 말로 — 「안 쟀다」와 「못 닿았다」를 가른다.
$script:InstallUrlProbe = 'unknown'   # 1-7 에서 claude.ai(설치기 주소)가 답했나: ok · fail · trust(안전 연결 실패) · unknown
function Get-DlProbeWords {
    $dl = switch ($script:DlProbe) {
        'ok'   { '설치 시작 전에는 닿았습니다(그 사이에 끊겼을 수 있습니다).' }
        'bad'  { '답은 왔지만 판번이 아니었습니다 — 회사·학교 망의 안내 화면일 수 있습니다.' }
        'fail' { '닿지 못했습니다 — 이 자리가 막혀 있습니다.' }
        default { '재지 못했습니다.' }
    }
    # installer-0343(도움 XQ9GKXWJ · MSN5EB74): 받는 자리(downloads.claude.ai)는 닿았는데 claude.ai 가 시작 전부터 실패한 기기에
    #   「설치 시작 전에는 닿았습니다」만 적어, 실제로 실패한 주소는 시작 전에도 실패였다는 사실이 가려졌다 ⇒ 실패한 주소를 먼저 말한다.
    if ($script:InstallUrlProbe -eq 'trust') { return ('claude.ai 에는 설치 시작 전에도 안전한 연결을 맺지 못했습니다 · downloads.claude.ai 는 ' + $dl) }
    if ($script:InstallUrlProbe -eq 'fail')  { return ('claude.ai 에는 설치 시작 전에도 닿지 못했습니다 · downloads.claude.ai 는 ' + $dl) }
    return $dl
}
# 예외와 그 안쪽 예외들의 글자를 한 줄로(5.1 = WebException.Status TrustFailure · 7 = 안쪽 AuthenticationException).
function Get-ErrorChainText($ex) {
    $parts = @()
    for ($e = $ex; $e; $e = $e.InnerException) {
        $parts += ([string]$e.GetType().Name + ' ' + [string]$e.Message)
        try { if ($e.Status) { $parts += [string]$e.Status } } catch { }
    }
    return ($parts -join ' | ')
}
# 안전 연결(인증서 신뢰)이 안 맺어졌다는 말인가 — 윈 한국어 5.1 실측 문구(도움 XQ9GKXWJ)와 영어·7 판의 같은 뜻.
function Test-TlsTrustWords([string]$text) {
    return ($text -match '트러스트 관계|trust relationship|TrustFailure|AuthenticationException|remote certificate is invalid|원격 인증서')
}
$script:ClaudeInstallLog = ''
# 자식 설치기가 남긴 글자의 꼬리를 화면과 환경 보고 양쪽에 붙인다(20줄) — 없으면 없다고 적는다.
function Get-ClaudeInstallLogTail([int]$N) {
    if (-not $script:ClaudeInstallLog) { return @() }
    try {
        if (-not (Test-Path -LiteralPath $script:ClaudeInstallLog)) { return @() }
        return @(Get-Content -LiteralPath $script:ClaudeInstallLog -Tail $N -ErrorAction Stop)
    } catch { return @() }
}
function Show-ClaudeInstallLogTail {
    $tail = @(Get-ClaudeInstallLogTail 20)
    if ($tail.Count -eq 0) {
        Say '     설치기가 남긴 글자: 없습니다(한 줄도 적히지 않았습니다).'
        Add-ReportLines @('', '## [2/10] 클로드 설치기가 남긴 글자', '- 없습니다(한 줄도 적히지 않았습니다).')
        return
    }
    Say '     설치기가 마지막에 한 말입니다:'
    foreach ($ln in $tail) { if (([string]$ln).Trim()) { Say ('       ' + (Redact ([string]$ln))) } }
    Add-ReportLines (@('', '## [2/10] 클로드 설치기가 남긴 글자(마지막 20줄)') + @($tail | ForEach-Object { '- ' + (Redact ([string]$_)) }))
}
# 공식 설치기가 스스로 실패를 말했는가(help-cases-1029 · 도움 KUDTUSU9 10-22 08:32 · J-PATH-01 오진).
#   그 기기는 설치기 기록 끝에 「× Installation failed」·「EBUSY: resource busy or locked」·「[claude-install error] Installation failed (exit code 1)」을
#   남겼고 파일도 없었는데, 종료 코드를 못 읽어 「깔렸는데 명령을 못 찾는다(새 창·재시작 처방)」로 떨어졌다 — 깔린 적이 없었다.
#   ⇒ 종료 코드가 아니라 **설치기가 한 말**로 가른다. 돌려주는 것 = '' 실패 표지 없음 · 'busy' 다른 프로그램이 임시 폴더를 쥐고 있었다 · 'failed' 그 밖.
function Get-ClaudeInstallFailKind {
    $tail = (@(Get-ClaudeInstallLogTail 60) | ForEach-Object { [string]$_ }) -join "`n"
    if ($tail -notmatch 'Installation failed') { return '' }
    if ($tail -match 'EBUSY|EPERM|resource busy or locked|being used by another process') { return 'busy' }
    return 'failed'
}
# installer-0343(도움 XQ9GKXWJ · MSN5EB74 09-30 · J-DL-07 부분 오진): 공식 설치기가 「SSL/TLS 보안 채널에 대한 트러스트 관계를 설정할 수 없습니다」로
#   끝났고 1-7 에서도 claude.ai 만 실패였다(github·downloads 는 정상 ⇒ 시계 문제가 아닐 가능성이 크다). 「서버에 못 닿음」이 아니라
#   **claude.ai 한 곳과 안전한 연결이 안 맺어진 것** — 회사·학교·기관 망이나 보안 프로그램이 그 주소를 막을 때의 모양이다.
#   판정 = 설치기가 남긴 글자(끝 60줄) 또는 1-7 의 claude.ai 실패가 안전 연결 실패였는가.
function Test-ClaudeTlsTrustFail {
    if ($script:InstallUrlProbe -eq 'trust') { return $true }
    return (Test-TlsTrustWords ((@(Get-ClaudeInstallLogTail 60) | ForEach-Object { [string]$_ }) -join "`n"))
}
function Write-ClaudeTlsTrustFailed([string]$facts) {
    Write-Log ('J-NET-04 by: tls-trust probe=' + $script:InstallUrlProbe)
    Say '[2/10] 이 인터넷에서 claude.ai 와 안전한 연결을 맺지 못해 클로드 설치기를 받지 못했습니다(클로드 파일도 생기지 않았습니다).'
    Write-JCode 'J-NET-04' 'claude.ai 와 안전한 연결을 맺지 못했습니다'
    Say '     회사·학교·기관 인터넷이나 보안 프로그램이 이 주소를 막아 둘 때 흔히 이렇게 됩니다.'
    Set-NextStepRerun '휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤, 아래 「다시 하시는 법」대로 다시 실행해 주십시오. 회사·학교 컴퓨터라면 전산 담당자께 claude.ai 접속이 막혀 있는지 여쭈어 보셔도 됩니다.'
    if ($facts) { Say $facts }
    Say ('     처음 점검 결과: ' + (Get-DlProbeWords))
    Show-ClaudeInstallLogTail
    $script:ShowRerun = $true
}
# 공식 설치기 실패(J-INST-01) — 종료 코드를 읽은 갈래와 못 읽은 갈래가 같은 말을 하게 한 자리에서 한다.
function Write-ClaudeInstallFailed([string]$kind, [string]$facts) {
    Write-Log ('J-INST-01 by: vendor-said-failed kind=' + $kind)
    Say '[2/10] 클로드 공식 설치기가 설치를 끝내지 못했다고 알려 왔습니다(클로드 파일도 생기지 않았습니다).'
    Write-JCode 'J-INST-01' '클로드 공식 설치기가 설치를 끝내지 못했습니다'
    if ($kind -eq 'busy') {
        Say '     설치기가 쓰려던 임시 폴더를 다른 프로그램이 잠깐 쥐고 있었습니다 — 백신 검사나, 앞서 열어 둔 다른 설치 창일 때가 많습니다.'
        Set-NextStepRerun '열려 있는 다른 PowerShell 창을 모두 닫고 1분쯤 기다리신 뒤, 아래 「다시 하시는 법」대로 다시 실행해 주십시오. 두 번째도 같으면 컴퓨터를 한 번 다시 시작하신 뒤 다시 실행해 주십시오.'
    } else {
        Set-NextStepRerun '아래 「다시 하시는 법」대로 한 번 더 실행해 주십시오. 두 번째도 같으면 이 화면을 사진으로 남겨 보내 주십시오.'
    }
    if ($facts) { Say $facts }
    Show-ClaudeInstallLogTail
    $script:ShowRerun = $true
}
# 설치 목록 값 → 경로. Tauri 설치기는 InstallLocation·DisplayIcon·UninstallString 에 큰따옴표를 글자로 넣어 쓴다(모든 기기의 정상 값).
#   ⇒ 따옴표를 벗기고 환경변수를 푼다 — 제거기 reset-clean.ps1 의 같은 값 읽기와 같은 규칙(0.3.38 · 윈 결함 묶음 ⓑ).
function Get-RegPathValue($v) {
    if ($null -eq $v) { return '' }
    $x = ([string]$v).Trim().Trim('"')
    if (-not $x) { return '' }
    return [Environment]::ExpandEnvironmentVariables($x)
}
# 실행 파일에 적힌 판(PE 판 정보 · ProductVersion) — 못 읽으면 ''. 우리 발행물은 cys.exe·cysd.exe·cys-app.exe 셋 다 앱 판과 같다
#   (1.1.6 발행 자산 · 1.1.7 빌드 실측 · 0.3.38).
function Get-CysExeVersion($path) {
    try { return [string](Get-Item -LiteralPath $path -ErrorAction Stop).VersionInfo.ProductVersion } catch { return '' }
}
# 프로그램 파일 셋(명령줄 · 데몬 · 창)이 한 폴더에 다 있는가.
function Test-CysDirHasBins($dir) {
    if (-not $dir) { return $false }
    foreach ($n in @('cys.exe', 'cysd.exe', 'cys-app.exe')) { if (-not (Test-Path -LiteralPath (Join-Path $dir $n))) { return $false } }
    return $true
}
function Test-CysBody {
    # 0.3.38(윈 결함 묶음 ⓑ): 설치 목록의 말이 아니라 **파일**로 정한다.
    #   ⑴ 항목은 이름이 정확히 cysr → cys → 그 밖(이름에 cys) 순서로 보고, 가리키는 폴더(따옴표·환경변수 푼 값)에 cys.exe 가 실제로 있을 때만 채택한다
    #      — 앞 판은 첫 항목의 값을 따옴표째 보아 늘 건너뛰었고, 없는 폴더를 가리키는 항목의 판번을 그대로 믿었다(09-30 노트북).
    #   ⑵ 항목이 다 버려지면 기본 자리를 차례로 보되 채택 조건은 cys.exe 실재(앞 판 = 아무 *.exe 첫 것 → uninstall.exe 만 남은 폴더도 본체로 보았다).
    #   Reg = 채택한 항목 · 없으면 첫 항목(설치 목록에만 남은 흔적 판정 CysBodyMissing 이 이것을 본다).
    $entries = @()
    try {
        $entries = @(Get-ChildItem 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
                             'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
                             'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall' -ErrorAction SilentlyContinue |
               Get-ItemProperty -ErrorAction SilentlyContinue |
               Where-Object { $_.DisplayName -and $_.DisplayName -match 'cys' })
    } catch { $entries = @() }
    $ordered = @(@($entries | Where-Object { $_.DisplayName -eq 'cysr' }) + @($entries | Where-Object { $_.DisplayName -eq 'cys' }) +
                 @($entries | Where-Object { ($_.DisplayName -ne 'cysr') -and ($_.DisplayName -ne 'cys') }))
    $reg = $null; $path = ''
    foreach ($e in $ordered) {
        $d = Get-RegPathValue $e.InstallLocation
        if ($d -and (Test-Path -LiteralPath ([System.IO.Path]::Combine($d, 'cys.exe')) -ErrorAction SilentlyContinue)) { $reg = $e; $path = $d; break }   # 없는 드라이브여도 오류 0(Join-Path 는 드라이브부터 찾다 멈춘다)
    }
    # 고르지 않은 항목(이름 · 판 · 가리키는 폴더 · 그 폴더의 cys.exe 유무) — [6/10] 이 기록에 한 줄 남긴다(화면 0 · 진단 전용)
    $skipped = @($ordered | Where-Object { -not [object]::ReferenceEquals($_, $reg) } | ForEach-Object {
        $d = Get-RegPathValue $_.InstallLocation
        # 없는 드라이브여도 오류를 내지 않게 경로는 .NET 으로 잇고 조회 실패는 'no' 로만 적는다(진단 전용 · 다른 호출자의 화면에 오류 0)
        $ex = 'no'; if ($d) { try { if (Test-Path -LiteralPath ([System.IO.Path]::Combine($d, 'cys.exe')) -ErrorAction Stop) { $ex = 'yes' } } catch { $ex = 'unread' } }
        [string]$_.DisplayName + ' ' + [string]$_.DisplayVersion + ' loc=' + (Redact $d) + ' cys.exe=' + $ex
    })
    if (-not $path) {
        # 기본 설치 자리는 사용자 폴더 안이다(관리자 권한이 필요 없는 이유가 이것이다).
        foreach ($r in @((Join-Path $env:LOCALAPPDATA 'cys'), (Join-Path $env:LOCALAPPDATA 'Programs\cys'), (Join-Path $env:ProgramFiles 'cys'))) {
            if ($r -and (Test-Path -LiteralPath (Join-Path $r 'cys.exe'))) { $path = $r; break }
        }
        if ($ordered.Count -gt 0) { $reg = $ordered[0] }
    }
    # 명령줄로 쓰는 것은 cys.exe 다. 설치기가 실행 경로를 등록하지 않으므로 전체 경로로 부른다.
    $body = [bool]$path; $cli = ''
    if ($body) { $cli = Join-Path $path 'cys.exe' }
    return [pscustomobject]@{ Reg = $reg; Body = $body; Path = $path; Cli = $cli; Skipped = $skipped; Chosen = $(if ($reg) { [string]$reg.DisplayName + ' ' + [string]$reg.DisplayVersion } else { '' }) }
}
# 이번 설치 자리(조용한 설치의 /D 값) — 0.3.38(윈 결함 묶음 ⓒ).
#   ⑴ cysr 항목이 가리키고 그 폴더에 프로그램 파일 셋이 있으면 그 폴더(사용자가 다른 폴더를 골라 제대로 깐 기기 = 두 번째 설치 방지)
#      — 단 그 폴더가 글자 그대로 %LOCALAPPDATA%\cysr 이면 ⑵(설치기 훅이 /D 와 무관하게 그 값을 %LOCALAPPDATA%\cys 로 옮긴다).
#   ⑵ 그 밖 전부 = %LOCALAPPDATA%\cys(기본 데몬 상태 폴더 · 관리자 권한 불요). 옛 판이 다른 자리에 있어도 그 자리로 깔지 않는다(권한·상태 폴더).
#   ★/D 가 있으면 설치기는 「설치 자리 기억」(Software\cysjavis\*) 을 읽지 않는다 — 09-30 노트북은 그 값(C:\Users\cys)에 끌려가 설치가 안 됐다.
function Get-CysInstallTarget {
    $def = Join-Path $env:LOCALAPPDATA 'cys'
    $b = Test-CysBody
    # cysr 항목이 **가리키는 폴더**가 곧 본체 폴더일 때만(항목이 빈 폴더를 가리키고 본체는 고정 후보에서 찾은 경우는 제외)
    if ($b.Body -and $b.Reg -and ($b.Reg.DisplayName -eq 'cysr') -and (Test-CysDirHasBins $b.Path) -and
        ((Get-RegPathValue $b.Reg.InstallLocation).TrimEnd('\', '/') -ieq ([string]$b.Path).TrimEnd('\', '/'))) {
        if ($b.Path.TrimEnd('\', '/') -ine (Join-Path $env:LOCALAPPDATA 'cysr')) { return $b.Path }
    }
    return $def
}
# 설치 자리 기억(HKCU\Software\cysjavis\cys 기본값) 정리 — 0.3.38(윈 결함 묶음 · 09-30 노트북 뒤처리).
#   [6/10] 이 본체 폴더를 확정한 뒤, 옛 이름 기억 값이 그 폴더와 다르고 그 자리에 cys.exe 가 없으면 그 키를 지운다.
#   까닭: 설치기 훅은 새 이름 기억(\cysr)이 비어 설치 자리가 기본값일 때 이 옛 값으로 설치 자리를 옮긴다 — 쓸 수 없는 자리를 가리킨 채
#   남아 있으면 /D 없이 설치 파일을 부르는 길(앱 안 업데이트 = /P /R /UPDATE)이 그 자리로 끌려갈 수 있다. 설치기 훅도 같은 키를
#   「설치 자리와 같을 때」 지운다(같은 설계 의도). ⚠새 이름 기억(\cysr)은 손대지 않는다.
#   그 자리를 **못 읽으면**(권한 등) 지우지 않는다 — 「없음」(없는 파일·없는 드라이브)과 「못 읽음」을 예외 종류로 가른다.
#   지우기 전 값은 설치 기록에 한 줄 남긴다(되돌리기 = 그 값을 같은 키의 기본값으로 다시 쓰기). 실패해도 설치 결과는 바꾸지 않는다.
function Get-CysInstallMemory {
    # 돌려주는 것 = 기본값 글자(빈 값이면 '') · 키가 없으면 $null
    try { return [string]((Get-Item -LiteralPath 'HKCU:\Software\cysjavis\cys' -ErrorAction Stop).GetValue('')) } catch { return $null }
}
function Remove-CysInstallMemory { Remove-Item -LiteralPath 'HKCU:\Software\cysjavis\cys' -Recurse -Force -ErrorAction Stop }
function Clear-CysStaleInstallMemory([string]$dir) {
    try {
        $raw = Get-CysInstallMemory
        $mem = Get-RegPathValue $raw
        if (-not $mem) { return 'none' }
        if ($mem.TrimEnd('\', '/') -ieq ([string]$dir).TrimEnd('\', '/')) { return 'same' }
        try {
            # Join-Path 는 없는 드라이브에서 먼저 멈춘다 — 경로 잇기는 .NET 으로
            [void](Get-Item -LiteralPath ([System.IO.Path]::Combine($mem, 'cys.exe')) -Force -ErrorAction Stop)   # -Force = 숨김·시스템 파일도 「있음」으로 본다
            Write-Log ('install memory \cys kept (cys.exe there): ' + (Redact $raw)); return 'kept'
        } catch [System.Management.Automation.ItemNotFoundException] {
        } catch [System.Management.Automation.DriveNotFoundException] {
        } catch { Write-Log ('install memory \cys kept (unread): ' + (Redact $raw) + ' · ' + $_.Exception.GetType().Name); return 'unread' }
        # 되돌리기용 원래 값을 먼저 적는다 — 못 적었으면 지우지 않는다
        if (-not (Write-LogChecked ('install memory \cys removed · was=' + (Redact $raw) + ' · body=' + (Redact $dir)))) { return 'nolog' }
        Remove-CysInstallMemory
        return 'removed'
    } catch { Write-Log ('install memory \cys not removed: ' + $_.Exception.Message); return 'fail' }
}
# ── 옛 판 안내 (2026-09-16) ─────────
#   0.14.x 로 깔린 cys 는 앱 안 업데이트가 안 된다(서명 열쇠가 바뀌었다) — 설치기가 새 판으로 다시 깐다.
#   ★묻지 않는다 · 막지 않는다 — 한 줄 알리고 그대로 간다(사람 손 0). 판본을 못 읽으면 아무 말도 하지 않는다.
function Show-OldCysNote {
    try {
        $v = Get-CysInstalledVersion (Test-CysBody)
        if ($v -match '^0\.14\.') {
            Say ("     깔려 있는 cysr $v 는 앱 안에서 업데이트할 수 없는 옛 판입니다 — 이번 설치에서 새 판($CysDisplayName $CysVersion)으로 다시 설치합니다(하실 일은 없습니다).")
            Write-Log ("old cys: $v -> reinstall $CysVersion")
        }
    } catch { }
}
# 설치된 cys 의 판본 (v0.3.18) — 설치 목록의 판본 칸이 먼저, 없으면 실행 파일에 적힌 판본. 명령은 부르지 않는다(데몬을 깨울 수 있다).
#   돌려주는 것 = '0.14.36' 모양 · 못 읽으면 ''.
function Get-CysInstalledVersion($b) {
    # 0.3.38(윈 결함 묶음 ⓑ): **파일의 판이 먼저**다 — 설치 목록은 없는 폴더를 가리키며 새 판번을 말할 수 있다(09-30 노트북 「cysr 1.1.6」 = 파일 0 개).
    #   등록 판번은 파일 판을 못 읽을 때만, 그 항목이 본체 폴더를 가리킬 때만 쓴다.
    $raw = ''
    if ($b.Cli) { $raw = Get-CysExeVersion $b.Cli }
    if (-not $raw) {
        try { if ($b.Reg -and $b.Reg.DisplayVersion -and ((Get-RegPathValue $b.Reg.InstallLocation) -eq $b.Path)) { $raw = [string]$b.Reg.DisplayVersion } } catch { }
    }
    $m = [regex]::Match($raw, '\d+\.\d+\.\d+')
    if ($m.Success) { return $m.Value }
    return ''
}

# 🔴v0.3.18 (결정 2026-09-15 19:4x) — 「판번이 같아도 실제 내용이 바뀌었으면 업데이트해야 한다」.
#   판번 대조만으로 건너뛰면 같은 판번으로 다시 발행한 파일(내용이 다른 빌드)이 그 기기에 영영 안 닿는다.
#   ⇒ 건너뜀 = 「같은 판 AND 핀 지문 일치」일 때만. 설치 도우미가 cys 를 깔고 나면 설치 자리에 표지 한 장을 둔다:
#      { 이번 핀의 설치 파일 지문 · 그때 깔린 cys.exe 의 실측 지문 }. 다음 실행은 ⑴표지의 핀 지문 = 지금 핀 ⑵지금 cys.exe 실측 지문 = 표지 값
#      둘 다일 때만 「같은 내용」으로 본다. 표지가 없거나(다른 경로로 깐 cys · v0.3.17 이전) 못 재면 「같다고 확인 못 함」 → 다시 받아 덮어 깐다.
#   ⚠표지는 설치 자리(프로그램 폴더)에 둔다 — 작업 폴더에 두면 재설치(-KeepApp)가 작업 폴더를 지워 매번 다시 받는다(② 건너뜀이 죽는다).
#   돌려주는 것 = 'match' · 'no-stamp' · 'stamp-unreadable' · 'pin-changed' · 'exe-unmeasured' · 'exe-changed'
function Get-CysPinStampPath($b) {
    if ($b -and $b.Path) { return (Join-Path $b.Path 'jarvis-cys-pin.json') }
    return ''
}
function Get-CysContentState($b) {
    $sp = Get-CysPinStampPath $b
    if (-not $sp -or -not (Test-Path -LiteralPath $sp)) { return 'no-stamp' }
    $st = $null
    try { $st = Get-Content -LiteralPath $sp -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop } catch { $st = $null }
    if ($null -eq $st) { return 'stamp-unreadable' }
    if ([string]$st.setup_sha256 -cne [string]$CysWinSha256) { return 'pin-changed' }
    $exeSha = $null
    if ($b.Cli) { $exeSha = Get-CysFileSha256 $b.Cli }
    if ($null -eq $exeSha) { return 'exe-unmeasured' }
    if ($exeSha -cne ([string]$st.exe_sha256).ToLower()) { return 'exe-changed' }
    return 'match'
}
function Save-CysPinStamp($b) {
    # 설치를 확인한 뒤에만 부른다 · 못 적어도 설치는 막지 않는다(다음 실행이 한 번 더 받을 뿐)
    if ($Mode -eq 'dry') { return $false }
    $sp = Get-CysPinStampPath $b
    $exeSha = $null
    if ($b -and $b.Cli) { $exeSha = Get-CysFileSha256 $b.Cli }
    if (-not $sp -or ($null -eq $exeSha)) { Write-Log 'cys pin stamp: not written (cys.exe 지문을 못 쟀다)'; return $false }
    $o = [ordered]@{ version = $CysVersion; setup_sha256 = $CysWinSha256; exe_sha256 = $exeSha; installer_version = $InstallerVersion; at = (Get-Date -Format o) }
    try { Write-TextNoBom $sp ($o | ConvertTo-Json); Write-Log ('cys pin stamp: written v' + $CysVersion + ' exe=' + $exeSha.Substring(0, 12)); return $true }
    catch { Write-Log ('cys pin stamp: write failed - ' + $_.Exception.Message); return $false }
}

# 🔴v0.3.18 — SmartScreen 손 1(「추가 정보 → 실행」)을 없애는 자리. 채택(2026-09-15) = 웹 표식(Zone.Identifier) 제거 · **지문 대조 통과 뒤에만**.
#   ⛔이 함수는 지문이 핀과 같다고 확인한 줄 바로 뒤에서만 부른다 — 확인 전에 표식을 지우면 모르는 파일의 경고까지 지운다(보안 경계 = 검증이 먼저).
#   ⚠받은 방식에 따라 표식이 아예 없을 수 있다(브라우저가 아닌 받기) — 그때는 지울 것이 없다고 기록만 한다(실기 기록으로 손 1 의 원인을 가른다).
function Test-WebMark($path) {
    try { return [bool](Get-Item -LiteralPath $path -Stream 'Zone.Identifier' -ErrorAction Stop) } catch { return $false }
}
function Clear-WebMark($path, $what) {
    if ($Mode -eq 'dry') { return 'dry' }
    $leaf = Split-Path -Leaf $path
    if (-not (Test-WebMark $path)) { Write-Log ('motw: none on ' + $leaf + ' (' + $what + ')'); return 'none' }
    try {
        Unblock-File -LiteralPath $path -ErrorAction Stop
        Write-Log ('motw: removed after sha256 match - ' + $leaf + ' (' + $what + ')')
        return 'removed'
    } catch {
        Write-Log ('motw: remove failed - ' + $leaf + ' - ' + $_.Exception.Message)
        return 'failed'
    }
}

$Rows = New-Object System.Collections.ArrayList
function Add-Row($num, $what, $value, $enum, $note) {
    [void]$Rows.Add([pscustomobject]@{ Num=$num; What=$what; Value=$value; Enum=$enum; Note=$note })
}

$script:ClaudeOk    = $false
$script:LoggedIn    = $false
$script:CysPresent  = $false
$script:CysAppFound = $false
$script:IsAdmin     = $false
$script:CysBodyMissing = $false
$script:BlockedStep = ''
$script:DaemonTemporary = $false
# 자동 시작 등록 실측값(Get-CysAutoStartState 가 채운다). 재기 전에는 **'unknown'** 이다 —
#   ⛔안 재고 'no' 로 두면 그것이 곧 「모른다를 없다로 바꿔 말하는」 그 사고다.
$script:AutoStartState = 'unknown'
# 🔴우리가 **홈 폴더에 새로 넣은** 신뢰 키의 목록(설정파일, 키). 제거기가 이 목록만 되돌린다 —
#   목록에 없는 키는 참가자의 것이므로 손대지 않는다(1차 검토 REVISE ④). 형식은 TSV 다: 두 OS 가 같은
#   파일을 읽고 쓰는데 한쪽에는 JSON 도구가 없을 수 있기 때문이다(맥 깨끗한 기계에 jq 가 없다).
$script:TrustSeeded = @()
$script:TrustJournalFailed = $false
$script:TrustRollbackState = ''   # verified(도로 뺐다) · kept(키가 남았다) · unknown(확인 못 했다)
$TrustSeedFile = Join-Path $JarvisHome 'trust-seed.tsv'
# 🔴**우리가 만든 폴더라는 표식**(2차 검토 N3 확정 2026-09-10). 제거기는 이 표식이 있을 때만 작업 폴더를
#   재귀로 지운다 — JARVIS_HOME 은 환경변수라 무엇이든 들어올 수 있고, 검사 없이 지우면
#   사용자 홈이나 드라이브 루트가 통째로 사라진다(되돌릴 수 없다).
$JarvisOwnerFile = Join-Path $JarvisHome '.jarvis-owned'
$JarvisOwnerMark = 'jarvis-installer-owned v1'
$JarvisHomeBaseName = 'install-jarvis'
# 🔴구판 폴더 이관 (v0.3.10 · 실제 노트북에서 겪은 일 2026-09-10 · 맥판과 같은 규칙).
#   구판(v0.3.7)이 만든 %USERPROFILE%\install-jarvis 에는 표식이 없다(표식은 그 뒤에 생겼다) ⇒
#   새 판이 규칙대로 거부했고 사람이 손으로 폴더를 지워야 했다. **우리 구판 지문**일 때만,
#   무엇이 들었는지 보여 드리고 사람이 「지웁니다」라고 한 번 쳐야 지운다. ⛔자동 삭제는 없다.
$JarvisOldNames = @('bootstrap.log','env-report.md','install-directive.md','trust-seed.tsv','wake.sh','wake.ps1','dl','backup','.jarvis-owned')
$JarvisOldSign  = @('install-directive.md','env-report.md','bootstrap.log')
function Test-JarvisHomeIsLink {
    # 🔴그 자리 **자신**이 이음줄(junction·symlink)인가. 5.1 의 `Remove-Item -Recurse` 는 이음줄을
    #   타고 들어가 **가리키던 자리 안엣것**을 지운다(지우개가 그 때문에 고쳐졌다).
    #   우리는 작업 폴더를 이음줄로 만들지 않으므로, 이음줄이면 언제나 「우리 것이 아니다」.
    try {
        $it = Get-Item -LiteralPath $JarvisHome -Force -ErrorAction Stop
        return [bool]($it.Attributes -band [IO.FileAttributes]::ReparsePoint)
    } catch { return $false }
}
function Test-JarvisHomePresent {
    # `Test-Path` 는 **끊어진 이음줄**에 $false 를 낸다 ⇒ 그것을 「자리를 못 만들었다(권한)」로
    #   말하면 사람이 엉뚱한 것을 고치러 간다(맥은 `-L` 로 갈라 「폴더가 아닌 것」이라 말한다).
    if (Test-Path -LiteralPath $JarvisHome) { return $true }
    try { $null = Get-Item -LiteralPath $JarvisHome -Force -ErrorAction Stop; return $true } catch { return $false }
}
function Test-JarvisOwnerMark {
    # ★다시 읽는다 — 경합 갈래에서는 「아까 읽은 값」이 이미 낡았다.
    if (-not (Test-Path -LiteralPath $JarvisOwnerFile)) { return $false }
    try {
        $mk = Get-Content -LiteralPath $JarvisOwnerFile -Raw -Encoding UTF8 -ErrorAction Stop
        return ($null -ne $mk -and $mk.Contains($JarvisOwnerMark))
    } catch { return $false }
}
function Get-HomeEntries {
    # 폴더 안 항목. **못 세면 $null** — 빈 목록과 구분한다(「비었다」와 「못 세었다」를 한 칸에 담지 않는다).
    #   ★이름이 아니라 **항목**을 돌려준다 — 이음줄인지(ReparsePoint)를 부르는 쪽이 물어야 하기 때문이다.
    try { return ,@(Get-ChildItem -LiteralPath $JarvisHome -Force -ErrorAction Stop) } catch { return $null }
}
function Test-OldLayout {
    # 🔴🔴**이음줄(junction·symlink)이 섞여 있으면 우리 구판이 아니다**(자기 교차 검토 2026-09-11).
    #   `Remove-Item -Recurse` 는 5.1 에서 이음줄을 뚫고 **가리키던 자리 안엣것**을 지운 적이 있다
    #   (지우개가 그 때문에 고쳐졌다). 우리가 만드는 것 중 이음줄은 없으므로 잃는 것도 없다.
    $names = Get-HomeEntries
    if ($null -eq $names) { return $false }          # 못 셌으면 우리 것이라고 하지 않는다
    $sign = $false
    foreach ($it in $names) {
        if ($it.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
        if ($JarvisOldNames -notcontains $it.Name) { return $false }
        if ($JarvisOldSign -contains $it.Name) { $sign = $true }
    }
    return $sign                                      # 빈 폴더는 지문이 아니다(5차 검토 결정 유지)
}
function Test-HumanPresent {
    # 사람이 있는지는 **물어봐서** 안다 — 입력이 딴 데로 이어져 있으면 묻지 않는다.
    try { if ([Console]::IsInputRedirected) { return $false } } catch { return $false }
    try { return [Environment]::UserInteractive } catch { return $false }
}
function Deny-JarvisHome($why, $nextStep) {
    Write-Host ("작업 폴더로 쓸 수 없는 자리입니다: " + $JarvisHome)
    Write-Host ("     까닭: " + $why)
    Write-Host ("     진단 코드: J-HOME-01 — 이 도구가 만들고 지우는 폴더의 이름은 「" + $JarvisHomeBaseName + "」 하나입니다")
    $script:JCode = 'J-HOME-01'
    $script:NextStep = $nextStep
    $script:ShowRerun = $true
    exit 3
}
function Deny-CannotMakeHome {
    Write-Host ("자리를 만들지 못했습니다: " + $JarvisHome)
    Write-Host '     진단 코드: J-PERM-01 — 파일이나 폴더를 쓸 권한이 없습니다(공간 부족·백신 차단도 같은 모양입니다)'
    $script:JCode = 'J-PERM-01'
    $script:NextStep = '회사·학교에서 관리하는 컴퓨터면 담당자에게 문의해 주십시오. 개인 컴퓨터면 저장 공간과 백신 알림을 확인해 주십시오.'
    exit 3
}
function New-JarvisHomeNow {
    # $true = 우리가 방금 만들었다. ★`New-Item` 은 **이미 있으면 실패한다**(-Force 를 붙이지 않는다) —
    #   그 실패가 곧 「우리가 만든 자리가 아니다」라는 신호다. 만들기와 알리기가 한 동작이라 사이가 없다.
    # 🔴**부모는 미리 만든다**(교차 검토 2차 NEW · 2026-09-11 · 맥판 `mkdir -p "$parent"` 와 짝).
    #   맥은 부모를 `-p` 로 만들고 마지막 마디만 원자적으로 만든다. 윈에도 같은 두 걸음을 명시한다 —
    #   부모가 없을 때 어떻게 되는지를 **글로 못박아** 두 OS 가 같은 것을 하게 한다(러너 축으로도 잰다).
    $parent = Split-Path -Parent $JarvisHome
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        try { New-Item -ItemType Directory -Path $parent -Force -ErrorAction Stop | Out-Null } catch { return $false }
    }
    try { New-Item -ItemType Directory -Path $JarvisHome -ErrorAction Stop | Out-Null; return $true }
    catch { return $false }
}
function Invoke-OldHomeCleanup {
    # $true = 사람이 허락해 지웠다 · $false = 지우지 않았다
    if ($Mode -ne 'full') { return $false }           # 보기만 하는 판에서는 바깥을 바꾸지 않는다
    if (-not (Test-HumanPresent)) { return $false }
    if (-not (Test-OldLayout)) { return $false }
    Write-Host ''
    # ★사람에게는 **실제 자리**를 보여 준다(상대 경로로 들어오면 화면 글자만으로는 어디인지 모른다).
    $full = $JarvisHome
    try { $full = (Get-Item -LiteralPath $JarvisHome -Force -ErrorAction Stop).FullName } catch { }
    Write-Host ("그 자리에 예전 판이 만든 작업 폴더가 있습니다: " + (Redact $full))
    Write-Host '     안에 있는 것(이 도구가 만드는 이름뿐입니다):'
    foreach ($it in (Get-HomeEntries)) { Write-Host ("       · " + $it.Name) }
    Write-Host '     이 폴더를 지우고 새로 만들면 그대로 이어서 설치합니다. 되돌릴 수 없습니다.'
    $answer = Read-Host '계속하려면 「지웁니다」 라고 입력해 주십시오(그만두시려면 그냥 Enter)'
    if ($answer -ne '지웁니다') { Write-Host '     그만둡니다 — 아무것도 지우지 않았습니다.'; return $false }
    try { Remove-Item -LiteralPath $JarvisHome -Recurse -Force -ErrorAction Stop } catch { }
    if (Test-Path -LiteralPath $JarvisHome) { Write-Host '     그 폴더를 지우지 못했습니다.'; return $false }
    Write-Host '     예전 작업 폴더를 지웠습니다.'
    return $true
}

function Invoke-DetectStage1 {
    #   상태 변수들이 켜지기만 하고 꺼지지 않으면 앞 호출의 `$true` 잔재가 남아 틀린 ok 를 낸다.
    #   ⇒ 매 호출 시작에서 끈다. 아래 각 행이 다시 켠다.
    $script:ClaudeOk    = $false
    $script:LoggedIn    = $false
    $script:CysPresent  = $false
    $script:CysAppFound = $false
    $script:CysBodyMissing = $false

    # 1-1 OS·아키텍처
    $arch = $env:PROCESSOR_ARCHITECTURE
    $is64 = [Environment]::Is64BitOperatingSystem
    if ($arch -and $is64) {
        Add-Row '1-1' 'OS·아키텍처' "Windows · $arch · 64bit=$is64" 'ok' '-'
    } elseif ($arch -and -not $is64) {
        Add-Row '1-1' 'OS·아키텍처' "Windows · $arch · 64bit=false" 'failed' '공식 설치기가 32비트 윈도우를 거부한다 — 여기서 멈추는 것이 맞다'
    } else {
        Add-Row '1-1' 'OS·아키텍처' '-' 'failed' 'PROCESSOR_ARCHITECTURE 가 비어 있다'
    }

    # 1-2 클로드가 깔렸는가·판본  자동 판올림이 도므로 판본을 게이트로 쓰지 않는다
    $cmd = Get-Command claude -ErrorAction SilentlyContinue
    if ($cmd) {
        $cver = (Invoke-ClaudeCli --version | Select-Object -First 1)
        if ($cver -and (Test-ClaudeAuthCmd)) {
            $script:ClaudeOk = $true
            Add-Row '1-2' '클로드 판본' $cver 'ok' (Redact $cmd.Source)
        } elseif ($cver) {
            #   있다고 쓸 수 있는 것은 아니다. 윈도우도 같은 형태가 가능하다(전역 설치·낡은 판본).
            $script:ClaudeOk = $false
            Add-Row '1-2' '클로드 판본' $cver 'blocked' "낡음 — 판올림이 필요하다($(Redact $cmd.Source) · 로그인 명령을 모르는 판본)"
        } else {
            Add-Row '1-2' '클로드 판본' '-' 'failed' '명령은 있는데 판본을 못 읽었다'
        }
    } else {
        $probeClaude = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
        if (Test-Path $probeClaude) {
            Add-Row '1-2' '클로드 판본' '-' 'blocked' "파일은 있는데 **이 창의 PATH 에서 안 잡힌다**($(Redact $probeClaude)) — [2/10] 이 사용자 PATH 에 등록하고 이 창에서도 잡히게 한다"
        } else {
            Add-Row '1-2' '클로드 판본' '-' 'unknown' 'claude 명령이 없다 (설치 전 정상값)'
        }
    }

    # 1-3 로그인·구독  나머지 칸(email·orgId·orgName·projectsDirectory)은 옮기지 않는다
    if ($cmd -and -not (Test-ClaudeAuthCmd)) {
        # 여기서 `auth status` 를 부르면 그 문자열이 질문으로 나간다(모델 호출 1회). 부르지 않는다.
        Add-Row '1-3' '로그인·구독' '-' 'unknown' '이 판본은 로그인 확인 명령을 모른다 — 판올림 뒤에 다시 본다'
    } elseif ($script:ClaudeOk) {
        $auth = (Invoke-ClaudeCli auth status) -join "`n"
        $logged = [regex]::Match($auth, '"loggedIn"\s*:\s*(true|false)').Groups[1].Value
        $sub    = [regex]::Match($auth, '"subscriptionType"\s*:\s*"([^"]*)"').Groups[1].Value
        if ($logged -eq 'true') {
            $script:LoggedIn = $true
            Add-Row '1-3' '로그인·구독' "loggedIn=true · subscriptionType=$(if($sub){$sub}else{'미상'})" 'ok' '나머지 칸은 옮기지 않는다'
        } elseif ($logged -eq 'false') {
            Add-Row '1-3' '로그인·구독' 'loggedIn=false' 'blocked' '사람이 승인 클릭을 해야 한다'
        } else {
            Add-Row '1-3' '로그인·구독' '-' 'unknown' '이 컴퓨터에서는 아직 확인하지 못했습니다'
        }
    } else {
        Add-Row '1-3' '로그인·구독' '-' 'unknown' '클로드가 아직 없다'
    }

    # 1-4 cys 가 이미 있는가  깨끗한 기계의 정상값은 「없음」이다
    $cysCmd = Get-Command cys -ErrorAction SilentlyContinue
    if ($cysCmd) { $script:CysPresent = $true }
    # 세 축은 서로 다른 질문에 답한다 — 한 곳에서 만들어 모두가 같은 값을 본다
    $cysInfo = Test-CysBody
    $cysReg  = $cysInfo.Reg
    if ($cysReg) { $script:CysAppFound = $true }
    $cysBody = if ($cysInfo.Body) { '있음' } else { '없음' }
    $cysApp = if ($cysReg) { "등록=있음($($cysReg.DisplayVersion)) · 몸통=$cysBody" } else { '없음' }
    $cysOnboard = if (Test-Path (Join-Path $env:USERPROFILE '.cys')) { '있음' } else { '없음' }
    # 값 칸에 세 축을 모두 적는다 — 판정이 ok 라도 사람이 어긋남을 볼 수 있어야 한다(맥판과 같은 형태).
    $cysVal = "(앱=$cysApp · 명령=$(if($cysCmd){Redact $cysCmd.Source}else{'없음'}) · 계정 준비=$cysOnboard)"
    # 순서가 중요하다 — 「등록만 남음」을 맨 앞에서 잡지 않으면 아래 「온보딩 있음」 갈래가 그것을 ok 로 삼킨다
    if ($cysReg -and $cysBody -eq '없음' -and -not $cysCmd) {
        Add-Row '1-4' 'cysr 상태' "등록만 남음 $cysVal" 'blocked' '**설치 목록에는 있는데 프로그램 실체가 없다** — 지난 설치가 끝까지 못 갔거나 지워졌다. **재설치로 풀린다**(다음 단계에서 합니다)'
    } elseif ($cysApp -eq '없음' -and -not $cysCmd -and $cysOnboard -eq '없음') {
        Add-Row '1-4' 'cysr 상태' "없음 $cysVal" 'ok' '깨끗한 기계의 정상값이다 (고장 아님)'
    } elseif ($cysOnboard -eq '있음' -and ($cysBody -eq '있음' -or $cysCmd)) {
        Add-Row '1-4' 'cysr 상태' "앱+온보딩 $cysVal" 'ok' '이 계정에 이미 자리를 잡았다'
    } elseif ($cysBody -eq '있음' -or $cysCmd) {
        Add-Row '1-4' 'cysr 상태' "앱만 $cysVal" 'blocked' '프로그램은 이 컴퓨터에 있으나 **이 계정에는 아직 자리를 안 잡았다** — 계정 단위 준비가 남았다'
    } else {
        Add-Row '1-4' 'cysr 상태' "판정 불가 $cysVal" 'unknown' '드문 조합입니다 — 왼쪽 값을 그대로 보여 드립니다'
    }
    $script:CysBodyMissing = ($cysReg -and $cysBody -eq '없음')

    # 1-5 놓을 자리에 쓸 수 있는가
    # 맥은 /Applications 를 봤다. 윈도우는 설치 위치를 모르므로 대신 사용자 프로필에 실제로 써 본다.
    $probe = Join-Path $JarvisHome ('.probe-' + [guid]::NewGuid().ToString('N'))
    try {
        Set-Content -Path $probe -Value 'probe' -ErrorAction Stop
        Remove-Item $probe -Force -ErrorAction SilentlyContinue
        Add-Row '1-5' '사용자 폴더 쓰기' 'true' 'ok' '표준 계정이면 고장이 아니라 계정 성격입니다'
    } catch {
        Add-Row '1-5' '사용자 폴더 쓰기' 'false' 'blocked' '쓸 수 없다'
    }

    try {
        $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
        $isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        #   증거 = 이번 실행 자신이다 — `1-6` 이 blocked 인데 로그인·기동·첫 응답까지 전 과정이 완주했다.
        #   `blocked` 의 뜻은 「사람이 무엇을 하면 풀린다」인데 표준 계정은 풀 것이 없다. 정상값을 적색으로 적고
        #   생기면 그 행이 그때 blocked 를 낸다 — 여기서 미리 낼 일이 아니다.
        if ($isAdmin) {
            Add-Row '1-6' '관리자 여부' "IsInRole(Administrator)=True" 'ok' '확인만 한다 — 승격은 하지 않는다'
        } else {
            Add-Row '1-6' '관리자 여부' "IsInRole(Administrator)=False" 'ok' '고장이 아니라 **계정 성격**이다(표준 계정) — 지금까지의 단계는 이 권한 없이 끝났다'
        }
        $script:IsAdmin = $isAdmin
    } catch {
        Add-Row '1-6' '관리자 여부' '-' 'unknown' '판정 실패'
    }

    # 1-7 네트워크 — 연결 성립 여부만 본다
    $netEnum = 'ok'; $netVal = ''
    $script:InstallUrlProbe = 'unknown'
    foreach ($u in @($ClaudeInstallUrl, $CysSiteUrl)) {
        $uOk = $true
        try {
            $r = Invoke-WebRequest -Uri $u -Method Head -TimeoutSec 8 -UseBasicParsing -ErrorAction Stop
            $netVal += "$u=$($r.StatusCode) "
        } catch {
            # 302 를 예외로 던지는 판본이 있어 응답 객체가 있으면 그것을 값으로 쓴다
            $code = $null
            if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
            if ($code -and $code -ge 200 -and $code -lt 400) {
                $netVal += "$u=$code "
            } else {
                $uOk = $false
                # installer-0343: 안전 연결(인증서 신뢰)이 안 맺어진 실패는 「못 닿음」과 다른 이름으로 남긴다 — [2/10] J-NET-04 가 읽는다.
                $trust = Test-TlsTrustWords (Get-ErrorChainText $_.Exception)
                $netVal += $(if ($trust) { "$u=실패(안전 연결) " } else { "$u=실패 " }); $netEnum = 'failed'
                if ($u -eq $ClaudeInstallUrl -and $trust) { $script:InstallUrlProbe = 'trust' }
            }
        }
        if ($u -eq $ClaudeInstallUrl -and $script:InstallUrlProbe -ne 'trust') { $script:InstallUrlProbe = $(if ($uOk) { 'ok' } else { 'fail' }) }
    }
    # 🔴받는 자리(downloads.claude.ai)는 **본문까지** 본다 — 여기만 판정 축이 다르다(0.3.28).
    #   까닭: 위 두 곳은 「나갈 수 있는가」를 재지만 이 자리는 「받아 올 수 있는가」를 잰다.
    #   담벼락·프록시는 200 에 안내 문서를 실어 보낸다 ⇒ 판번 한 줄이 아니면 통과로 세지 않는다.
    $script:DlProbe = 'unknown'
    try {
        $dr = Invoke-WebRequest -Uri $ClaudeDownloadProbeUrl -TimeoutSec 8 -UseBasicParsing -ErrorAction Stop
        $dtxt = ([string]$dr.Content).Trim()
        if (([int]$dr.StatusCode -eq 200) -and ($dtxt -match '^[0-9]+\.[0-9]+\.[0-9]+')) {
            $script:DlProbe = 'ok'; $netVal += ($ClaudeDownloadProbeUrl + '=' + $dtxt + ' ')
        } else {
            $script:DlProbe = 'bad'; $netVal += ($ClaudeDownloadProbeUrl + '=판번이 아닌 답 '); $netEnum = 'failed'
        }
    } catch {
        $script:DlProbe = 'fail'; $netVal += ($ClaudeDownloadProbeUrl + '=실패 '); $netEnum = 'failed'
    }
    Add-Row '1-7' '네트워크(공식 3곳)' $netVal $netEnum '앞 두 곳은 연결 성립만 · 받는 자리는 판번 한 줄까지 본다'
    $script:NetFailed = ($netEnum -eq 'failed')

    #   사람이 읽는 표에서 번호가 튀면 빠진 줄이 있다고 읽는다. 판정에는 영향이 없는 소건이지만 그래서 고친다.
    #   설치 목록(레지스트리)은 프로그램을 가리키는데 그 자리에 실행 파일이 없다. 이름만 다르지 같은 결함이다.
    if ($script:CysBodyMissing) {
        Add-Row '1-8' 'cysr 실행 링크' '등록 → 빈 자리' 'blocked' '설치 목록이 가리키는 자리에 실행 파일이 없습니다'
    } else {
        Add-Row '1-8' 'cysr 실행 링크' '-' 'unknown' '이 컴퓨터에서는 확인할 것이 없습니다'
    }
}

function Invoke-DetectStage2 {
    if (-not $script:CysPresent) {
        #   뿌리는 1-4 와 같다 — 판정 축이 `Get-Command` 하나뿐이었다.
        $why = if ($script:CysBodyMissing) {
            '🔴cysr 이 **등록만 남고 실체가 없다**(1-4 참조) — 창 문제가 아니라 **몸통이 없어서** 2단을 잴 수 없다. 재설치로 풀린다'
        } elseif ($script:CysAppFound -or (Test-Path (Join-Path $env:USERPROFILE '.cys'))) {
            'cysr 은 이 컴퓨터에 있으나(1-4 참조) **명령이 이 창에서 안 잡힌다** — 2단은 명령으로만 잴 수 있다'
        } else {
            'cysr 이 아직 없습니다 — 다음 단계에서 합니다'
        }
        Add-Row '2-*' 'cysr 이후 전 행' '-' 'unknown' $why
        return
    }
    $v = Invoke-WithCysTxnEnv { (& cys phoenix-identity 2>$null) -join '' }   # 1.1.8 U5: 잠금을 쥔 동안 데몬을 띄울 수 있는 cys 호출 = 그 호출에만 토큰 env
    if ($v) { Add-Row '2-1' 'cysr 판본·팩 해시' $v 'ok' '데몬이 없어도 답합니다' }
    else    { Add-Row '2-1' 'cysr 판본·팩 해시' '-' 'failed' '명령이 답하지 않았다' }

    #   소켓 파일 없음 = 이 계정에 온보딩이 안 된 것(정상 가능) · Connection refused = 데몬이 안 떠 있음(지연 포함)
    $v = Invoke-WithCysTxnEnv { (& cys ping 2>&1) -join ' ' }
    if ($v -match 'pong') { Add-Row '2-2' '데몬 생존' 'pong' 'ok' '-' }
    elseif ($v -match 'No such file') { Add-Row '2-2' '데몬 생존' '소켓 없음' 'blocked' '★데몬이 죽은 것이 아니다 — 이 계정에 아직 자리를 안 잡았다(소켓은 계정 단위)' }
    elseif ($v -match 'Connection refused|연결') { Add-Row '2-2' '데몬 생존' '응답 없음' 'failed' '소켓은 있는데 데몬이 안 떠 있습니다 — 방금 켠 직후라면 잠시 뒤 다시 보십시오' }
    else { Add-Row '2-2' '데몬 생존' $(if($v){$v}else{'무응답'}) 'unknown' '처음 보는 응답입니다 — 어느 쪽인지 판단하지 않았습니다' }

    $v = Invoke-WithCysTxnEnv { (& cys agent-detect 2>$null | Select-Object -First 5) -join ' ' }
    if ($v) { Add-Row '2-4' '어댑터 감지' $v 'ok' '-' } else { Add-Row '2-4' '어댑터 감지' '-' 'unknown' '-' }

    # (installer-speed-pin-0320) [8/10] 이 방금 돌린 자가진단이 있으면 그 출력을 쓴다 — 같은 명령을 한 실행에 두 번 부르지 않는다.
    $v = if ($script:DoctorText) { ($script:DoctorText -split "`n" | Select-String -Pattern '^요약' | Select-Object -First 1) }
         else { Invoke-WithCysTxnEnv { (& cys doctor 2>$null | Select-String -Pattern '^요약' | Select-Object -First 1) } }
    if ($v) { Add-Row '2-5' 'cysr 자가점검' $v.ToString() 'ok' '요약 줄만 옮겨 적습니다' }
    else    { Add-Row '2-5' 'cysr 자가점검' '-' 'unknown' '요약 줄을 찾지 못했습니다' }

    Add-Row '2-8' '첫 세션 지시 주입' '-' 'unknown' '아직 확인하는 방법이 없습니다'

    #   컴퓨터를 껐다 켠 뒤 자비스 자리가 스스로 되살아나는가 — 그 답은 판본이 정한다.
    #   이 행은 「무엇을 했는가」가 아니라 「이 컴퓨터에서 무엇이 되는가」를 적는다(맥판 2-9 와 같은 행).
    if (Test-CysAgentFlag) {
        Add-Row '2-9' 'master 좌석 복원 플래그' '전달' 'ok' '껐다 켠 뒤 자비스 자리가 자동으로 되살아납니다'
    } else {
        Add-Row '2-9' 'master 좌석 복원 플래그' "미지원($(Get-CysVersionLine))" 'ok' '이 판본에는 그 칸이 없어 붙이지 않았습니다 — 껐다 켜면 자비스 자리는 손으로 다시 엽니다'
    }
}

function Write-Report {
    $total   = $Rows.Count
    $ok      = ($Rows | Where-Object { $_.Enum -eq 'ok' }).Count
    $blocked = ($Rows | Where-Object { $_.Enum -eq 'blocked' }).Count
    $failed  = ($Rows | Where-Object { $_.Enum -eq 'failed' }).Count
    $unknown = ($Rows | Where-Object { $_.Enum -eq 'unknown' }).Count
    $verdict = if ($failed -gt 0) { 'failed' } elseif ($blocked -gt 0) { 'blocked' } elseif ($unknown -gt 0) { 'unknown' } else { 'ok' }

    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add($ReportHead)
    [void]$lines.Add('')
    [void]$lines.Add("- 언제: $(Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz')")
    [void]$lines.Add("- 부트스트랩 판본: $BootstrapVersion · 모드: $Mode")
    [void]$lines.Add("- 종합 판정: **$verdict** (ok $ok · blocked $blocked · failed $failed · unknown $unknown / 전 $total 행)")
    # 화면·기록 파일과 **같은 문자열**을 여기에도 남긴다 — 셋을 맞춰 보는 일이 사람 몫이 되면 안 된다.
    if ($script:JCode) { [void]$lines.Add("- 진단 코드: **$($script:JCode)** ($HelpCodeUrl$($script:JCode))") }
    [void]$lines.Add('  - `unknown` 은 「완료됨」으로 세지 않습니다.')
    #   실제로는 4번이었다(로그인 · 폴더 신뢰 · bypass 동의 · 렌더러). 이 축은 언제나 「목표 달성」 쪽으로 틀린다.
    #   ⇒ 선언값과 관측값을 두 줄로 갈라 적고, 관측값은 사람이 채우는 빈칸으로 둔다.
    [void]$lines.Add("- 사람 손 (프로그램이 센 것): **$($script:HumanHands)번** — 미리 아는 자리만 셉니다.")
    #   v0.3.29(④ · 윈 실기 09-21 14:2x): 이 칸이 빈칸이라 자리의 master 자리가 「세지 못했다」로 보고했다 —
    #   설치 창 [9/10] 에 찍힌 수와 **같은 값**을 적는다(이 보고는 [9/10] 바로 앞에 쓰인다 · 사람에게 채우라고 하지 않는다).
    [void]$lines.Add("- 사람 손 (실제로 누른 횟수): **$($script:HumanHands)번** — 설치 창 [9/10] 에 나온 수와 같습니다.")
    if ($script:StepLog.Count -gt 0) {
        [void]$lines.Add('')
        [void]$lines.Add('**지나온 단계** (화면에서 지워졌을 수 있어 여기 남깁니다)')
        foreach ($ln in $script:StepLog) { [void]$lines.Add("- $ln") }
    }
    [void]$lines.Add('')
    [void]$lines.Add('## 지금 상태 → 다음 행동')
    if ($script:DaemonTemporary) {
        # ⚠한 줄에 인라인 if 를 넣다가 닫는 중괄호를 빠뜨려 **5.1 이 파일 전체를 파싱하지 못했다**
        #   (러너 실측 2026-09-10 · MissingEndCurlyBrace ⇒ 설치기가 한마디도 못 하고 죽는다).
        #   ⇒ 값을 먼저 변수에 담는다. 긴 인라인 식은 이 파일에서 위험 대비 이득이 없다.
        [void]$lines.Add('- ⓘ **cysr 을 직접 열어 켰습니다.** ' + (Get-AutoStartWords $script:AutoStartState))
        [void]$lines.Add('  다음에 컴퓨터를 켜시면 **cysr 을 한 번 열어 주시면** 됩니다 — 그러면 그때부터 다시 돕니다. 따로 하실 일은 없습니다.')
    }
    if ($Mode -eq 'dry') {
        # 🔴맥에서 먼저 잡힌 것을 윈도우에도 같게 고친다(두 OS 동등). dry 모드에서는 아래
        #   「앞 단계는 이미 끝났습니다」가 거짓이다 — 아무것도 안 했기 때문이다.
        [void]$lines.Add('- (미리보기) 아무것도 하지 않았습니다 — 이 보고는 **지금 이 컴퓨터의 상태**일 뿐입니다.')
        [void]$lines.Add('- 실제로 설치하시려면 미리보기(-DryRun) 없이 아래 명령을 다시 실행하십시오.')
        [void]$lines.Add('')
        [void]$lines.Add('```')
        [void]$lines.Add((Get-RerunCmd))
        [void]$lines.Add('```')
    } elseif ($script:BlockedStep) {
        [void]$lines.Add("- **막힌 단계: $($script:BlockedStep)**")
        [void]$lines.Add('- 앞 단계(클로드 설치·로그인·자비스 준비)는 **이미 끝났습니다.** 여기부터 다시 이어서 갑니다.')
        [void]$lines.Add('- 그 **다음 단계들은 아직 하지 않았습니다** — 실패한 것이 아니라 순서가 안 온 것입니다.')
        [void]$lines.Add('- 아래 명령을 다시 실행하면 **끝난 단계는 건너뛰고 막힌 자리부터** 갑니다.')
        [void]$lines.Add('')
        [void]$lines.Add('```')
        [void]$lines.Add((Get-RerunCmd))
        [void]$lines.Add('```')
    } else {
        [void]$lines.Add('- 막힌 단계 없음.')
    }
    [void]$lines.Add('')
    [void]$lines.Add('| # | 무엇 | 값 | 판정 | 비고 |')
    [void]$lines.Add('|---|---|---|---|---|')
    foreach ($r in $Rows) {
        [void]$lines.Add("| $($r.Num) | $($r.What) | ``$(Redact $r.Value)`` | **$($r.Enum)** | $($r.Note) |")
    }
    [void]$lines.Add('')
    [void]$lines.Add('이 보고에 담지 않는 것: 이름 · 연락처 · 계정 식별자(email·orgId·orgName) · 시크릿 값 · 파일 내용.')
    [void]$lines.Add('경로의 사용자 폴더 이름은 `~` 로 줄여 적었습니다.')

    Write-TextNoBom $ReportFile (($lines -join [Environment]::NewLine) + [Environment]::NewLine)
    Say "환경 보고를 썼습니다: $(Redact $ReportFile)  (종합 판정 = $verdict)"
}

# ── 사용자 PATH 에 ~\.local\bin 을 심는다 (2026-09-06 실사용자 2건으로 확정) ─────
#   🔴공식 설치기는 윈도우에서도 PATH 를 안 건드린다 — 화면에 「System Properties → Environment
#   Variables → Edit User PATH → New」라고 **사람에게 시킨다**(실사용자 사진 2026-09-06 20:05 · 2.1.263 ·
#   공식 문서 「Verify your PATH」도 설치 뒤 PATH 부재를 정상 사례로 안내한다).
#   앞 판은 그 뒤에 `Get-Command claude` 가 실패하면 「창을 새로 열고 다시」라고만 했다 — 새 창에도
#   PATH 가 없으니 **같은 문장이 무한히 되풀이됐다**(실사용자 1차 제보 「계속 … 안 잡힌다」).
#   맥은 같은 날 아침 seed_local_bin_path 로 고쳤는데 윈도우엔 대응물이 0 이었다 — 대상 유형에 묶인
#   규율의 재발. ⇒ 공식 문서의 명령 그대로 **사용자 PATH 에 멱등으로** 넣고, 이 창의 PATH 도 갱신한다.
#   ⚠사용자 PATH 만 만진다(시스템 PATH = 권한 상승 = 우리 상한 밖). 값은 %USERPROFILE% 확장·대소문자
#   무시·끝 역슬래시 무시로 비교한다 — 사람이 손으로 넣은 다른 표기와 중복 누적되지 않게.
#   0.3.39(관리 PC · 표준 계정 · 도움 실사례 10-01): 사용자 PATH 쓰기가 막힌 기기가 있다(「Attempted to perform an unauthorized operation.」).
#   앞 판은 거기서 돌아가 이 창 PATH 에도 안 붙였고 [2/10] 이 J-PATH-01(새 창·재시작 처방)로 멈췄다 — 그 기기는 새 창에서도 같다.
#   ⇒ 쓰기가 막혀도 **이 창 PATH 앞에는 붙인다**(이 설치가 띄우는 앱·데몬이 물려받는다) · 막힌 사실은 $script:UserPathDenied 로 남긴다.
#   읽기·쓰기는 Get-UserPathValue·Set-UserPathValue(Seed-CysPath 와 같은 두 함수 · 흉내가 바꿔 끼운다).
#   돌려주는 것 = $true(넣었다·이미 있다) · $false(자리 없음 · 쓰기 막힘).
function Seed-LocalBinPath {
    $bin = (Join-Path $env:USERPROFILE '.local\bin').TrimEnd('\')
    if (-not (Test-Path $bin)) { Write-Log "seed-path: $bin absent - skip"; return $false }
    $ok = $true
    try {
        $user = Get-UserPathValue
        $have = $false
        if ($user) {
            foreach ($p in ($user -split ';')) {
                if (-not $p) { continue }
                $x = [Environment]::ExpandEnvironmentVariables($p).TrimEnd('\')
                if ($x -ieq $bin) { $have = $true; break }
            }
        }
        if ($have) {
            Write-Log 'seed-path: already in User PATH'
        } else {
            $new = if ($user) { "$user;$bin" } else { $bin }
            Set-UserPathValue $new
            Write-Log "seed-path: added $bin to User PATH"
        }
    } catch {
        # 막혔다 — 그래도 아래에서 이 창 PATH 앞에는 붙인다(돌아가지 않는다)
        Write-Log ("seed-path: denied - " + $_.Exception.GetType().Name + ' - ' + $_.Exception.Message)
        $script:UserPathDenied = $true
        $ok = $false
    }
    # 등록은 새 창부터 먹는다 — 이 창의 다음 단계가 바로 부를 수 있게 앞에 붙인다(있으면 안 붙인다).
    $inProc = $false
    foreach ($p in ($env:Path -split ';')) { if ($p -and ($p.TrimEnd('\') -ieq $bin)) { $inProc = $true; break } }
    if (-not $inProc) { $env:Path = "$bin;$env:Path" }
    return $ok
}

# ── 사용자 PATH 에 cys 자리를 심는다 (v0.3.18 · 2026-09-15 윈 실기) ─────
#   🔴cys 설치기도 PATH 를 안 건드린다([7/10] 머리 주석). 설치 도우미 안에서는 전체 경로로 불러 드러나지 않았고,
#   설치가 끝난 뒤 새 창의 자비스가 「cys」를 찾지 못했다 ⇒ Seed-LocalBinPath 와 같은 규칙으로 **사용자** PATH 에만 멱등으로 넣는다(관리자 권한 0).
#   ⚠읽기·쓰기를 두 함수로 뺀 까닭 = 맥 흉내에는 사용자 환경변수 자리가 없다(.NET 이 무시한다) — 흉내가 이 둘만 바꿔 끼워 규칙을 잰다.
#   ⚠지우는 쪽 = reset-clean.ps1 Remove-UserPathSeed(프로그램까지 지울 때만 · -KeepApp 이면 남긴다).
#   🔴읽기·쓰기는 레지스트리 값 그대로다(review-fix-jarvis-1115 · c0-data-2) — 앞 판은 [Environment]::Get/SetEnvironmentVariable 를 썼다.
#     그 읽기는 %USERPROFILE%·%JAVA_HOME% 같은 참조를 **펼친** 값을 주고 그 쓰기는 REG_SZ 로 저장해, 설치 한 번에 사용자 PATH 의
#     참조가 모두 글자 경로로 굳었다(윈도우 기본 PATH 의 %USERPROFILE%\AppData\Local\Microsoft\WindowsApps 포함 · 되돌릴 기록 없음).
#   ⇒ 읽기 = 펼치지 않은 원래 글자 · 쓰기 = 원래 값 종류 유지(REG_EXPAND_SZ 였거나 % 가 있으면 REG_EXPAND_SZ) · 쓴 뒤 「환경이 바뀌었다」 알림.
#   비교(이미 있는가)는 부르는 쪽이 항목마다 ExpandEnvironmentVariables 로 펼쳐서 한다(앞 판 그대로).
function Get-UserPathValue {
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $false)
    if ($null -eq $k) { return $null }
    try {
        $v = $k.GetValue('Path', $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if ($null -eq $v) { return $null }
        return [string]$v
    } finally { $k.Close() }
}
function Get-UserPathKind([string]$Existing, [string]$Value) {
    # 돌려주는 것 = 'ExpandString' | 'String' — **이미 있는 값의 종류를 그대로 지킨다**(레지스트리 없이 재는 규칙 · 검증 F7):
    #   원래 REG_SZ 면 % 가 있어도 REG_SZ(그 % 는 글자 그대로라는 뜻 — 종류를 바꾸면 펼쳐지기 시작해 뜻이 바뀐다) ·
    #   값이 아예 없을 때만 윈도우 기본인 REG_EXPAND_SZ. $Value 는 규칙에 쓰지 않는다(부르는 쪽 모양 유지).
    if ($Existing -ceq 'String') { return 'String' }
    return 'ExpandString'
}
function Set-UserPathValue($value) {
    $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
    try {
        $existing = ''
        try { $existing = [string]$k.GetValueKind('Path') } catch { $existing = '' }
        $kind = [Microsoft.Win32.RegistryValueKind](Get-UserPathKind $existing ([string]$value))
        $k.SetValue('Path', [string]$value, $kind)
    } finally { $k.Close() }
    # 레지스트리에 직접 쓰면 「환경이 바뀌었다」 알림(WM_SETTINGCHANGE)이 가지 않는다 — 새 창이 옛 PATH 를 물려받는다.
    #   .NET 의 사용자 환경변수 쓰기는 쓴 뒤 늘 그 알림을 보낸다 ⇒ 없는 이름 하나를 지우는 것으로 알림만 보낸다(값 변화 0 · Add-Type 0).
    try { [Environment]::SetEnvironmentVariable('JARVIS_ENV_REFRESH', $null, 'User') } catch { Write-Log ('path-notify: ' + $_.Exception.Message) }
}
function Seed-CysPath($dir) {
    if (-not $dir) { return $false }
    $want = ([string]$dir).TrimEnd('\')
    try {
        $user = Get-UserPathValue
        $have = $false
        if ($user) {
            foreach ($p in ($user -split ';')) {
                if (-not $p) { continue }
                if ([Environment]::ExpandEnvironmentVariables($p).TrimEnd('\') -ieq $want) { $have = $true; break }
            }
        }
        if ($have) {
            Write-Log 'seed-cys-path: already in User PATH'
        } else {
            $new = if ($user) { $user.TrimEnd(';') + ';' + $want } else { $want }
            Set-UserPathValue $new
            Write-Log ('seed-cys-path: added ' + (Redact $want) + ' to User PATH')
        }
    } catch {
        Write-Log ('seed-cys-path: failed - ' + $_.Exception.Message)
        return $false
    }
    $inProc = $false
    foreach ($p in ($env:Path -split ';')) { if ($p -and ($p.TrimEnd('\') -ieq $want)) { $inProc = $true; break } }
    if (-not $inProc) { $env:Path = ([string]$env:Path).TrimEnd(';') + ';' + $want }
    return $true
}

# ── [2/10] 공식 설치기가 상한에 닿았을 때 (v0.3.16 · 2026-09-14 워크숍) ─────────────
# 🔴그날 한 기기가 30분 동안 3회 모두 10분 상한에 닿았고 끝내 설치하지 못했다. 기록에는 「백신으로 보입니다」 한 문장만
#   남아 무엇이 멈췄는지 갈리지 않았다 ⇒ ⑴무엇이 살아 있었는지 적고(읽기만) ⑵같은 공식 파일을 직접 받아 끝까지 간다.
# ★공식 설치기(https://claude.ai/install.ps1 · 2026-09-14 실물)가 하는 일 = ①{BASE}/latest 로 판본 ②{BASE}/<판본>/manifest.json 의
#   해시 ③claude.exe 받기 ④해시 대조 ⑤받은 파일로 `install latest` ⑥받은 파일 삭제. 멈춘 자리는 ③ 또는 ⑤다.
#   ⇒ ①~④를 같은 주소·같은 해시 대조로 우리가 하고, ⑤를 짧은 상한(3분)으로 한 번 해 본다(되면 셸 연동·자동 판올림 준비까지
#     공식 그대로 깔린다). 그것도 상한이면 받은 파일을 ~\.local\bin\claude.exe 에 두고 판본을 답하는지로 판정한다.
#   ★기록 파일에 「공식 설치기가 받던 파일」(③ 진행)과 「install hold diag (⑤ 받은 파일로 설치)」(⑤ 멈춤)가 따로 남아 다음 보고에서 원인이 갈린다.
# ⛔백신을 끄거나 피하거나 예외로 등록하지 않는다 — 같은 공식 파일을 받고, 백신 검사는 그대로 받는다.
function Get-ProcTree($rootId) {
    # 돌려주는 것 = 자식·손자 목록(Id · Name · Start · Parent · Depth) · 못 읽으면 빈 목록(설치를 막지 않는다)
    $all = $null
    try {
        $all = @(Get-CimInstance Win32_Process -ErrorAction Stop | ForEach-Object {
            [pscustomobject]@{ Id = [int]$_.ProcessId; Parent = [int]$_.ParentProcessId; Name = [string]$_.Name; Start = $_.CreationDate }
        })
    } catch { $all = $null }
    if ($null -eq $all) {
        # CIM 이 없는 자리 — PowerShell 7 의 Parent 칸으로 대신 잰다(5.1 에는 없는 칸이다)
        try {
            $all = @(Get-Process -ErrorAction Stop | ForEach-Object {
                $pp = 0; try { if ($_.Parent) { $pp = [int]$_.Parent.Id } } catch { $pp = 0 }
                $st = $null; try { $st = $_.StartTime } catch { $st = $null }
                [pscustomobject]@{ Id = [int]$_.Id; Parent = $pp; Name = [string]$_.ProcessName; Start = $st }
            })
        } catch { return @() }
    }
    $out = @()
    $frontier = @([int]$rootId)
    $depth = 0
    while (($frontier.Count -gt 0) -and ($depth -lt 6)) {
        $depth++
        $next = @()
        foreach ($c in $all) {
            if (($frontier -contains $c.Parent) -and ($c.Id -ne $c.Parent)) {
                $out += [pscustomobject]@{ Id = $c.Id; Name = $c.Name; Start = $c.Start; Parent = $c.Parent; Depth = $depth }
                $next += $c.Id
            }
        }
        $frontier = $next
    }
    return $out
}
function Get-AvWindowTitles {
    $t = @()
    foreach ($pr in @(Get-Process -ErrorAction SilentlyContinue)) {
        $w = ''
        try { $w = [string]$pr.MainWindowTitle } catch { $w = '' }
        if ($w -and ($w -match $AvWindowPattern)) { $t += ($w + ' (' + $pr.ProcessName + ')') }
    }
    return @($t | Select-Object -Unique)
}
function Get-FileStateWords($path) {
    # 있음 · 크기 · 잠김(다른 프로그램이 쥐고 있어 열리지 않는가) — 읽기만 한다
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path)
    if (-not [System.IO.File]::Exists($full)) { return '없음' }
    $size = '?'
    try { $size = [string]([System.IO.FileInfo]$full).Length } catch { $size = '?' }
    $lock = '아니오'
    $fs = $null
    try { $fs = [System.IO.File]::Open($full, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::None) }
    catch { $lock = '예(' + $_.Exception.GetType().Name + ')' }
    finally { if ($fs) { $fs.Dispose() } }
    return ('있음 · ' + $size + '바이트 · 잠김 ' + $lock)
}
function Add-ReportLines($lines) {
    # 환경 보고(원격 해결이 보내는 본문)에 줄을 덧붙인다 — 보고서를 쓰는 방식과 같게 BOM 없는 UTF-8
    try {
        $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ReportFile)
        [System.IO.File]::AppendAllText($full, ((@($lines) -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
    } catch { Write-Log 'report append failed' }
}
function Write-ClaudeInstallDiag($p, $where) {
    # 돌려주는 것 = 그때 본 자식 목록(끄는 데 쓴다)
    $tree = @(Get-ProcTree $p.Id)
    $procWords = '없음(또는 읽지 못함)'
    if ($tree.Count -gt 0) {
        $procWords = (@($tree | ForEach-Object {
            $s = ''
            try { if ($_.Start) { $s = ([datetime]$_.Start).ToString('HH:mm:ss') } } catch { $s = '' }
            $_.Name + '(번호 ' + $_.Id + ' · 부모 ' + $_.Parent + ' · 시작 ' + $s + ')'
        })) -join ' · '
    }
    $av = @(Get-AvWindowTitles)
    $avWords = if ($av.Count -gt 0) { $av -join ' · ' } else { '없음' }
    $exe = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
    $dls = @()
    try { $dls = @(Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE '.claude\downloads') -Filter 'claude-*.exe' -Force -ErrorAction Stop | ForEach-Object { $_.Name + ' ' + $_.Length + '바이트' }) } catch { $dls = @() }
    $dlWords = if ($dls.Count -gt 0) { $dls -join ' · ' } else { '없음' }
    $lines = @(
        ('설치기 프로세스 번호 ' + $p.Id + ' · 자식: ' + $procWords),
        ('백신으로 보이는 창 제목: ' + $avWords),
        ('~\.local\bin\claude.exe: ' + (Get-FileStateWords $exe)),
        ('공식 설치기가 받던 파일(~\.claude\downloads): ' + $dlWords)
    )
    foreach ($l in $lines) { Write-Log ('install hold diag (' + $where + '): ' + (Redact $l)) }
    Add-ReportLines (@('', ('## [2/10] 설치가 상한에 닿았을 때 본 것 (' + $where + ')')) + @($lines | ForEach-Object { '- ' + (Redact $_) }))
    if ($av.Count -gt 0) {
        Say ('     지금 떠 있는 창 가운데 백신 창으로 보이는 것: 『' + $av[0] + '』 — 그 창의 안내대로 진행을 허용해 주세요' + (Get-AvButtonHint $av[0]) + '.')
    }
    return $tree
}
function Stop-ProcTree($p, $tree) {
    # 깊은 자식부터 끄고 마지막에 본인 — 우리가 띄운 설치기와 그 자식만 겨눈다
    foreach ($t in @(@($tree) | Sort-Object Depth -Descending)) {
        try { Stop-Process -Id $t.Id -Force -ErrorAction Stop } catch { }
    }
    try { if (-not $p.HasExited) { $p.Kill() } } catch { }
    try { [void]$p.WaitForExit(5000) } catch { }
    Write-Log ('install hold: stopped installer ' + $p.Id + ' and ' + @($tree).Count + ' child process(es) - exited=' + $p.HasExited)
}
function Wait-ProcBounded($proc, $capMs, $label) {
    # 돌려주는 것 = $true 상한 안에 끝났다 · $false 상한에 닿았다(그 사이 몇 초마다 한 줄 · 콘솔을 건드리지 않는 대기)
    $w = 0; $since = 0
    while (-not $proc.WaitForExit(1000)) {
        $w += 1000; $since += 1000
        if ($w -ge $capMs) { return $false }
        if ($since -ge ($InstallNoteEverySec * 1000)) {
            $since = 0
            Say ('     ' + $label + ' (' + [int][math]::Floor($w / 60000) + '분 ' + ([int][math]::Floor($w / 1000) % 60) + '초 지남 · 최대 ' + [int][math]::Floor($capMs / 60000) + '분)')
        }
    }
    return $true
}
# ── [2/10] 백신 보류 1분 판정 (0.3.38 · 2026-09-30 노트북) ─────────────
# 🔴그날 백신 실시간 검사가 받기를 붙든 동안 받기 폴더는 비어 있었고(파일이 아예 안 생김) 우리 서버로 가는 진행 전송도 20건이 끊겼다.
#   검사를 끄자 곧바로 이어졌다. 처음 몇 분은 백신 창도 없었다 ⇒ 10분 상한을 기다리지 않고 1분 안에 판정해, 붙든 파일을 지우고
#   한 번 다시 받아 백신 확인 창을 다시 띄운다(재유발 1회 상한 · 누르는 것은 사람).
# 판정 = 넷 모두 참일 때만: ⑴관측 파일(공식 설치기 갈래는 설치 기록도)이 1분 동안 크기가 안 바뀌었다 ⑵진행 전송이 연달아 2번 이상 실패했다
#   ⑶이 대기를 시작하기 전에 진행 전송이 한 번은 닿았다(처음부터 막힌 망 = 판정 0) ⑷관측 파일이 기대 크기보다 작다 — 기대 크기를 모르면
#   「아직 안 생김」 또는 「자라다 멈춤」이고, 공식 설치기가 받기를 끝냈다고 말했으면(Setting up Claude Code · 원문 80행) 판정 0
#   (다 받은 뒤 설치 구간을 받기 보류로 오인하지 않는다).
function New-AvHoldWatch($kind, $path, $expected, $aux, $nowMs) {
    $auxLen = 0L
    if ($aux) { $auxLen = Get-AvHoldLen $aux 0 }
    return @{ Kind = [string]$kind; Path = [string]$path; Since = (Get-Date).AddSeconds(-2); Expected = [long]$expected
              Aux = $aux; AuxLen = $auxLen; Len = 0L; LastMoveMs = [long]$nowMs; EverOk = [bool]$script:ProgressEverOk; File = ''
              Obs = $false; Seen0 = $false; Grew = $false }
}
function Get-AvHoldFile($w) {
    # 직접 받기 = 우리가 정한 그 파일 · 공식 설치기 = 받는 자리에 이 대기 뒤 쓰인 claude-*.exe 가운데 가장 최근 것(앞 실행이 남긴 파일은 보지 않는다)
    #   매초 부르므로 명령 대신 .NET 으로 가볍게 읽는다.
    if ($w.Kind -eq 'direct') { if ([System.IO.File]::Exists($w.Path)) { return $w.Path }; return '' }
    $best = $null
    try {
        foreach ($x in [System.IO.Directory]::GetFiles($w.Path, 'claude-*.exe')) {
            $fi = New-Object System.IO.FileInfo $x
            if (($fi.LastWriteTime -ge $w.Since) -and ((-not $best) -or ($fi.LastWriteTime -gt $best.LastWriteTime))) { $best = $fi }
        }
    } catch { $best = $null }
    if ($best) { return [string]$best.FullName }
    return ''
}
function Get-AvHoldLen($path, $fallback) {
    # 받는 중인 파일은 다른 프로세스가 열고 쓰는 중이라 폴더 항목의 크기가 늦게 바뀔 수 있다(NTFS) — 먼저 읽기 전용·전부 공유로 열어 핸들의 크기를 잰다.
    #   못 열면(쓰는 쪽이 공유를 막았다) 폴더 항목의 크기로 잰다.
    $fs = $null
    try {
        $fs = New-Object System.IO.FileStream ([string]$path), ([System.IO.FileMode]::Open), ([System.IO.FileAccess]::Read), ([System.IO.FileShare]([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
        return [long]$fs.Length
    } catch { } finally { if ($fs) { $fs.Dispose() } }
    try { $fi = New-Object System.IO.FileInfo ([string]$path); if ($fi.Exists) { return [long]$fi.Length } } catch { }
    return [long]$fallback
}
function Test-AvHoldStall($w, $nowMs) {
    # 돌려주는 것 = $true 백신 보류로 판정 · 매초 부른다(크기 읽기만)
    $f = Get-AvHoldFile $w
    $len = 0L
    if ($f) { $w.File = $f; $len = Get-AvHoldLen $f $w.Len }
    # 이력(기대 크기를 모를 때의 ⑷ 재료): 첫 관측이 「없음」이었는가 · 관측 뒤 실제로 자랐는가 — 첫 관측에 이미 다 된 파일은 둘 다 아니다
    if (-not $w.Obs) { $w.Obs = $true; if ($len -eq 0) { $w.Seen0 = $true } }
    elseif ($len -gt $w.Len) { $w.Grew = $true }
    if ($len -ne $w.Len) { $w.Len = $len; $w.LastMoveMs = [long]$nowMs }
    if ($w.Aux) {
        $a = Get-AvHoldLen $w.Aux $w.AuxLen
        if ($a -ne $w.AuxLen) { $w.AuxLen = $a; $w.LastMoveMs = [long]$nowMs }
    }
    if (-not $w.EverOk) { return $false }
    if ([int]$script:ProgressFailRun -lt 2) { return $false }
    if (([long]$nowMs - $w.LastMoveMs) -lt $AvHoldJudgeMs) { return $false }
    if ($w.Expected -gt 0) { return ($w.Len -lt $w.Expected) }
    if (-not ((($w.Len -eq 0) -and $w.Seen0) -or $w.Grew)) { return $false }
    if (($w.Kind -eq 'vendor') -and $w.Aux) {
        if ((Test-AvSetupDone $w.Aux) -ne 'no') { return $false }   # 받기 끝 표지가 있거나 기록을 못 읽었으면 판정하지 않는다
    }
    return $true
}
function Test-AvSetupDone($path) {
    # 공식 설치기가 받기·해시 확인을 끝냈다는 표지(원문 80행 「Setting up Claude Code」)가 설치 기록에 있는가
    #   돌려주는 것 = 'yes' · 'no' · 'unread'(못 읽음 = 판정하지 않는다 · 없는 것과 섞지 않는다)
    #   설치 기록은 자식이 Start-Transcript 로 쥐고 쓰는 중이다 — 쓰기 공유(ReadWrite)로 열어야 읽힌다.
    $fs = $null; $sr = $null
    try {
        $fs = New-Object System.IO.FileStream ([string]$path), ([System.IO.FileMode]::Open), ([System.IO.FileAccess]::Read), ([System.IO.FileShare]::ReadWrite)
        $sr = New-Object System.IO.StreamReader($fs, $true)
        if ($sr.ReadToEnd().Contains('Setting up Claude Code')) { return 'yes' }
        return 'no'
    } catch [System.IO.FileNotFoundException] {
        return 'no'   # 기록이 아직 없다 = 표지도 없다(기록을 못 연 자식은 아무 말도 남기지 않았다)
    } catch {
        return 'unread'
    } finally {
        if ($sr) { $sr.Dispose() } elseif ($fs) { $fs.Dispose() }
    }
}
function Show-AvWindowFront {
    # 백신으로 보이는 창을 앞으로 가져온다(창 앞으로만 · 누르는 것은 사람) · 돌려주는 것 = $true 앞으로 가져왔다
    foreach ($pr in @(Get-Process -ErrorAction SilentlyContinue)) {
        $t = ''
        try { $t = [string]$pr.MainWindowTitle } catch { $t = '' }
        if ($t -and ($t -match $AvWindowPattern)) {
            try {
                $sh = New-Object -ComObject WScript.Shell
                if ($sh.AppActivate($pr.Id)) { Write-Log ('av hold: window to front - ' + $t); return $true }
            } catch { }
        }
    }
    return $false
}
function Say-AvExceptDirs {
    # 백신 「예외(허용)」에 넣을 폴더를 한 화면에 한 번에 — 우리는 등록하지 않는다(사람이 백신 화면에서 직접)
    $d = @($AvExceptDirs | Where-Object { $_ })
    if (($d.Count -eq 0) -or $script:AvExceptShown) { return }
    $script:AvExceptShown = $true   # 한 실행에 한 번 — 막힐 때마다 나눠 안내하지 않는다(폴더 전부를 한 화면에)
    Say ('     확인 창이 보이지 않거나 다시 멈추면, 백신 프로그램 설정의 「예외(허용)」에 아래 폴더 ' + $d.Count + '개를 넣어 주십시오(~ 는 C:\Users 아래 본인 이름 폴더입니다):')
    foreach ($x in $d) { Say ('       · ' + (Redact $x)) }
    Say '     설치가 끝나면 그 폴더들을 예외에서 지우셔도 됩니다.'
}
# 단추 이름은 **본 창**에 맞춰서만 말한다 — 백신 창 제목이 V3(안랩)로 보였을 때만 「파일 전송」 예시(2026-09-09 V3 실기 창) · 그 밖은 빈 글자(「그 창의 안내대로」만).
function Get-AvButtonHint($title) {
    if ([string]$title -match '\bV3\b|AhnLab|안랩') { return ' (이 백신에서는 「파일 전송」 단추로 보였습니다)' }
    return ''
}
function Invoke-AvHoldRetrigger($p, $w, $where) {
    # 돌려주는 것 = $true 붙든 파일을 치웠다(한 번 다시 받는다) · $false 아직 붙들려 있다(다시 받지 않는다 → J-AV-01 길)
    $fileWords = if ($w.File) { (Redact $w.File) + ' ' + $w.Len + 'B' } else { 'not created' }
    Write-Log ('av hold judged (' + $where + '): no change ' + [int]($AvHoldJudgeMs / 1000) + 's · progress fails ' + $script:ProgressFailRun + ' · file ' + $fileWords + ' · expected ' + $w.Expected)
    Say '     설치 파일 받기가 1분째 멈춰 있습니다.'
    $tree = @(Write-ClaudeInstallDiag $p ('1분 멈춤 · ' + $where))
    Stop-ProcTree $p $tree
    $eg = (Get-AvButtonHint (@(Get-AvWindowTitles | Where-Object { $_ -match '\bV3\b|AhnLab|안랩' }) -join ' ')) + '.'
    Say ('     백신 프로그램이 파일을 확인하는 중일 수 있습니다. 화면 오른쪽 아래에 확인 창이 있으면 그 창의 안내대로 진행을 허용해 주세요' + $eg)
    $cleared = $true
    $hadFile = [bool]($w.File -and (Test-Path -LiteralPath $w.File))
    if ($hadFile) {
        # 방금 끈 설치기의 자식이 아직 파일을 쥐고 있을 수 있다(끄기는 곧바로 끝나지 않는다) — 5초 안에 몇 번 더 해 본 뒤에야 「붙들려 있음」으로 본다
        $why = ''
        for ($try = 1; $try -le 5; $try++) {
            try { Remove-Item -LiteralPath $w.File -Force -ErrorAction Stop; $why = ''; break }
            catch { $why = $_.Exception.GetType().Name; Start-Sleep -Seconds 1 }
        }
        if ($why) {
            $cleared = $false
            Write-Log ('av hold: still held - ' + (Redact $w.File) + ' - ' + $why)
        }
    }
    if ($cleared) {
        if ($hadFile) { Say '     멈춘 파일을 지우고 한 번 더 받습니다 — 백신 확인 창이 다시 뜰 수 있습니다.' }
        else { Say '     한 번 더 받아 봅니다 — 백신 확인 창이 다시 뜰 수 있습니다.' }
    }
    Say-AvExceptDirs
    return $cleared
}
function Start-ClaudeInstallChild($psExe, $childCmd) {
    return (Start-Process -FilePath $psExe -NoNewWindow -PassThru -ErrorAction Stop -ArgumentList @('-NoProfile', '-Command', $childCmd))
}
function Start-ClaudeDirectDownload($url, $dl, $errFile) {
    # 받기를 자식 PowerShell 에 맡긴다 — 이 창의 고리가 받는 동안에도 1분 판정을 돌게(한 번에 받는 호출은 끝날 때까지 고리를 멈춘다)
    $psExe = if ($PSVersionTable.PSVersion.Major -ge 6) { 'pwsh' } else { 'powershell' }
    $u = $url -replace "'", "''"; $o = $dl -replace "'", "''"; $e = $errFile -replace "'", "''"
    $cmd = "`$ProgressPreference = 'SilentlyContinue'; " +
           "try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }; " +
           "try { Invoke-WebRequest -Uri '$u' -OutFile '$o' -UseBasicParsing -TimeoutSec 900 -ErrorAction Stop; exit 0 } " +
           "catch { try { Set-Content -LiteralPath '$e' -Value `$_.Exception.Message -Encoding UTF8 } catch { }; exit 1 }"
    #   명령은 큰따옴표로 감싼 한 인자로 넘긴다(배열로 넘기면 5.1 이 공백에서 나눴다 다시 이어 경로 속 연속 공백이 하나로 준다 · 명령 안에 큰따옴표는 없다).
    $p = Start-Process -FilePath $psExe -NoNewWindow -PassThru -ErrorAction Stop -ArgumentList ('-NoProfile -Command "' + $cmd + '"')
    # 0.3.53: 5.1 은 Handle 을 한 번도 안 읽은 프로세스의 ExitCode 를 비워 둔다(로그인 창 3419행과 같은 함정) — 러너에서 293MB 를 3초에 받고도
    #   「종료 코드 읽지 못함」으로 실패 처리됐다(tls-trust-1216 claude-direct). 띄운 즉시 Handle 을 읽어 둔다.
    try { [void]$p.Handle } catch { }
    return $p
}
function Receive-ClaudeDirectFile($url, $dl, $errFile, $size) {
    # 돌려주는 것 = 'ok' 받았다 · 'held' 백신이 붙든 파일을 못 치웠다 · 그 밖의 글 = 못 받은 까닭
    Remove-Item -LiteralPath $errFile -Force -ErrorAction SilentlyContinue
    $dp = $null
    try { $dp = Start-ClaudeDirectDownload $url $dl $errFile } catch { return ('받기를 시작하지 못했습니다 - ' + $_.Exception.Message) }
    $w = New-AvHoldWatch 'direct' $dl $size $null 0
    $waited = 0; $since = 0; $again = $false; $front = $false
    while (-not $dp.HasExited) {
        Start-Sleep -Milliseconds 1000
        $waited += 1000; $since += 1000
        if ($waited -ge $ClaudeDirectDownloadWaitMs) {
            Stop-ProcTree $dp @(Get-ProcTree $dp.Id)
            return ('받기가 ' + [int][math]::Floor($ClaudeDirectDownloadWaitMs / 60000) + '분 안에 끝나지 않았습니다')
        }
        if (Test-AvHoldStall $w $waited) {
            if ($script:AvRetriggered) {
                Write-Log 'av hold judged again (직접 받기): no second retrigger - J-AV-01'
                Stop-ProcTree $dp @(Write-ClaudeInstallDiag $dp '1분 멈춤 · 두 번째')
                return 'held'
            }
            $script:AvRetriggered = $true; $again = $true
            if (-not (Invoke-AvHoldRetrigger $dp $w '직접 받기')) { return 'held' }
            try { $dp = Start-ClaudeDirectDownload $url $dl $errFile } catch { return ('다시 받기를 시작하지 못했습니다 - ' + $_.Exception.Message) }
            Write-Log 'av hold: restarted direct download once'
            $w = New-AvHoldWatch 'direct' $dl $size $null $waited
            $since = 0
            continue
        }
        if ($again -and (-not $front) -and (($waited % 5000) -eq 0)) { $front = [bool](Show-AvWindowFront) }
        if ($since -ge ($InstallNoteEverySec * 1000)) {
            $since = 0
            Say ('     파일을 받는 중입니다 (' + [int][math]::Floor($waited / 60000) + '분 ' + ([int][math]::Floor($waited / 1000) % 60) + '초 지남 · 최대 ' + [int][math]::Floor($ClaudeDirectDownloadWaitMs / 60000) + '분)')
            Send-Progress '2/10' 'wait' ([int]($waited / 1000)) $null $null
        }
    }
    [void]$dp.WaitForExit()
    if (($dp.ExitCode -eq 0) -and (Test-Path -LiteralPath $dl)) { return 'ok' }
    $m = ''
    try { $m = [string](Get-Content -LiteralPath $errFile -Raw -ErrorAction Stop) } catch { $m = '' }
    if (-not $m.Trim()) { $m = '종료 코드 ' + $(if ($null -eq $dp.ExitCode) { '읽지 못함' } else { [string]$dp.ExitCode }) }
    return $m.Trim()
}
function Install-ClaudeDirect {
    # 돌려주는 것 = $true 클로드가 ~\.local\bin 에서 판본을 답했다 · $false 못 했다(까닭은 화면·기록에)
    $platform = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'win32-arm64' } else { 'win32-x64' }
    $saved = $ProgressPreference
    $ProgressPreference = 'SilentlyContinue'   # 5.1 은 진행 막대를 그리느라 큰 파일 받기가 몇 배 느려진다
    try {
        # ① 판본
        $ver = ''
        try { $ver = ([string](Invoke-RestMethod -Uri ($ClaudeDirectBaseUrl + '/' + $ClaudeChannel) -UseBasicParsing -TimeoutSec 60 -ErrorAction Stop)).Trim() } catch { $ver = '' }
        if (-not ($ver -cmatch '\A[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?\z')) {
            Say '     공식 자리에서 판본 번호를 읽지 못했습니다.'
            Write-Log ('install direct: step1 latest unreadable (' + $ver.Length + ' chars)')
            return $false
        }
        # ② 해시
        $sum = ''; $size = 0
        try {
            $m = Invoke-RestMethod -Uri ($ClaudeDirectBaseUrl + '/' + $ver + '/manifest.json') -UseBasicParsing -TimeoutSec 60 -ErrorAction Stop
            $sum = ([string]$m.platforms.$platform.checksum).ToLower()
            try { $size = [long]$m.platforms.$platform.size } catch { $size = 0 }
        } catch { $sum = '' }
        if (-not ($sum -cmatch '\A[0-9a-f]{64}\z')) {
            Say '     공식 자리에서 파일 확인값(해시)을 읽지 못했습니다 — 확인 없이 설치하지 않습니다.'
            Write-Log ('install direct: step2 manifest checksum unreadable for ' + $ver + ' ' + $platform)
            return $false
        }
        # ③ 받기
        New-Item -ItemType Directory -Force -Path $DlDir | Out-Null
        $dl = Join-Path $DlDir ('claude-' + $ver + '-' + $platform + '.exe')
        Remove-Item -LiteralPath $dl -Force -ErrorAction SilentlyContinue
        Say ('     공식 자리에서 클로드 ' + $ver + ' 파일을 받습니다 (약 ' + [int][math]::Floor($size / 1MB) + 'MB · 보통 1~3분).')
        $t0 = Get-Date
        $got3 = Receive-ClaudeDirectFile ($ClaudeDirectBaseUrl + '/' + $ver + '/' + $platform + '/claude.exe') $dl (Join-Path $DlDir 'claude-download-error.txt') $size
        if ($got3 -ne 'ok') {
            Remove-Item -LiteralPath $dl -Force -ErrorAction SilentlyContinue
            if ($got3 -ne 'held') { Say ('     파일을 받지 못했습니다: ' + $got3) }
            Write-Log ('install direct: step3 download failed - ' + $got3)
            return $false
        }
        Write-Log ('install direct: step3 download ok ' + $ver + ' in ' + [int][math]::Floor(((Get-Date) - $t0).TotalSeconds) + 's')
        # ④ 해시 대조 — 못 재면 쓰지 않는다
        $got = Get-CysFileSha256 $dl
        if ($null -eq $got) {
            Remove-Item -LiteralPath $dl -Force -ErrorAction SilentlyContinue
            Say '     받은 파일의 확인값(해시)을 잴 수 없어 그 파일은 쓰지 않았습니다.'
            Write-Log 'install direct: step4 checksum unmeasurable'
            return $false
        }
        if ($got -cne $sum) {
            Remove-Item -LiteralPath $dl -Force -ErrorAction SilentlyContinue
            Say '     받은 파일의 확인값(해시)이 공식 값과 다릅니다 — 그 파일은 쓰지 않았습니다.'
            Write-Log ('install direct: step4 checksum mismatch got=' + $got + ' want=' + $sum)
            return $false
        }
        Write-Log 'install direct: step4 checksum ok'
        # ⑤ 받은 파일로 공식 설치를 짧은 상한으로 한 번 해 본다 — 되면 셸 연동·자동 판올림 준비까지 공식 그대로 깔린다
        $exe = Join-Path (Join-Path $env:USERPROFILE '.local\bin') 'claude.exe'
        $step5 = 'not-run'
        $ip = $null
        try { $ip = Start-Process -FilePath $dl -ArgumentList 'install',$ClaudeChannel -NoNewWindow -PassThru -ErrorAction Stop } catch { $ip = $null; $step5 = 'start-failed' }
        if ($null -ne $ip) {
            if (Wait-ProcBounded $ip $ClaudeDirectInstallWaitMs '받은 파일로 설치하는 중입니다') {
                [void]$ip.WaitForExit()
                $step5 = 'rc=' + $(if ($null -eq $ip.ExitCode) { 'unread' } else { [string]$ip.ExitCode })
            } else {
                $step5 = 'timeout ' + [int][math]::Floor($ClaudeDirectInstallWaitMs / 60000) + 'min'
                $t5 = @(Write-ClaudeInstallDiag $ip '⑤ 받은 파일로 설치')
                Stop-ProcTree $ip $t5
            }
        }
        Write-Log ('install direct: step5 install ' + $ClaudeChannel + ' ' + $step5)
        # ⑤가 끝나고 파일이 제자리에 있으면 그대로 쓴다 · 아니면 받은 파일을 제자리에 둔다(옮기는 동안만 .jarvis-new)
        if (-not (($step5 -eq 'rc=0') -and (Test-Path -LiteralPath $exe))) {
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $exe) | Out-Null
            $tmp = $exe + '.jarvis-new'
            $placed = $false
            for ($try = 1; ($try -le 2) -and (-not $placed); $try++) {
                try {
                    Copy-Item -LiteralPath $dl -Destination $tmp -Force -ErrorAction Stop
                    Move-Item -LiteralPath $tmp -Destination $exe -Force -ErrorAction Stop
                    $placed = $true
                } catch {
                    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
                    Write-Log ('install direct: place try ' + $try + ' failed - ' + $_.Exception.Message)
                    if ($try -lt 2) { Start-Sleep -Seconds 3 }
                }
            }
            if (-not $placed) {
                Say ('     받은 파일을 제자리(' + (Redact $exe) + ')에 두지 못했습니다 — ' + (Get-FileStateWords $exe))
                return $false
            }
            Write-Log ('install direct: placed ' + (Redact $exe))
        }
        Remove-Item -LiteralPath $dl -Force -ErrorAction SilentlyContinue
        # 판정 = 제자리 파일이 판본을 답하는가(상한 있음)
        $vout = Join-Path $DlDir 'claude-version.txt'
        Remove-Item -LiteralPath $vout -Force -ErrorAction SilentlyContinue
        $vp = $null
        try { $vp = Start-Process -FilePath $exe -ArgumentList '--version' -NoNewWindow -PassThru -RedirectStandardOutput $vout -ErrorAction Stop } catch { $vp = $null }
        $vtext = ''
        if ($null -ne $vp) {
            if ($vp.WaitForExit($ClaudeVersionWaitMs)) {
                $vtext = [string](@(Get-Content -LiteralPath $vout -ErrorAction SilentlyContinue) | Select-Object -First 1)
            } else {
                try { $vp.Kill() } catch { }
                Write-Log 'install direct: --version timeout'
            }
        }
        Remove-Item -LiteralPath $vout -Force -ErrorAction SilentlyContinue
        if (-not ($vtext -match '[0-9]+\.[0-9]+\.[0-9]+')) {
            Say '     제자리에 둔 클로드가 판본을 답하지 않았습니다.'
            Write-Log ('install direct: --version no answer (' + $vtext + ')')
            return $false
        }
        Say ('     직접 받은 클로드가 판본을 답했습니다: ' + $vtext.Trim())
        Write-Log ('install direct: ok ' + $vtext.Trim() + ' - step5 ' + $step5)
        return $true
    } finally {
        $ProgressPreference = $saved
    }
}

# ── 하는 일 2 — 공식 설치기 호출 (멱등: 이미 있으면 건너뛴다) ─────
function Step-InstallClaude {
    if ($script:ClaudeOk) { Say '[2/10] 클로드가 이미 있습니다 — 건너뜁니다.'; return 0 }
    if (Get-Command claude -ErrorAction SilentlyContinue) {
        Say "[2/10] 이 컴퓨터의 클로드가 낡았습니다. 최신판을 설치합니다."
    }
    if ($Mode -eq 'dry')  { Say "[2/10] (dry-run) 설치기를 부르지 않았습니다. 부를 줄 = irm $ClaudeInstallUrl | iex"; return 0 }

    Say '[2/10] 클로드 코드를 설치합니다. 글자가 주르륵 올라갑니다 — 정상입니다.'
    #   호출부의 `$rc` 가 배열이 되고, 설치에 성공해도 `$rc -ne 0` 이 참이 된다.
    #   `iex` 는 설치기 본문을 현재 프로세스·현재 스코프에서 돌린다. 공식 `install.ps1` 은
    #   ⇒ in-process 로 돌리면 그 `exit` 가 부트스트랩을 통째로 그 자리에서 죽여 아래 실패 안내·
    #   재개 안내가 한 줄도 못 나간다. 맥판 `curl | bash` 는 자식 bash 라 같은 `exit` 가 부모를 못 죽인다
    $psExe = if ($PSVersionTable.PSVersion.Major -ge 6) { 'pwsh' } else { 'powershell' }
    #   -Wait 도 `& ` 도 쓰지 않는다: 둘 다 **한도 없이** 기다리므로, 백신 창 하나에 영원히 서 있게 된다
    #   (실사용자 3호 실기 · 07:09~07:20 화면 정지). 창은 살아 있는데 아무 말이 없으니 사람은 무엇을
    #   해야 할지 알 수 없다. ⇒ 띄워 놓고 지켜보며, 30초마다 한 줄을 적고, 상한을 넘기면 멈춘다.
    #   ⚠자식의 화면 출력은 그대로 이 창에 흐르게 둔다(리다이렉트하지 않는다) — 「글자가 주르륵」이
    #     정상이라고 바로 위에서 말했고, 리다이렉트는 자식 안에서 공식 설치기가 쓰는 명령을 흔든다.
    try {
        # 🔴자식이 한 말을 파일로도 남긴다(0.3.28) — 09-20 22:1x 실기 3대에서 [2/10] 이 1초에 끝났는데
        #   **자식이 무슨 말을 했는지 기록이 0** 이라 원인을 영영 못 골랐다.
        #   ⛔리다이렉트(-RedirectStandardOutput)는 쓰지 않는다 — 바로 위 주석대로 화면 흐름이 끊기고
        #     자식 안의 공식 설치기가 흔들린다. Start-Transcript 는 **화면으로도 흘려보내면서** 같은 글자를 파일에 적는다.
        $ClaudeInstallLog = Join-Path $JarvisHome 'claude-install.log'
        $script:ClaudeInstallLog = $ClaudeInstallLog
        $logQuoted = $ClaudeInstallLog -replace "'", "''"
        $childCmd = "try { Start-Transcript -Path '$logQuoted' -Force | Out-Null } catch { }; " +
                    "try { & ([scriptblock]::Create((irm '$ClaudeInstallUrl' -UseBasicParsing))) $ClaudeChannel } " +
                    "catch { try { Write-Host ('[claude-install error] ' + (`$_ | Out-String).Trim()) } catch { }; throw } " +
                    "finally { try { Stop-Transcript | Out-Null } catch { } }"
        $p = Start-ClaudeInstallChild $psExe $childCmd
    } catch {
        Say "[2/10] 실패: $($_.Exception.Message). 인터넷 연결을 확인해 주십시오. 아래 「다시 하시는 법」대로 다시 실행하시면 여기서부터 이어서 갑니다."
        $script:ShowRerun = $true
        return 4
    }
    # 같은 자리(J-AV-01)에서 이미 막혔던 컴퓨터는 상한을 5분으로 줄인다 — 한 기기가 10분 × 3회 = 30분을 썼다(2026-09-14).
    $prevHold = 0
    try { $ph = (Read-HelpAttempts).Codes['J-AV-01']; if ($ph) { $prevHold = [int]$ph.N } } catch { $prevHold = 0 }
    $waitCap = if ($prevHold -ge 1) { $ClaudeInstallRetryWaitMs } else { $ClaudeInstallWaitMs }
    Write-Log ('install wait cap ' + $waitCap + 'ms (J-AV-01 before: ' + $prevHold + ')')
    $waitedMs = 0
    $sinceNoteMs = 0
    $avShown = ''
    # 0.3.38 백신 보류 1분 판정(위 「백신 보류 1분 판정」) — 재유발 1회 상한 · 붙든 파일을 못 치우면 직접 받기로도 가지 않는다(같은 자리에서 또 막힌다)
    $avWatch = New-AvHoldWatch 'vendor' $ClaudeVendorDlDir 0 $ClaudeInstallLog 0
    $avRetried = $false; $avStuck = $false; $avFront = $false
    while ((-not $p.HasExited) -and ($waitedMs -lt $waitCap)) {
        Start-Sleep -Milliseconds 1000
        $waitedMs += 1000
        $sinceNoteMs += 1000
        if (Test-AvHoldStall $avWatch $waitedMs) {
            if ($script:AvRetriggered) {
                # 두 번째 판정 — 다시 받지 않고(재유발 한 번뿐) 더 기다리지도 않는다: 진단·끄기 뒤 J-AV-01 길(안내는 첫 판정 때 나갔다)
                Write-Log 'av hold judged again (공식 설치기): no second retrigger - J-AV-01'
                Stop-ProcTree $p @(Write-ClaudeInstallDiag $p '1분 멈춤 · 두 번째')
                $avStuck = $true; break
            }
            $script:AvRetriggered = $true; $avRetried = $true
            if (-not (Invoke-AvHoldRetrigger $p $avWatch '공식 설치기')) { $avStuck = $true; break }
            try { $p = Start-ClaudeInstallChild $psExe $childCmd } catch { Write-Log ('av hold: relaunch failed - ' + $_.Exception.Message); $avStuck = $true; break }
            Write-Log 'av hold: relaunched official installer once'
            $avWatch = New-AvHoldWatch 'vendor' $ClaudeVendorDlDir 0 $ClaudeInstallLog $waitedMs
            $sinceNoteMs = 0
            continue
        }
        if ($avRetried -and (-not $avFront) -and (($waitedMs % 5000) -eq 0)) { $avFront = [bool](Show-AvWindowFront) }
        if ($sinceNoteMs -ge ($InstallNoteEverySec * 1000)) {
            $sinceNoteMs = 0
            # 🔴[int] 는 반올림이다 — 1분 30초가 「2분 30초」로 찍혀 시간이 뒤죽박죽이었다(2026-09-14 사진). 버림으로 센다.
            $mm = [int][math]::Floor($waitedMs / 60000); $ss = [int][math]::Floor($waitedMs / 1000) % 60
            # 0.3.38: 창을 보지 않았으면 창을 전제로 말하지 않는다(09-30 노트북 — 창 없는 10분 내내 「파일 전송」을 누르라고 했다) · 버튼 이름은 창이 보였을 때 아래 줄이 말한다
            Say ("     아직 설치 중입니다 (" + $mm + "분 " + $ss + "초 지남 · 최대 " + [int]($waitCap / 60000) + "분). 작업 표시줄이나 화면 오른쪽 아래에 백신 확인 창이 있으면 그 창의 안내대로 진행을 허용해 주세요.")
            Send-Progress '2/10' 'wait' ([int]($waitedMs / 1000)) $null $null
            if ($waitedMs -ge 180000) { Send-EvidenceOnce 'stall' }   # v0.3.18 — 대기 3분 이상 = 정체 증거
            # 백신 창으로 보이는 창 제목이 떠 있으면 그 이름을 그대로 적는다(읽기만 · 바뀌었을 때만)
            $av = @(Get-AvWindowTitles)
            if (($av.Count -gt 0) -and ($av[0] -cne $avShown)) {
                $avShown = $av[0]
                Say ('     지금 떠 있는 창 가운데 백신 창으로 보이는 것: 『' + $av[0] + '』 — 그 창의 안내대로 진행을 허용해 주세요' + (Get-AvButtonHint $av[0]) + '.')
            }
        }
    }
    $held = $false
    $direct = $false
    if ($avStuck) {
        # 붙든 파일을 못 지웠다(또는 다시 띄우지 못했다) — 공식 설치기는 판정 때 이미 멈췄다 · 같은 파일을 직접 받아도 같은 자리에서 막힌다
        $held = $true
    } elseif (-not $p.HasExited) {
        $held = $true
        Say ("[2/10] 설치가 " + [int]($waitCap / 60000) + "분 안에 끝나지 않았습니다.")
        # ⑴무엇이 살아 있었는지 적는다 ⑵공식 설치기를 멈추고 같은 공식 파일을 직접 받아 이어 간다(위 「상한에 닿았을 때」)
        $tree = @(Write-ClaudeInstallDiag $p '공식 설치기')
        Stop-ProcTree $p $tree
        Say '     공식 설치기를 멈추고, 같은 공식 자리에서 클로드 파일을 직접 받아 설치를 이어 갑니다(백신 검사는 그대로 받습니다).'
        $direct = (@(Install-ClaudeDirect)[-1] -eq $true)
    }
    if ($held -and (-not $direct)) {
        # 조용히 다음 단계로 가지 않는다. 여기서 멈춰야 사람이 무엇을 누를지 알게 된다.
        # help-cases-1029(도움 KXA5QUM5 10-21): 백신 창은 한 번도 안 보였고 1분 멈춤 판정도 없었는데(받던 파일이 자라고 있었다)
        #   「백신이 붙들고 있다」고 단정했다 — 그 기기는 진행 보고 전송도 시간 초과였다(느린 망 쪽 근거).
        #   ⇒ 백신 근거(창 제목 · 1분 멈춤 판정)가 하나라도 있을 때만 백신을 앞에 세운다. 없으면 「느린 인터넷 또는 백신 — 가능성」으로 말한다.
        $avNow = @(Get-AvWindowTitles)
        $avEvidence = ([bool]$avShown) -or ($avNow.Count -gt 0) -or $avRetried -or $avStuck
        Write-Log ('J-AV-01 by: av-evidence=' + $avEvidence + ' (window=' + ([bool]$avShown -or ($avNow.Count -gt 0)) + ' stall=' + ($avRetried -or $avStuck) + ' progress-fail-run=' + [int]$script:ProgressFailRun + ')')
        Add-ReportLines @('', '## [2/10] 백신과 느린 인터넷 가르기', ('- 백신으로 보이는 창: ' + $(if ([bool]$avShown -or ($avNow.Count -gt 0)) { '보였다' } else { '한 번도 안 보였다' }) + ' · 1분 멈춤 판정: ' + $(if ($avRetried -or $avStuck) { '있었다' } else { '없었다' }) + ' · 진행 보고 연속 실패: ' + [int]$script:ProgressFailRun + '회'), ('- 판정: ' + $(if ($avEvidence) { '백신 쪽 근거 있음' } else { '백신 근거 없음 — 느린 인터넷 또는 백신(가능성 · 확정 아님)' })))
        if ($avEvidence) { Write-JCode 'J-AV-01' '백신 창이 설치 파일을 붙들고 있는 것으로 보입니다' }
        else { Write-JCode 'J-AV-01' '설치 파일을 시간 안에 다 받지 못했습니다(느린 인터넷 또는 백신 — 가능성)' }
        if ($prevHold -ge 1) {
            # 같은 자리 2회째부터 — 현장에서 통한 처방(공식 설치기를 도우미 밖에서 직접)을 설치기가 먼저 알린다
            Say '     클로드 공식 설치기를 이 도우미 밖에서 직접 돌려 보실 수도 있습니다 — 새 PowerShell 창에 아래 한 줄을 붙여넣고 Enter:'
            Say ('     & ([scriptblock]::Create((irm ' + $ClaudeInstallUrl + '))) ' + $ClaudeChannel)
            Say '     「Installation complete」 가 보이면 그 창을 닫고 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        }
        if (-not $avEvidence) {
            Say '     백신 창은 한 번도 보이지 않았습니다. 인터넷이 느려 시간 안에 다 받지 못했을 가능성이 있습니다(백신일 수도 있습니다).'
            Say '     와이파이가 약하면 공유기 가까이에서, 또는 휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤 다시 실행해 보십시오.'
            Say '     작업 표시줄이나 화면 오른쪽 아래에 백신 창이 보이면 그 창의 안내대로 진행을 허용해 주십시오.'
            Set-NextStepRerun '인터넷 연결을 확인하시고(가능하면 다른 인터넷으로), 백신 확인 창이 보이면 허용하신 뒤 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
            $script:ShowRerun = $true
            return 4
        }
        Say-AntivirusHold '클로드 설치 파일 (이름이 claude 로 시작하는 파일)'
        Set-NextStepRerun '작업 표시줄이나 화면 오른쪽 아래에 백신 확인 창이 있으면 그 창의 안내대로 진행을 허용하신 뒤, 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        return 4
    }
    # PowerShell 5.1 은 갓 끝난 프로세스의 ExitCode 를 늦게 채우는 일이 있다(검토 지적 채택).
    #   WaitForExit() 를 한 번 더 부른다 — 이미 끝났으므로 곧바로 돌아온다.
    # 🔴⛔**읽지 못한 값을 0(성공)으로 덮지 않는다** — 그러면 실패 코드를 우리가 삼킨다.
    #   실측 2026-09-09(러너 run 34289192025 · 대조 34271220513): 설치기가 오류로 죽었는데 화면에는
    #   「설치기는 끝났는데 … 설치기 종료 코드: 0」이 나갔다. 같은 실패를 앞 판은 「실패 (종료 코드 1)」로
    #   적었다. 사람이 읽는 문장이 **설치기가 성공한 것처럼** 바뀐 것이다 — 첫 판(0 으로 덮기)이 만든 후퇴다.
    #   ⇒ 못 읽었으면 못 읽었다고 적고, 판정은 이 파일 원래 규칙 — **클로드 명령이 답하는가** — 로 넘긴다.
    [void]$p.WaitForExit()
    $installRc = $p.ExitCode
    $rcShown = if ($null -eq $installRc) { '읽지 못함' } else { [string]$installRc }
    # 0.3.53(도움 K3JSZXRF 12-16): claude.ai 와 안전 연결만 못 맺었으면(그 기기 = Let's Encrypt 뿌리 인증서 없음) 멈추기 전에
    #   같은 공식 파일을 클로드의 다른 공식 자리(downloads.claude.ai · Google 인증서)에서 직접 받아 확인값 대조 뒤 이어 간다.
    #   그날 사람 손으로 통한 길(bootstrap.ps1 를 그 자리에서 받기)과 같은 자리다. 실패하면 아래 종전 J-NET-04 갈래 그대로.
    $directTrust = $false
    if ((-not $direct) -and (-not (Test-Path -LiteralPath (Join-Path $env:USERPROFILE '.local\bin\claude.exe'))) -and (Test-ClaudeTlsTrustFail)) {
        Write-Log ('J-NET-04 pre: tls-trust probe=' + $script:InstallUrlProbe + ' -> install direct')
        Say '[2/10] 이 인터넷에서 claude.ai 와 안전한 연결을 맺지 못했습니다 — 같은 공식 파일을 클로드의 다른 공식 자리(downloads.claude.ai)에서 직접 받아 이어 갑니다(확인값 대조).'
        $directTrust = (@(Install-ClaudeDirect)[-1] -eq $true)
        Write-Log ('J-NET-04 pre: install direct result=' + $directTrust)
        if ($directTrust) { $direct = $true }
    }
    if ($direct) {
        # 직접 받은 파일이 판본을 답했다 — 멈춘 공식 설치기는 우리가 껐으므로 그 종료 코드는 판정에 쓰지 않는다
        $rcShown = $(if ($directTrust) { '공식 설치기는 claude.ai 안전 연결 실패 · 직접 받은 파일' } else { '공식 설치기는 멈춤 · 직접 받은 파일' })
    } elseif ($null -eq $installRc) {
        Say '[2/10] 설치기가 끝났는데 종료 코드를 읽지 못했습니다 — 숫자 대신 클로드 명령이 답하는지로 판정합니다.'
    } elseif ($installRc -ne 0) {
        # v0.3.32(운영자 판정 · 도움 KW67JGJG 범위 확대): 종료 코드를 읽은 기계도
        #   파일이 없고 1-7 망 점검에 실패 행이 있으면 같은 원인·같은 처방(J-DL-07 · 다른 인터넷)으로 보낸다 — 앞 판은 일반 「다시 실행」이었다.
        $rcExe = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
        if ((-not (Test-Path -LiteralPath $rcExe)) -and (Test-ClaudeTlsTrustFail)) {
            Write-ClaudeTlsTrustFailed ("     설치기 종료 코드: $installRc · 클로드 파일: 없음")
            return 4
        }
        if ((-not (Test-Path -LiteralPath $rcExe)) -and $script:NetFailed) {
            Write-Log ('J-DL-07 by: net-failed rc=' + $installRc)
            Say "[2/10] 설치기가 오류로 끝났고(종료 코드 $installRc) 파일이 생기지 않았습니다. 처음 점검에서 인터넷 연결이 한 곳 이상 실패했습니다."
            Write-JCode 'J-DL-07' '클로드를 내려받는 서버에 닿지 못한 것으로 보입니다'
            Set-NextStepRerun '휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤, 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
            Say ('     내려받는 자리 점검 결과: ' + (Get-DlProbeWords))
            Show-ClaudeInstallLogTail
            $script:ShowRerun = $true
            return 4
        }
        $instFail = Get-ClaudeInstallFailKind
        if ((-not (Test-Path -LiteralPath $rcExe)) -and $instFail) {
            Write-ClaudeInstallFailed $instFail ("     설치기 종료 코드: $installRc · 클로드 파일: 없음")
            return 4
        }
        Say "[2/10] 실패 (종료 코드 $installRc). 아래 「다시 하시는 법」대로 다시 실행하시면 여기서부터 이어서 갑니다."
        # v0.3.32(③ · 도움 KW67JGJG): 이 갈래는 설치기가 한 말을 한 줄도 남기지 않았다 — 다음 진단이 추정이 되지 않게 꼬리를 붙인다.
        Show-ClaudeInstallLogTail
        $script:ShowRerun = $true
        return 4
    }
    #   ⇒ 이 프로세스의 `$env:Path` 를 사용자·시스템 환경변수에서 다시 읽어 붙인다.
    try {
        $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' +
                    [Environment]::GetEnvironmentVariable('Path','User')
    } catch { }
    # 🔴설치기가 PATH 를 안 심으므로 우리가 심는다(2026-09-06). 위 갱신 **뒤에** 부른다 —
    #   위 줄이 이 창의 PATH 를 통째로 덮어쓰므로, 앞에서 붙였다면 여기서 지워진다.
    [void](Seed-LocalBinPath)
    # 0.3.39: 이름으로 안 잡혀도 공식 자리(~\.local\bin\claude.exe)의 파일이 판본을 답하면 그 전체 경로로 이어 간다 —
    #   사용자 PATH 쓰기가 막힌 기기는 새 창·재시작으로도 이름이 안 잡힌다(도움 실사례 10-01 · J-PATH-01 로 멈췄다).
    #   이 프로세스 안에서만 별칭을 둔다 — 뒤 단계의 `& claude`·Test-ClaudeAuthCmd·Invoke-ClaudeCli 가 그대로 잡는다.
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        $fullExe = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
        $fullVer = ''
        if (Test-Path -LiteralPath $fullExe -PathType Leaf) { try { $fullVer = [string]((@(& $fullExe --version 2>$null) | Select-Object -First 1)) } catch { $fullVer = '' } }
        if ($fullVer -match '\d+\.\d+\.\d+') {
            Set-Alias -Name claude -Value $fullExe -Scope Global
            Write-Log ('claude by full path: ' + (Redact $fullExe) + ' · ' + $fullVer + ' · user PATH denied=' + [bool]$script:UserPathDenied)
            if ($script:UserPathDenied) {
                Say '     이 컴퓨터는 사용자 환경 변수(PATH)를 바꾸지 못하게 막혀 있습니다 — 이번 설치는 클로드를 전체 경로로 불러 그대로 이어 갑니다.'
                Add-ReportLines @('', '## [2/10] 사용자 PATH 쓰기 거부', ('- 사용자 PATH 에 ~\.local\bin 을 넣지 못했습니다(쓰기 거부) — 클로드를 전체 경로로 불러 이어 갔습니다 · 재부팅 뒤 새 창에서는 claude 이름이 안 잡힐 수 있습니다'))
            }
        }
    }
    # 실행 결과 검사 = 설치기의 종료 코드가 아니라 명령이 답하는가
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        #   「창을 새로 열고 다시」만 말하면 사람은 같은 자리를 돈다(실사용자 1차 제보). 사실 3개를 같이 적는다 —
        #   파일이 있는가 · 사용자 PATH 에 들어갔는가 · 설치기 종료 코드. 이 세 값이 다음 판정을 가른다.
        $exe = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
        $bin = (Join-Path $env:USERPROFILE '.local\bin').TrimEnd('\')
        $inUser = '아니오'
        $u = [Environment]::GetEnvironmentVariable('Path','User')
        # 🔴루프 변수는 $p 가 아니다(dbg-D5 F6) — $p 는 위에서 띄운 설치기 프로세스다. 같은 이름으로 돌면
        #   아래 걸린 시간($p.StartTime·ExitTime)이 늘 빈칸이 되어 빠른 종료 갈래(J-PS32-01·J-DL-07)가 죽고 J-PATH-01 로 오진했다.
        if ($u) { foreach ($pathEntry in ($u -split ';')) { if ($pathEntry -and ([Environment]::ExpandEnvironmentVariables($pathEntry).TrimEnd('\') -ieq $bin)) { $inUser = '예'; break } } }
        $hasExe = if (Test-Path $exe) { '예' } else { '아니오' }
        # 🔴2026-09-17(c8): J-PATH-01(처방 = 재시작)로 판정하기 **전에**
        #   「설치기가 3초도 안 돼 끝났고 파일도 안 생겼다」 갈래를 먼저 가른다 — 32비트 PowerShell 에서
        #   막힌 설치기는 재시작해도 안 풀린다(원인이 프로세스 비트수라 재시작과 무관하다).
        $elapsedSec = $null
        try { if ($p.StartTime -and $p.ExitTime) { $elapsedSec = [int]($p.ExitTime - $p.StartTime).TotalSeconds } } catch { }
        if ((-not [Environment]::Is64BitProcess) -and ($hasExe -eq '아니오') -and ($null -ne $elapsedSec) -and ($elapsedSec -lt 3)) {
            Say '[2/10] 설치기가 시작한 지 3초도 안 돼 끝났고 파일도 생기지 않았습니다.'
            Write-JCode 'J-PS32-01' '32비트 PowerShell(Windows PowerShell (x86))에서는 공식 설치기가 조용히 실패합니다'
            Set-NextStepRerun '시작 메뉴에서 (x86) 이 붙지 않은 「Windows PowerShell」을 찾아 여신 뒤, 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
            Say "     파일 있음: $hasExe ($(Redact $exe)) · 사용자 PATH 등록: $inUser · 설치기 종료 코드: $rcShown · 설치기 걸린 시간: ${elapsedSec}초"
            Say '     이 화면을 사진으로 남겨 주십시오.'
            $script:ShowRerun = $true
            return 4
        }
        # 🔴2026-09-21(설치기 0.3.28): 32비트가 아닌데도 **설치기가 곧바로 죽고 파일이 안 생겼다**면
        #   재시작(J-PATH-01)은 처방이 아니다 — 그 기계는 받아 오지 못한 것이다(09-20 22:1x 깨끗한 기계 3대).
        #   ★판정은 「빨리 끝났다」 하나로 하지 않는다: 받는 자리 점검(1-7)이 무엇이라 답했는지를 함께 적어
        #     사람이 읽는 문장과 다음 판정이 같은 근거를 보게 한다.
        # 🔴v0.3.32(도움 KW67JGJG 09-21 23:49 · 같은 기기 09-20 2JZH3G77 · J-PATH-01 2회째):
        #   걸린 시간을 못 읽은 기계(종료 코드도 못 읽음)는 위 「빨리 끝났다」 판정이 서지 않아 재시작 처방(J-PATH-01)으로 떨어졌다.
        #   ⇒ 파일이 없고 **1-7 망 점검에 실패 행이 있으면** 걸린 시간과 무관하게 같은 갈래(다른 인터넷으로)로 보낸다.
        $fastExit = (($null -ne $elapsedSec) -and ($elapsedSec -lt $ClaudeInstallFastExitSec))
        if (($hasExe -eq '아니오') -and (Test-ClaudeTlsTrustFail)) {
            Write-ClaudeTlsTrustFailed ("     파일 있음: $hasExe ($(Redact $exe)) · 사용자 PATH 등록: $inUser · 설치기 종료 코드: $rcShown · 설치기 걸린 시간: ${elapsedSec}초")
            return 4
        }
        if (($hasExe -eq '아니오') -and ($fastExit -or $script:NetFailed)) {
            Write-Log ('J-DL-07 by: ' + $(if ($fastExit) { 'fast-exit' } else { 'net-failed' }) + ' (elapsed=' + $elapsedSec + ' netFailed=' + $script:NetFailed + ')')
            if ($fastExit) { Say ('[2/10] 설치기가 시작한 지 ' + $ClaudeInstallFastExitSec + '초도 안 돼 끝났고 파일도 생기지 않았습니다.') }
            else { Say '[2/10] 설치기는 끝났는데 파일이 생기지 않았습니다. 처음 점검에서 인터넷 연결이 한 곳 이상 실패했습니다.' }
            Write-JCode 'J-DL-07' '클로드를 내려받는 서버에 닿지 못한 것으로 보입니다'
            Set-NextStepRerun '휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤, 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
            Say ("     파일 있음: $hasExe ($(Redact $exe)) · 사용자 PATH 등록: $inUser · 설치기 종료 코드: $rcShown · 설치기 걸린 시간: ${elapsedSec}초")
            Say ('     내려받는 자리 점검 결과: ' + (Get-DlProbeWords))
            Show-ClaudeInstallLogTail
            $script:ShowRerun = $true
            return 4
        }
        # help-cases-1029: 파일이 없고 설치기가 스스로 실패를 말했으면 PATH 문제가 아니다 — 깔린 적이 없다(위 Get-ClaudeInstallFailKind).
        $instFail = Get-ClaudeInstallFailKind
        if (($hasExe -eq '아니오') -and $instFail) {
            Write-ClaudeInstallFailed $instFail ("     파일 있음: $hasExe ($(Redact $exe)) · 사용자 PATH 등록: $inUser · 설치기 종료 코드: $rcShown")
            return 4
        }
        Say '[2/10] 설치기는 끝났는데 claude 명령이 아직 안 잡힙니다.'
        Write-JCode 'J-PATH-01' '깔렸는데 이 창에서 명령을 찾지 못합니다'
        Set-NextStepRerun 'PowerShell 창을 새로 열고 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        Say "     파일 있음: $hasExe ($(Redact $exe)) · 사용자 PATH 등록: $inUser · 설치기 종료 코드: $rcShown"
        Show-ClaudeInstallLogTail
        Say '     이 화면을 사진으로 남겨 주십시오. PowerShell 창을 새로 열고 아래 「다시 하시는 법」대로 다시 실행하시면 여기서부터 이어서 갑니다.'
        $script:ShowRerun = $true
        return 4
    }
    if (-not (Test-ClaudeAuthCmd)) {
        Say '[2/10] 설치는 끝났는데 아직 낡은 판본이 잡힙니다.'
        Write-JCode 'J-VER-01' '낡은 판본이 먼저 잡혀 로그인 명령을 모릅니다'
        Set-NextStepRerun 'PowerShell 창을 새로 열고 아래 「다시 하시는 법」대로 다시 실행해 주십시오. 판올림부터 이어서 갑니다.'
        return 4
    }
    $script:ClaudeOk = $true
    Say "[2/10] 완료: $((Invoke-ClaudeCli --version | Select-Object -First 1)) ($(Redact (Get-Command claude).Source))"
    return 0
}

# ── 하는 일 3 — 로그인 유도 + 완료 감지 ───────────────────────────
# 🔴v0.3.17(2026-09-15) — 로그인은 **새로 뜬 창**에서 한다. 설치 창은 그 창을 지켜보기만 한다.
#   왜: 벤더 로그인 화면(주소·코드 입력 칸)이 우리 안내문과 같은 창에 섞였다 — 60초마다 끼어드는 안내가 코드 칸을 밀어 올렸을 수 있다(추론 · 실측 아님).
#   붙여넣을 창도 「이 창」이라고만 적혀 있었다. 워크숍 로그인 막힘 9건(2026-09-14)에서 현장에 통한 처방은 「클로드를 따로 실행해 로그인」이었다.
#   ⚠옛 방식의 표준입출력 가로채기는 원인이 아니었다(동료 판정 2026-09-15 · 표본 3건 모두 벤더 도구가 20분 내내 살아 있었다) — 새 창의 근거는 화면 분리와 붙여넣을 창 하나다.
#   ⇒ 벤더 화면을 온전히 보이게 떼어 내고, 붙여넣을 창을 하나(새로 뜬 로그인 창)로 정한다. 설치 창은 조용히 기다리고 경과는 창 제목에만 적는다.
#   완료 판정 = 로그인 확인 명령(auth status)의 답 + 로그인 파일(.credentials.json)이 이번에 생겼거나 고쳐졌는가.
#   ⚠새 창이 실제로 어떻게 보이는지(주소가 찍히는가 · 창이 저절로 닫히는가)는 윈도우 실기로만 잰다 — 흉내 시험은 판정·상한·기록만 잰다.
$script:LoginRc = 0
$script:LoginStage = ''
function Set-LoginStage([string]$s) {
    # 어디서 끝났는지를 기록 끝부분(원격 보고에 실린다)에서 바로 가를 수 있게 단계 표지를 남긴다
    $script:LoginStage = $s
    Write-Log ('login stage: ' + $s)
}
# 로그인 파일 — 옮기기 단계(아래 · 같은 자리)와 같은 경로. 내용은 읽지 않는다(시각·크기만).
function Get-LoginCredStamp {
    $fi = New-Object System.IO.FileInfo ([System.IO.Path]::Combine($env:USERPROFILE, '.claude', '.credentials.json'))
    if (-not $fi.Exists) { return @{ Exists = $false; Ticks = [long]0; Length = [long]0 } }
    return @{ Exists = $true; Ticks = [long]$fi.LastWriteTimeUtc.Ticks; Length = [long]$fi.Length }
}
# 「있다」가 아니라 「이번에 생겼거나 고쳐졌다」로 본다 — 예전 로그인이 남긴 파일로 성공을 선언하지 않는다.
#   ⚠크기 하한 100바이트 = 토큰이 든 파일은 수백 바이트다. 빈 껍데기(「{}」)가 쓰였을 때 성공으로 읽지 않기 위한 선이다.
function Test-LoginCredFresh($before) {
    $now = Get-LoginCredStamp
    if ((-not $now.Exists) -or ($now.Length -lt 100)) { return $false }
    if (-not $before.Exists) { return $true }
    return ($now.Ticks -ne $before.Ticks)
}
# 판정 — 확인 명령이 답하면 그 답이 이긴다(「아니다」라고 답하면 파일이 새로 생겨도 아니다).
#   답을 받지 못했을 때(명령이 없어졌거나 답의 모양이 바뀌었을 때)만 파일로 판정한다 — 확인 명령은 벤더 문서에 없어 언제든 바뀔 수 있다.
function Resolve-LoginDone([string]$authText, $credBefore) {
    if ($authText -match '"loggedIn"\s*:\s*true') { return 'status' }
    if ($authText -match '"loggedIn"\s*:\s*false') { return '' }
    if (Test-LoginCredFresh $credBefore) { return 'file' }
    return ''
}
# 🔴확인 명령 한 번에도 상한을 건다(교차 검토 지적 채택 2026-09-15) — 상한 없이 부르면 벤더 도구가 멈추는 순간
#   이 창의 20분 상한까지 함께 멈춘다(창이 살아 있는 동안에도 부르게 되면서 생긴 자리다).
#   ⇒ 따로 띄워 출력은 임시 파일로 받고 상한에 닿으면 끈다. 못 띄우면 던진다(부르는 쪽이 「실행 실패」로 센다) · 상한이면 빈 답(= 답 없음).
function Get-LoginStatusText($exe) {
    $out = [System.IO.Path]::GetTempFileName()
    $err = [System.IO.Path]::GetTempFileName()
    $p = $null
    try {
        $p = Start-Process -FilePath $exe -ArgumentList 'auth','status' -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err -ErrorAction Stop
        if (-not $p.WaitForExit($LoginStatusWaitMs)) {
            try { $p.Kill() } catch { }
            # 끈 뒤 끝나기를 잠깐 기다린다 — 출력 파일을 쥔 채 지우러 가지 않게(교차 검토 두 번째 지적).
            #   ⚠상한 없는 WaitForExit() 로 기다리면 끄기가 안 먹힌 경우 이 자리가 다시 상한 없는 대기가 된다 ⇒ 2초로 묶는다.
            try { [void]$p.WaitForExit(2000) } catch { }
            Write-Log ('login status timeout ' + [int]($LoginStatusWaitMs / 1000) + 's: killed')
            return ''
        }
        return [System.IO.File]::ReadAllText($out)
    } finally {
        if ($p) { try { $p.Dispose() } catch { } }
        Remove-Item -LiteralPath $out, $err -Force -ErrorAction SilentlyContinue
    }
}
# 구독 종류만 떼어 적는다(다음 워크숍 준비 자료) — 같은 답에 든 이메일·조직 이름은 적지 않는다.
function Get-LoginSubscription([string]$authText) {
    if ($authText -match '"subscriptionType"\s*:\s*"([A-Za-z0-9_-]{1,32})"') { return $Matches[1] }
    return 'unknown'
}
# 승인 프로세스가 끝나면(스스로든 상한이든) 몇 초 간격으로 몇 번만 묻고 곧바로 갈래를 정한다.
#   🔴예전에는 여기서 10분을 더 기다렸다 — 승인 프로세스가 이미 끝났으면 그 뒤에 로그인이 될 길이 없어 헛 대기였다(2026-09-15 표본 · 실제 11분).
function Confirm-LoginAfterExit($exe, $credBefore) {
    $fails = 0
    for ($i = 1; $i -le $LoginConfirmTries; $i++) {
        $auth = ''
        try { $auth = Get-LoginStatusText $exe } catch {
            $auth = ''
            $fails++
            $why = (($_ | Out-String) -replace '\s+', ' ').Trim()
            Write-Log ('login poll failed ' + $fails + ': ' + $_.Exception.GetType().FullName + ' - ' + $why.Substring(0, [Math]::Min(300, $why.Length)))
        }
        $by = Resolve-LoginDone $auth $credBefore
        if ($by) { return @{ By = $by; Auth = $auth; Fails = $fails; Note = ('로그인 됨 · ' + $i + '번째 확인 · 판정 ' + $by) } }
        if ($i -lt $LoginConfirmTries) { Start-Sleep -Seconds $LoginPollInterval }
    }
    return @{ By = ''; Auth = ''; Fails = $fails; Note = ('로그인 안 됨 · 확인 ' + $LoginConfirmTries + '회 · 그 가운데 실행 실패 ' + $fails + '회') }
}
# 상한에 닿은 실패에서만 묻는다 — 성공한 사람에게는 손이 하나도 늘지 않는다. 답은 분류 표지로만 적는다(개인정보 아님).
$LoginAnswerTags = @{ '1' = 'browser-not-opened'; '2' = 'no-approval-screen'; '3' = 'approved-code-rejected'; 'enter' = 'unknown'; 'timeout' = 'no-answer'; 'no-input' = 'no-console-input' }
# 질문 전에 이 설치 창에 쌓여 있던 글자 수 — 코드를 로그인 창이 아니라 이 창에 붙여넣었는지 가르는 표지(글자 자체는 읽고 버린다 · 적지 않는다)
function Get-LoginStrayKeyCount {
    $n = 0
    try { while ([Console]::KeyAvailable -and ($n -lt 10000)) { [void][Console]::ReadKey($true); $n++ } } catch { return -1 }
    return $n
}
# ── 코드 넣기 (2026-09-15 윈도우 샌드박스 첫 실제 로그인) ─────────
# 🔴설치기가 띄운 로그인 창이 붙여넣기도 타이핑도 받지 못했다(오른쪽 단추·Ctrl+Shift+V·창 메뉴 전부 · 브라우저 주소창 타이핑은 정상).
#   벤더 도구(2.1.272 바이너리 실측)는 코드를 화면 입력 칸이 아니라 **표준 입력의 한 줄**로 읽는다 — 「코드#state」로 갈라 둘 다 있어야 받는다.
#   ⇒ 로그인 프로세스의 입력을 설치기가 쥐고, 사람이 브라우저에서 복사한 코드를 설치기가 그 입력에 한 줄로 넣는다(사람 손 = 승인 + 복사).
#   ★복사된 내용은 코드 모양일 때만 쓴다 — 모양이 아닌 내용은 읽고 버린다(기록·해시 0). 코드 자체도 기록에 안 남긴다(횟수만).
#   ★로그인을 연 순간 이미 복사돼 있던 코드(예전 시도의 코드)는 넣지 않는다 · 같은 코드는 한 번만 넣는다 · 한 번 연 로그인에서 최대 $LoginClipMaxSends 회.
#   ★폴백 — 복사된 내용을 못 읽는 기기: 이 설치 창에 붙여넣고 Enter 를 누르면 설치기가 같은 입력으로 넘긴다(이 창의 읽기는 PowerShell 자신이 한다).
# 문자 = 주소에 그대로 실리는 문자(영문·숫자·- . _ ~) · 「#」 은 정확히 하나. 1100자가 넘는 내용은 다듬지도 맞춰 보지도 않고 버린다(큰 복사 내용을 2초마다 다루지 않게).
function Test-LoginCodeShape([string]$s) {
    if (($null -eq $s) -or ($s.Length -gt 1100)) { return $false }
    return ($s.Trim() -cmatch '^[A-Za-z0-9._~-]{16,512}#[A-Za-z0-9._~-]{16,512}$')
}
function Get-LoginClipText {
    try { return [string](Get-Clipboard -Raw -ErrorAction Stop) } catch { return $null }
}
function Get-LoginTextHash([string]$s) {
    if (-not $s) { return '' }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return [System.BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($s))) } finally { $sha.Dispose() }
}
# 로그인 프로세스를 입력을 설치기가 쥔 채로 띄운다 — 출력은 이 설치 창에 그대로 찍힌다(주소가 보인다). 못 띄우면 던진다.
function Start-LoginPipeProc {
    param([string]$FilePath, [string[]]$ArgumentList)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $FilePath
    $psi.Arguments = ($ArgumentList -join ' ')
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    return [System.Diagnostics.Process]::Start($psi)
}
function Send-LoginCode($proc, [string]$code) {
    try {
        if ($proc.HasExited) { return $false }
        $proc.StandardInput.WriteLine($code.Trim())
        $proc.StandardInput.Flush()
        return $true
    } catch { return $false }
}
# 설치 창에 쌓인 글자를 기다리지 않고 읽어, 한 줄이 끝났으면 돌려준다(아니면 $null). 글자는 화면에 * 로만 보이고 기록에 안 남는다.
$script:LoginTypedBuf = ''
$script:LoginTypedKeys = 0   # 설치 창에서 읽은 글자 수(보고용 · 글자 자체는 적지 않는다)
$script:LoginCtrlC = 0       # (Q6LNC844) 로그인 대기 중 설치 창에서 누른 Ctrl+C 횟수 — 처음 한 번만 적고 알린다
function Read-LoginTypedLine {
    try {
        while ([Console]::KeyAvailable) {
            $k = [Console]::ReadKey($true)
            $script:LoginTypedKeys++
            # (Q6LNC844) 대기 동안 Ctrl+C 는 중단이 아니라 글자로 들어온다(Step-Login 의 TreatControlCAsInput) — 버리고, 처음 한 번만 적고 알린다.
            if (($k.KeyChar -eq [char]3) -or (($k.Key -eq [ConsoleKey]::C) -and (($k.Modifiers -band [ConsoleModifiers]::Control) -ne 0))) {
                $script:LoginCtrlC++
                if ($script:LoginCtrlC -eq 1) {
                    Write-Log 'login wait: Ctrl+C in installer window — ignored (설치는 이어간다)'
                    [Console]::WriteLine()
                    Say '     Ctrl+C 로는 설치가 멈추지 않습니다(로그인을 기다리는 동안). 주소를 복사하시려면 마우스로 끌어 선택한 뒤 마우스 오른쪽 단추를 누르십시오. 멈추시려면 이 창을 닫으십시오.'
                }
                continue
            }
            if ($k.Key -eq [ConsoleKey]::Enter) {
                $line = $script:LoginTypedBuf
                $script:LoginTypedBuf = ''
                [Console]::WriteLine()
                return $line
            }
            if ($k.Key -eq [ConsoleKey]::Backspace) {
                if ($script:LoginTypedBuf.Length -gt 0) { $script:LoginTypedBuf = $script:LoginTypedBuf.Substring(0, $script:LoginTypedBuf.Length - 1); [Console]::Write("`b `b") }
                continue
            }
            if (([int]$k.KeyChar -ge 32) -and ($script:LoginTypedBuf.Length -lt 1100)) { $script:LoginTypedBuf += [string]$k.KeyChar; [Console]::Write('*') }
        }
    } catch { }
    return $null
}
function Read-LoginFailKey([int]$waitSec) {
    try {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        while ($sw.Elapsed.TotalSeconds -lt $waitSec) {
            if ([Console]::KeyAvailable) {
                $k = [Console]::ReadKey($true)
                if ([string]$k.KeyChar -match '^[123]$') { return [string]$k.KeyChar }
                if ($k.Key -eq [ConsoleKey]::Enter) { return 'enter' }
            } else {
                Start-Sleep -Milliseconds 200
            }
        }
        return 'timeout'
    } catch { return 'no-input' }
}
function Invoke-LoginFailQuestion {
    $stray = Get-LoginStrayKeyCount
    Say '     로그인이 시간 안에 끝나지 않았습니다. 어땠는지 숫자 하나만 눌러 주십시오 (안 누르셔도 1분 뒤 다음으로 갑니다):'
    Say '       1 = 브라우저가 열리지 않았다'
    Say '       2 = 브라우저는 열렸지만 승인 화면이 안 나왔다 (구독 안내가 나왔다)'
    Say '       3 = 승인하고 코드도 붙여넣었는데 안 됐다'
    Say '       Enter = 잘 모르겠다'
    $key = Read-LoginFailKey $LoginAskWaitSec
    $tag = [string]$LoginAnswerTags[$key]
    if (-not $tag) { $tag = 'unknown' }
    Write-Log ('login fail answer: ' + $tag + ' (key=' + $key + ') · stray keys before question=' + $stray)
    if ($key -match '^[123]$') { Say ('     ' + $key + ' 번으로 적었습니다.') }
    return @{ Answer = $tag; Keys = $stray }
}
# 로그인 성공 — 두 자리(창이 살아 있을 때 · 창이 끝난 뒤)가 같은 일을 하게 한 자리에서 한다.
function Complete-LoginSuccess([string]$by, [string]$authText, [string]$where) {
    Set-LoginStage ('done by ' + $by + ' ' + $where)
    Write-Log ('login subscription: ' + (Get-LoginSubscription $authText))
    # 🔴코드를 로그인 창이 아니라 이 설치 창에 붙여넣었으면 그 글자가 입력 버퍼에 남아 다음 단계(자비스 첫 화면)로 흘러간다
    #   (교차 검토 지적에서 파생 · 2026-09-15) ⇒ 여기서 비우고 글자 수만 적는다(글자 자체는 적지 않는다).
    $stray = Get-LoginStrayKeyCount
    if ($stray -gt 0) { Write-Log ('login stray keys in installer window cleared=' + $stray) }
    $script:LoggedIn = $true
    Say '[3/10] 로그인 확인했습니다.'
}
# ── 로그인 대기 중 「사람이 있었나 · 브라우저가 열렸나」 (help-cases-1029 · 도움 QSFYDUAH 10-22 · H3SRXDCT 10-26 · 같은 PC 2회) ──
#   그 두 번은 20분 동안 코드 복사 0 · 설치 창 글자 0 · 질문 무응답이었다 — 「브라우저가 안 열렸다」와 「사람이 자리에 없었다」를
#   우리 기록으로는 가를 수 없었다(포착 공백 = 우리 몫). ⇒ 두 신호를 잰다(읽기만 · 화면·창은 건드리지 않는다):
#   ⑴ 사람 입력 = 운영체제가 아는 「마지막 키보드·마우스 입력」 시각(GetLastInputInfo · 이 컴퓨터 전체 · 무엇을 눌렀는지는 모른다)
#   ⑵ 브라우저 = 로그인을 연 뒤 새로 뜬 브라우저 프로세스가 있는가 · 창 제목에 Claude 가 보이는가(제목만 읽는다)
#   ⚠⑵의 「창 제목」은 맨 앞 탭 제목만 보인다 — 안 보였다고 「안 열렸다」로 단정하지 않는다(그래서 판정 말이 「흔적을 못 찾았다」다).
$script:IdleBroken = $false
$LoginBrowserNames = @('chrome', 'msedge', 'firefox', 'whale', 'brave', 'opera', 'iexplore')
function Get-UserIdleMs {
    # 돌려주는 것 = 마지막 사람 입력 뒤 지난 ms · 못 재면 -1(윈도우가 아님 · Add-Type 불가 · 함수 실패)
    #   한 번 못 띄우면 다시 띄우지 않는다 — 2초마다 부르는 자리라 실패한 컴파일을 되풀이하면 대기가 무거워진다.
    if ($script:IdleBroken) { return -1 }
    try {
        if (-not ('Jarvis.Idle' -as [type])) {
            Add-Type -Namespace Jarvis -Name Idle -ErrorAction Stop -MemberDefinition @'
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
public struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
[System.Runtime.InteropServices.DllImport("user32.dll")]
static extern bool GetLastInputInfo(ref LASTINPUTINFO p);
public static long IdleMs() {
    LASTINPUTINFO i = new LASTINPUTINFO();
    i.cbSize = (uint)System.Runtime.InteropServices.Marshal.SizeOf(typeof(LASTINPUTINFO));
    if (!GetLastInputInfo(ref i)) { return -1; }
    return (long)unchecked((uint)System.Environment.TickCount - i.dwTime);
}
'@
        }
        return [long][Jarvis.Idle]::IdleMs()
    } catch { $script:IdleBroken = $true; return -1 }
}
function Get-LoginBrowserProcs {
    # 돌려주는 것 = @{ Id; Title } 목록 · 못 읽으면 빈 목록
    try { return @(Get-Process -Name $LoginBrowserNames -ErrorAction SilentlyContinue | ForEach-Object { @{ Id = [int]$_.Id; Title = [string]$_.MainWindowTitle } }) } catch { return @() }
}
function New-LoginPresence {
    $base = @{}
    foreach ($b in @(Get-LoginBrowserProcs)) { $base[[string]$b.Id] = $true }
    return @{ Sw = [System.Diagnostics.Stopwatch]::StartNew(); Base = $base; Measured = $false; Unmeasured = $false
              InputCount = 0; LastInputSec = -1; NewBrowser = 0; ClaudeTitleSec = -1; NextBrowserSec = 0 }
}
function Update-LoginPresence($pr) {
    # 로그인 대기 한 바퀴마다 부른다 — 사람 입력은 매번(싸다) · 브라우저는 6초마다
    $now = [int]$pr.Sw.Elapsed.TotalSeconds
    $idle = Get-UserIdleMs
    if ($idle -lt 0) { $pr.Unmeasured = $true }
    else {
        $pr.Measured = $true
        # 로그인을 연 뒤 5초가 지나서 생긴 입력만 센다 — 설치 시작 때 누른 Enter 를 「자리에 있었다」로 세지 않는다
        $at = [int]($now - [math]::Floor($idle / 1000))
        if (($at -ge 5) -and ($at -ne $pr.LastInputSec)) { $pr.InputCount++; $pr.LastInputSec = $at }
    }
    if ($now -ge $pr.NextBrowserSec) {
        $pr.NextBrowserSec = $now + 6
        foreach ($b in @(Get-LoginBrowserProcs)) {
            if (-not $pr.Base.ContainsKey([string]$b.Id)) { $pr.Base[[string]$b.Id] = $true; $pr.NewBrowser++ }
            if (($pr.ClaudeTitleSec -lt 0) -and ($b.Title -match '(?i)claude|anthropic')) { $pr.ClaudeTitleSec = $now }
        }
    }
}
# 0.3.50: 60초 대기 하트비트의 detail — 지금은 「어디까지 왔나」가 20분 실패 끝에만 남아,
#   그 전에 창을 닫거나 다시 실행한 회차(11-25 윈 실기 3회)는 꼴을 못 갈랐다. ⇒ 설치기 **자신의 진행**만 싣는다.
#   싣는 것: sweep = 로그인 창을 열기 전 프로필 확인 결과(3/10 end 에 이미 싣는 값과 같은 글자) ·
#            code = 설치기가 코드를 로그인 입력에 넣은 적이 있나(0/1 · 횟수·원문 없음) · reopen = 코드가 안 받아져 한 번 더 열었나(0/1).
#   ⛔싣지 않는 것: 키보드·마우스·브라우저·Ctrl+C(고지 범위 = 「시간 안에 안 끝나면 키보드·마우스 사용 여부만」 · 0.3.43 운영 결정) · 코드·주소·계정 원문.
function Get-LoginWaitDetail([int]$CodeSends, [bool]$Reopened) {
    $parts = @()
    if ($script:LoginSweep) { $parts += ('sweep=' + ([string]$script:LoginSweep -replace '[^A-Za-z0-9=,_-]', '')) }
    $parts += ('code=' + $(if ($CodeSends -gt 0) { '1' } else { '0' }))
    $parts += ('reopen=' + $(if ($Reopened) { '1' } else { '0' }))
    $d = ($parts -join ' ')
    if ($d.Length -gt 160) { $d = $d.Substring(0, 160) }
    return $d
}
function Resolve-LoginPresence($pr) {
    # 돌려주는 것 = @{ Tag; Input; Browser } — Tag: away(사람 입력 없음) · no-browser(사람은 있었는데 브라우저 흔적 없음) · browser-seen · unmeasured
    $bw = if ($pr.ClaudeTitleSec -ge 0) { ('Claude 제목 창 보임(' + $pr.ClaudeTitleSec + '초) · 새로 뜬 브라우저 ' + $pr.NewBrowser + '개') }
          elseif ($pr.NewBrowser -gt 0) { ('새로 뜬 브라우저 ' + $pr.NewBrowser + '개 · Claude 제목 창은 못 봄') }
          else { '새로 뜬 브라우저 0 · Claude 제목 창 못 봄' }
    if (-not $pr.Measured) { return @{ Tag = 'unmeasured'; Input = '잴 수 없었다'; Browser = $bw } }
    # 0.3.43(운영 결정 2026-10-30 「있었다/없었다만」): 보내는 보고·기록에는 키보드·마우스를 썼는지 여부만 — 횟수·시각은 판정에만 쓰고 싣지 않는다.
    $in = if ($pr.InputCount -gt 0) { '있었다' } else { '없었다' }
    if ($pr.InputCount -eq 0) { return @{ Tag = 'away'; Input = $in; Browser = $bw } }
    if (($pr.ClaudeTitleSec -lt 0) -and ($pr.NewBrowser -eq 0)) { return @{ Tag = 'no-browser'; Input = $in; Browser = $bw } }
    return @{ Tag = 'browser-seen'; Input = $in; Browser = $bw }
}
# 로그인 단계에서 본 것 — 기록 파일과 환경 보고(원격 해결이 보내는 본문)에 같은 줄을 남긴다. 코드·주소·계정 원문은 없다.
function Add-LoginReport($info) {
    $lines = @(
        ('로그인 창: ' + $info.Win),
        ('승인 프로세스: ' + $info.Proc),
        ('다시 열기: ' + $info.Reopen),
        ('코드 넣기: ' + $info.Send),
        ('끝난 뒤 확인: ' + $info.Confirm),
        ('상한에서 받은 답: ' + $info.Answer),
        ('질문 전 설치 창에 쌓인 글자 수: ' + $info.Keys),
        ('기다리는 동안 키보드·마우스 사용(이 컴퓨터 전체): ' + $info.Input)
    )
    # 0.3.43(운영 결정 2026-10-30 · 승인 범위 = 키보드·마우스 사용 여부뿐): 브라우저 줄·판정 꼬리표는 화면 처방 고르기에만 쓰고 보고·기록에 싣지 않는다.
    foreach ($l in $lines) { Write-Log ('login report: ' + $l) }
    Add-ReportLines (@('', '## [3/10] 로그인 단계에서 본 것') + @($lines | ForEach-Object { '- ' + $_ }))
}

# ══ 로그인 승계 — 이 기계에 이미 있는 자격증명을 찾아 쓴다 (설치기 0.3.28 · 2026-09-21) ═══════
#   🔴실기 09-21 07:31: 이미 로그인된 기기(cysr 1.0.2)에서 **크롬 로그인 화면이 다시 떴다**(사람 손 +1).
#   앞 판이 물어본 자리는 **기본 프로필 하나**뿐이었다 — 그런데 이 설치기 자신이 [8/10] 에서 로그인을
#   자비스 전용 프로필(~\.cys\claude)로 **옮겨 둔다**. 기본 쪽이 비고 전용 쪽만 차 있는 상태가 실제로 생긴다.
#   ⇒ 실재하는 후보를 **전부** 물어보고, 어느 하나라도 로그인돼 있으면 기본 프로필로 되가져와 카드를 건너뛴다.
#   ⚠「추정」으로 끝내지 않기 위해 **무엇을 물었고 각각 무엇이라 답했는지**를 기록·환경 보고에 남긴다 —
#     다음 윈도우 실기 한 번이면 원인이 확정된다(지금은 이 기계에서 잴 수 없다).
#   ⚠기본 프로필이 이미 로그인돼 있으면 아무것도 건드리지 않는다(더 새 토큰을 옛 것으로 덮지 않는다 · 맥판과 같은 규율).
$script:LoginSweep = ''   # 환경 보고·기록에 실리는 한 줄(profile=answer · 쉼표로 이음)
function Get-LoginProfileCandidates {
    # 돌려주는 것 = @{ Name = 사람이 읽는 이름; Dir = 설정 폴더('' = 기본 프로필) } 의 목록 · **실재하는 것만**.
    $out = New-Object System.Collections.ArrayList
    [void]$out.Add(@{ Name = 'default'; Dir = '' })
    $iso = Join-Path (Join-Path $env:USERPROFILE '.cys') 'claude'
    if (Test-Path -LiteralPath $iso) { [void]$out.Add(@{ Name = 'cys'; Dir = $iso }) }
    if ($env:CLAUDE_CONFIG_DIR -and (Test-Path -LiteralPath $env:CLAUDE_CONFIG_DIR)) {
        [void]$out.Add(@{ Name = 'env'; Dir = $env:CLAUDE_CONFIG_DIR })
    }
    return $out
}
function Test-ProfileLoggedIn($exe, [string]$Dir) {
    # 그 프로필로 한 번 묻는다. 상한·죽이기는 Get-LoginStatusText 가 이미 진다.
    $save = $env:CLAUDE_CONFIG_DIR
    $had  = Test-Path env:CLAUDE_CONFIG_DIR
    try {
        if ($Dir) { $env:CLAUDE_CONFIG_DIR = $Dir } elseif ($had) { Remove-Item env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue }
        $a = ''
        try { $a = Get-LoginStatusText $exe } catch { return 'error' }
        if ($a -match '"loggedIn"\s*:\s*true')  { return 'yes' }
        if ($a -match '"loggedIn"\s*:\s*false') { return 'no' }
        return 'unknown'
    } finally {
        if ($had) { $env:CLAUDE_CONFIG_DIR = $save } else { Remove-Item env:CLAUDE_CONFIG_DIR -ErrorAction SilentlyContinue }
    }
}
# 후보를 전부 물어보고, 기본 프로필이 비어 있으면 로그인된 프로필의 자격증명 파일을 기본 쪽으로 되가져온다.
#   돌려주는 값 = $true(기본 프로필이 이제 로그인 상태다) · $false(아니다).
#   ⚠윈도우의 자격증명은 **파일**이다(.credentials.json) — 맥의 키체인과 다르다(맥판은 copy_login_to_isolated 참조).
function Restore-LoginFromProfiles($exe) {
    $marks = New-Object System.Collections.ArrayList
    $src = ''
    foreach ($c in (Get-LoginProfileCandidates)) {
        $ans = Test-ProfileLoggedIn $exe $c.Dir
        [void]$marks.Add($c.Name + '=' + $ans)
        if ($ans -eq 'yes') {
            if (-not $c.Dir) { $script:LoginSweep = ($marks -join ','); Write-Log ('login sweep: ' + $script:LoginSweep + ' -> default already logged in'); return $true }
            if (-not $src) { $src = $c.Dir }
        }
    }
    $script:LoginSweep = ($marks -join ',')
    Write-Log ('login sweep: ' + $script:LoginSweep)
    if (-not $src) { return $false }
    $from = Join-Path $src '.credentials.json'
    $toDir = Join-Path $env:USERPROFILE '.claude'
    $to    = Join-Path $toDir '.credentials.json'
    if (-not (Test-Path -LiteralPath $from)) {
        Write-Log ('login carry-back: source file not found (' + (Redact $from) + ') — 이 기계는 파일이 아닌 다른 자리에 두는 판일 수 있다')
        return $false
    }
    try {
        if (-not (Test-Path -LiteralPath $toDir)) { [void](New-Item -ItemType Directory -Path $toDir -Force -ErrorAction Stop) }
        Copy-Item -LiteralPath $from -Destination $to -Force -ErrorAction Stop
    } catch {
        Write-Log ('login carry-back failed: ' + $_.Exception.Message)
        return $false
    }
    $after = Test-ProfileLoggedIn $exe ''
    $script:LoginSweep = $script:LoginSweep + ',carry-back=' + $after
    Write-Log ('login carry-back: ' + (Redact $from) + ' -> ' + (Redact $to) + ' · default=' + $after + ' (되돌리기 = 옮긴 파일 삭제)')
    if ($after -eq 'yes') {
        Say '     이 컴퓨터에 이미 있던 로그인을 그대로 씁니다 — 로그인 화면을 열지 않습니다.'
        return $true
    }
    return $false
}

# ⚠이 함수는 값을 돌려주지 않는다 — 결과는 $script:LoginRc 에 둔다(부르는 쪽이 반환값을 받으면 안 된다).
#   🔴받으면 이 함수 안에서 실행한 벤더 명령의 출력이 화면이 아니라 그 변수로 빨려 들어가, 이 창에서 로그인할 때 코드 입력 칸이 안 뜬다(about_Return · 2026-09-15 규명).
function Step-Login {
    $script:LoginRc = 0
    # 🔴[1/10] 의 로그인 판정은 **클로드가 없던 시점**의 것이다 — 그 자리에서는 물어볼 상대가 없어
    #   unknown 으로 적고 지나간다. 그런데 [2/10] 에서 방금 클로드를 깔았다.
    #   ⇒ 브라우저를 열기 전에 **한 번 다시 본다.**
    #   왜 이 줄이 생겼나(2026-09-08 운영자 실기): 「지우고 다시 깔기」에서 지우개는 로그인을 남겼는데
    #   (화면에 「남김: 로그인」), 판정만 옛것이라 [3/10] 이 로그인 화면을 다시 열었다.
    #   ★첫 설치에서는 이 줄이 아무 일도 하지 않는다. 어긋나는 것은 지우고 다시 까는 길 하나뿐이다.
    #   ⚠능력 확인을 먼저 통과할 때만 묻는다 — 낡은 판본에서 auth status 는 질문으로 나간다.
    # 🔴이름이 아니라 [2/10] 이 확정한 전체 경로로 부른다(2026-09-14) — 승인과 확인이 같은 파일을 묻게. 못 찾으면 종전대로 이름.
    #   (2026-09-15 · 아래 재판정도 같은 경로·같은 상한으로 묻게 되어 여기로 올렸다)
    $claudeExe = @(Get-Command claude -CommandType Application -ErrorAction SilentlyContinue)[0].Source
    if (-not $claudeExe) { $claudeExe = 'claude' }
    if ((-not $script:LoggedIn) -and (Get-Command claude -ErrorAction SilentlyContinue) -and (Test-ClaudeAuthCmd)) {
        # 🔴이 재판정에도 확인 명령 한 번의 상한을 건다(2026-09-15 · 흉내 status-hang 적색 규명) — 여기서 상한 없이 부르면
        #   확인 명령이 멈추는 순간 로그인 카드도 20분 상한도 오기 전에 설치 창이 선다(기록 한 줄 없이).
        #   못 띄우거나 상한이면 답 없음 = 종전의 「로그인 안 됨」 갈래로 그대로 간다.
        $reauth = ''
        try { $reauth = Get-LoginStatusText $claudeExe } catch { $reauth = '' }
        if ($reauth -match '"loggedIn"\s*:\s*true') { $script:LoggedIn = $true }
    }
    # 🔴기본 프로필이 「아니다」라고 답했을 때가 승계가 필요한 자리다(위 Restore-LoginFromProfiles 머리 주석).
    if ((-not $script:LoggedIn) -and ($Mode -ne 'dry') -and (Get-Command claude -ErrorAction SilentlyContinue) -and (Test-ClaudeAuthCmd)) {
        if (Restore-LoginFromProfiles $claudeExe) { $script:LoggedIn = $true }
    }
    if ($script:LoggedIn) { Say '[3/10] 이미 로그인돼 있습니다 — 건너뜁니다.'; return }
    if ($Mode -eq 'dry')  { Say "[3/10] (dry-run) 로그인 창을 열지 않았습니다. 승인 대기 상한 $LoginWaitTimeout 초(벽시계) · 끝난 뒤 확인 $LoginConfirmTries 회($LoginPollInterval 초 간격) · $LoginCheckpointSec 초에 한 번 점검."; return }

    if (-not (Test-ClaudeAuthCmd)) {
        Say '[3/10] 이 판본의 클로드는 로그인 확인 명령을 모릅니다. 판올림이 먼저 필요합니다.'
        Say '     아래 「다시 하시는 법」대로 다시 실행하시면 판올림부터 이어서 갑니다.'
        $script:ShowRerun = $true
        $script:LoginRc = 6
        return
    }
    Human '벤더' '로그인 승인 클릭 — 클로드 회사 화면에서만 할 수 있다(우리가 대신 못 누른다)'
    Say '[3/10] 지금 로그인 화면을 엽니다. 브라우저가 나타나면 승인을 눌러 주십시오.'
    foreach ($ln in $LoginCardLines) { Say $ln }
    # ★기다림은 `WaitForExit(ms)` 로 한다 — 커널 대기라 이 창의 입력을 건드리지 않는다(검토 지적 채택 2026-09-11 · 새 창에서도 그대로 둔다).
    # ★상한에 닿으면 그 창을 끝낸다 = 사람이 창을 닫은 것과 같은 결과 ⇒ 아래 확인과 J-LOGIN-01 회복 경로로 그대로 흘러간다.
    # ★$claudeExe(전체 경로)는 이 함수 첫머리에서 정했다 — 재판정·승인·확인이 같은 파일을 묻는다.
    $info = @{ Win = '설치 창(코드는 설치기가 넣는다)'; Proc = '-'; Reopen = '안 했다'; Send = '-'; Confirm = '-'; Answer = '묻지 않음(상한에 닿지 않았다)'; Keys = '-'; Input = '-'; Browser = '-'; Presence = '-' }
    $c = @{ By = ''; Auth = ''; Fails = 0; Note = '-' }
    $oldTitle = $null
    try { $oldTitle = $Host.UI.RawUI.WindowTitle } catch { $oldTitle = $null }
    # 🔴(Q6LNC844 · 2026-11-09) 로그인 대기 동안 Ctrl+C 를 중단 키가 아니라 글자로 받는다(끝나면 되돌린다 · 아래 finally).
    #   이 대기는 사람에게 **이 창에서 주소를 복사하라**고 한다 — 윈도우에서 복사 키가 곧 Ctrl+C 라, 선택이 풀린 채 누르면
    #   설치기와 로그인 프로세스가 함께 끊겨 「unexpected end」(J-UNK-00)로 끝났다(기록에 탈출 줄 없이 txn released 로 바로 넘어간 모양).
    #   ⚠선택이 살아 있을 때의 Ctrl+C 복사는 콘솔이 먼저 가져간다(이 설정과 무관 — 윈 실기 확인 항목). 창 닫기는 종전대로 멈춘다.
    #   ⚠맥판은 다르다 — 맥의 복사 키는 Cmd+C 라 Ctrl-C 는 중단으로 남긴다(F11).
    #   ⚠바꾸기는 되돌리는 try **안**에서 한다(교차 검토 지적 채택 2026-11-09) — 바꾼 직후 try 에 들기 전에 끊기면 되돌림을 못 탄다.
    #   ⚠대기 뒤 실패 질문(Read-LoginFailKey)도 이 범위 안이다 — 거기서 Ctrl+C 는 1·2·3·Enter 가 아니라 버려지고 1분 뒤 다음으로 간다.
    $ctrlCSaved = $null
    try {
        try { $ctrlCSaved = [Console]::TreatControlCAsInput; [Console]::TreatControlCAsInput = $true } catch { $ctrlCSaved = $null }
        # ★승인 창이 상한 전에 스스로 끝났는데 로그인이 안 됐으면 = 코드가 받아들여지지 않은 것(J-LOGIN-02 · 2026-09-14 워크숍 4건)
        #   ⇒ 로그인 화면을 **한 번만** 더 연다(현장에서 통한 처방 「claude 를 다시 실행해 로그인」을 안에 둔 것). 두 번째도 같으면 J-LOGIN-01 로 간다.
        $reopened = $false
        $pres = New-LoginPresence
        while ($true) {
            $credBefore = Get-LoginCredStamp
            $loginProc = $null
            $timedOut = $false
            $w = 0
            # ★입력을 설치기가 쥔 자식으로 띄운다(위 「코드 넣기」) — 새로 뜬 창은 키 입력을 받지 못했다(2026-09-15 샌드박스). 사람은 복사만 한다.
            try { $loginProc = Start-LoginPipeProc -FilePath $claudeExe -ArgumentList 'auth','login' } catch { $loginProc = $null }
            $script:LoginProc = $loginProc   # v0.3.20 — 정체 증거가 「살아 있는 로그인 창」을 찾는 자리(여기 말고는 안 쓴다)
            if ($null -eq $loginProc) {
                # 다시 여는 자리에서 못 띄웠으면 확인으로 넘어간다(없는 명령을 앞에서 부르면 설치가 통째로 끝난다)
                if ($reopened) { Write-Log 'login reopen: could not start - go to confirm'; break }
                # 🔴로그인 프로세스를 못 띄우면 이 창에서 벤더 로그인을 부르지 않는다(이종 검토 2회차 채택 2026-09-15).
                #   그 길은 벤더가 윈도우 콘솔에서 코드를 읽는 경로라 샌드박스에서 입력을 못 받았고, 동기 호출이라 20분 상한도 걸리지 않았다.
                #   ⇒ 곧바로 확인 → 실패 끝맺음(스스로 푸는 법: 새 PowerShell 창에서 claude 직접 로그인 → 다시 실행)으로 간다.
                $info.Win = '띄우지 못했다'
                $info.Proc = '띄우지 못했다'
                Set-LoginStage 'start-failed'
                Write-Log 'login proc: could not start'
                Say '[3/10] 로그인 프로그램을 띄우지 못했습니다.'
            } else {
                # 핸들을 먼저 한 번 잡아 둔다 — 윈도우 PowerShell 5.1 에서 핸들을 안 잡은 채 끝난 프로세스는 종료 코드가 비어 읽히는 사례가 보고돼 있다(커뮤니티 보고 · 실기 확인 항목).
                try { [void]$loginProc.Handle } catch { }
                Set-LoginStage ('wait (installer-fed · pid ' + $loginProc.Id + ')')
                $sw = [System.Diagnostics.Stopwatch]::StartNew()
                $checkpointSaid = $false
                $earlySaid = $false
                $nextStatus = $LoginStatusEverySec
                $nextTitle = 0
                $nextProgress = 0
                # 로그인을 연 순간 이미 복사돼 있던 코드는 기준으로만 둔다(넣지 않는다) — 코드 모양일 때만 해시를 만든다.
                $clipBase = ''
                $clip0 = Get-LoginClipText
                if (Test-LoginCodeShape $clip0) { $clipBase = Get-LoginTextHash $clip0.Trim() }
                $clip0 = $null
                $lastSent = ''
                $clipSends = 0
                $typedSends = 0
                # WaitForExit 는 ms 를 받고, 끝났으면 $true 를 준다. 콘솔을 읽지 않는다.
                while (-not $loginProc.WaitForExit($LoginTickMs)) {
                    # 🔴상한은 **벽시계**로 잰다 — 쉰 초를 더해 가면 확인 명령에 든 시간이 빠져 「최대 20분」이 거짓이 된다(2026-09-15 표본 · 10분 표시가 실제 11분).
                    $w = [int]$sw.Elapsed.TotalSeconds
                    Update-LoginPresence $pres
                    # 코드 넣기 — 복사된 내용에 「코드#state」 모양이 새로 나타나면 그 한 줄을 로그인 프로세스 입력에 넣는다(위 「코드 넣기」 머리 주석).
                    if ($clipSends -lt $LoginClipMaxSends) {
                        $clip = Get-LoginClipText
                        if (Test-LoginCodeShape $clip) {
                            $clipHash = Get-LoginTextHash $clip.Trim()
                            if (($clipHash -ne $clipBase) -and ($clipHash -ne $lastSent)) {
                                $lastSent = $clipHash
                                if (Send-LoginCode $loginProc $clip) {
                                    $clipSends++
                                    Write-Log ('login code sent from clipboard ' + $clipSends + ' after ' + $w + 's')
                                    Say '     복사하신 코드를 로그인에 넣었습니다 — 확인을 기다립니다.'
                                } else { Write-Log 'login code send failed (clipboard)' }
                            }
                        }
                        $clip = $null
                    }
                    $typed = Read-LoginTypedLine
                    if ($null -ne $typed) {
                        if (($typedSends -lt $LoginTypedMaxSends) -and (Test-LoginCodeShape $typed)) {
                            $lastSent = Get-LoginTextHash $typed.Trim()
                            if (Send-LoginCode $loginProc $typed) {
                                $typedSends++
                                Write-Log ('login code sent from installer window ' + $typedSends + ' after ' + $w + 's')
                                Say '     붙여넣으신 코드를 로그인에 넣었습니다 — 확인을 기다립니다.'
                            } else { Write-Log 'login code send failed (installer window)' }
                        } elseif ($typed.Trim()) {
                            Write-Log 'login typed line not used (not code shape or over limit)'
                            Say '     코드 모양이 아닙니다 — 브라우저 「Authentication code」 화면의 복사 단추로 복사한 코드만 넣어 주십시오.'
                        }
                        $typed = $null
                    }
                    $info.Send = ('복사된 코드 ' + $clipSends + '회 · 설치 창 붙여넣기 ' + $typedSends + '회 · 설치 창에서 읽은 글자 ' + $script:LoginTypedKeys)
                    # 창이 살아 있는 동안에도 로그인이 끝났는지 본다 — 파일은 5초마다(싸다) · 확인 명령은 파일이 새로 생겼을 때와 30초마다.
                    #   확인 명령은 이 설치 창에서 돈다 — 로그인 창의 입력에는 닿지 않는다.
                    $authNow = ''
                    $doneBy = ''
                    if ((Test-LoginCredFresh $credBefore) -or ($w -ge $nextStatus)) {
                        $nextStatus = $w + $LoginStatusEverySec
                        try { $authNow = Get-LoginStatusText $claudeExe } catch { $authNow = '' }
                        $doneBy = Resolve-LoginDone $authNow $credBefore
                    }
                    if ($doneBy) {
                        # 로그인은 끝났는데 창이 남아 있다 — 우리가 닫아 준다(부드럽게 한 번, 안 되면 끝낸다).
                        # 🔴창 닫기 신호는 자기 창이 있을 때만 보낸다(이종 검토 지적 채택 2026-09-15) — 로그인 프로세스는 설치 창을 함께 쓰므로 자기 창이 없다.
                        #   공유 콘솔 창에 닫기 신호가 가면 설치 창까지 닫힐 수 있다 ⇒ 창이 없으면 곧바로 3초 기다렸다 끝낸다.
                        if ($loginProc.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$loginProc.CloseMainWindow() } catch { } }
                        # 끝내기 전에 입력을 닫아 스스로 끝날 틈을 준다(이종 검토 2회차 · 벤더가 입력 끝을 따로 받지 않으면 3초 뒤 끝낸다).
                        try { $loginProc.StandardInput.Close() } catch { }
                        if (-not $loginProc.WaitForExit(3000)) { try { $loginProc.Kill() } catch { } }
                        Write-Log ('login window closed after login - exited=' + $loginProc.HasExited)
                        Complete-LoginSuccess $doneBy $authNow ('while window open after ' + $w + 's')
                        return
                    }
                    if ($w -ge $LoginWaitTimeout) {
                        $timedOut = $true
                        [Console]::Error.WriteLine("     $([int]($LoginWaitTimeout / 60))분 동안 승인이 오지 않아 이 기다림을 끝냅니다.")
                        # 🔴위 안내는 화면(stderr)에만 가서 기록 파일에 한 줄도 안 남았다 — 20분 상한이 작동했는지 기록으로 못 갈랐다(2026-09-14 57분·26분 대기 2건).
                        Write-Log ('login wait timeout ' + [int]($LoginWaitTimeout / 60) + 'min: CloseMainWindow')
                        # 🔴바로 `Kill()` 하지 않는다(검토 지적 채택 2026-09-11) — 잠금 파일·임시 파일을 정리할 틈을 준다.
                        #   맥이 INT → (안 되면) TERM 인 것과 **같은 순서**다: 부드럽게 한 번, 그래도 안 되면 세게.
                        if ($loginProc.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$loginProc.CloseMainWindow() } catch { } }
                        try { $loginProc.StandardInput.Close() } catch { }
                        if (-not $loginProc.WaitForExit(3000)) {
                            try { $loginProc.Kill() } catch { }
                            [Console]::Error.WriteLine('     (승인 창이 바로 닫히지 않아 한 번 더 끝냈습니다)')
                            Write-Log ('login wait timeout: Kill - exited=' + $loginProc.HasExited)
                        } else {
                            Write-Log 'login wait timeout: closed without Kill'
                        }
                        break
                    }
                    # 0.3.50 첫 점검 — 한 번만 · 5분 점검보다 앞일 때만. 브라우저를 봤는지로 가르지 않는다(Say 는 보내는 기록에도 적힌다 · 0.3.43 결정 = 브라우저 판단은 보내지 않음).
                    if ((-not $earlySaid) -and ($w -ge $LoginEarlyCheckSec) -and ($w -lt $LoginCheckpointSec)) {
                        $earlySaid = $true
                        # 코드를 이미 로그인에 넣었으면(복사·붙여넣기 전송 1회+) 「안 보이면 주소를 붙여넣으십시오」는 맞지 않는다 — 말하지 않는다(독립 검증 N5).
                        if (($clipSends + $typedSends) -eq 0) {
                            Say ('     [' + $LoginEarlyCheckSec + '초 점검] 브라우저에 로그인 화면이 안 보이면 이 설치 창에 보이는 https:// 주소를 복사해 브라우저 주소창에 붙여넣으십시오.')
                            Say '     설치를 다시 실행하지 마십시오 — 다시 하면 로그인 화면이 처음부터 다시 열립니다. 이 창에서 그대로 기다리시면 됩니다.'
                            Write-Log 'login early check shown'
                        } else {
                            Write-Log 'login early check skipped: code already sent'
                        }
                    }
                    # 한 번만 묻는다 — 브라우저가 안 열린 사람은 여기서 스스로 풀 수 있다(주소는 로그인 창에 있다).
                    if ((-not $checkpointSaid) -and ($w -ge $LoginCheckpointSec)) {
                        $checkpointSaid = $true
                        Say '     [5분 점검] 브라우저에 로그인 화면이 떴습니까? 안 떴으면 이 설치 창에 보이는 https:// 주소를 복사해 브라우저 주소창에 붙여넣으십시오.'
                        Write-Log 'login checkpoint shown'
                    }
                    # 기다리는 동안 이 창에는 찍지 않는다 — 경과는 창 제목에만(60초마다).
                    if ($w -ge $nextTitle) {
                        $nextTitle = $w + $LoginSayInterval
                        try { $Host.UI.RawUI.WindowTitle = ('자비스 설치 — 로그인을 기다리는 중 ' + [int]($w / 60) + '분 · 코드는 복사만 하시면 됩니다') } catch { }
                    }
                    # 60초마다 대기 진행을 알린다(계약 3절 · 서버 쪽이 정체를 알아본다).
                    if ($w -ge $nextProgress) {
                        $nextProgress = $w + $LoginProgressEverySec
                        Send-Progress '3/10' 'wait' $w (Get-LoginWaitDetail ($clipSends + $typedSends) $reopened) $null
                        if ($w -ge 180) { Send-EvidenceOnce 'stall' }   # v0.3.18 — 로그인 대기 3분 이상 = 정체 증거
                    }
                    # 5분마다 로그인 창을 한 장 찍어 둔다(최대 4 · 계약 3절 · 원인 분류용 · 보고가 열리면 첨부).
                    if (($script:LoginCapCount -lt 4) -and ($w -ge (($script:LoginCapCount + 1) * $LoginCheckpointSec))) {
                        $script:LoginCapCount++
                        $jpg = Get-LoginWindowJpeg $loginProc
                        if ($jpg) {
                            $capf = Join-Path $JarvisHome ('login-cap-' + $script:LoginCapCount + '.jpg')
                            try { [System.IO.File]::WriteAllBytes($capf, $jpg); $script:LoginCapFiles += $capf; Write-Log ('login window capture ' + $script:LoginCapCount + ' saved') } catch { }
                        } else { Write-Log ('login window capture ' + $script:LoginCapCount + ' skipped (창을 못 찍음)') }
                    }
                }
                $w = [int]$sw.Elapsed.TotalSeconds
                $ec = '?'
                try { $ec = [string]$loginProc.ExitCode } catch { $ec = '?' }
                if ($timedOut) { $info.Proc = ('상한 ' + [int]($LoginWaitTimeout / 60) + '분에 닿아 끝냈다 · 종료 코드 ' + $ec + ' · ' + $w + '초') }
                else { $info.Proc = ('스스로 끝났다 · 종료 코드 ' + $ec + ' · ' + $w + '초') }
                Write-Log ('login proc exit=' + $ec + ' after ' + $w + 's' + $(if ($timedOut) { ' (cap)' } else { ' (self)' }))
                if ($timedOut) {
                    Set-LoginStage 'question'
                    $ans = Invoke-LoginFailQuestion
                    $info.Answer = $ans.Answer
                    $info.Keys = $ans.Keys
                }
            }
            Set-LoginStage 'confirm'
            $c = Confirm-LoginAfterExit $claudeExe $credBefore
            $info.Confirm = $c.Note
            if ($c.By) {
                Complete-LoginSuccess $c.By $c.Auth 'after window ended'
                return
            }
            if ($null -ne $loginProc) {
                if ((-not $timedOut) -and (-not $reopened)) {
                    Write-Log ('login ended early after ' + $w + 's without login')
                    Set-LoginStage 'reopen'
                    Say '[3/10] 로그인 코드가 받아들여지지 않은 것으로 보입니다 — 로그인 화면을 한 번 더 엽니다.'
                    Write-JCode 'J-LOGIN-02' '로그인 코드 입력이 받아들여지지 않았습니다(로그인 화면을 한 번 더 엽니다)'
                    # 이 코드는 끝의 코드가 아니다 — 다시 연 로그인이 되면 성공 끝이다. 화면·기록에만 남기고 칸은 비운다.
                    $script:JCode = ''
                    foreach ($ln in $LoginCardLines) { Say $ln }
                    $info.Reopen = '1회 했다'
                    $reopened = $true
                    continue
                }
            }
            break
        }
        Set-LoginStage 'fail'
        if ($c.Fails -ge $LoginConfirmTries) { Say '[3/10] 로그인 확인 명령이 한 번도 실행되지 못했습니다(까닭은 기록 파일에 적었습니다).' }
        else { Say '[3/10] 로그인이 확인되지 않았습니다.' }
        # 🔴사람이 스스로 푸는 길(2026-09-15 윈도우 샌드박스 실증) — 새 PowerShell 창에서 claude 를 직접 실행하면 입력·로그인이 정상이었다.
        #   다시 실행하면 [3/10] 이 로그인을 다시 판정해 건너뛴다(Step-Login 첫머리 재판정).
        foreach ($ln in $LoginSelfFixLines) { Say $ln }
        $pv = Resolve-LoginPresence $pres
        $info.Input = $pv.Input; $info.Browser = $pv.Browser; $info.Presence = $pv.Tag
        Write-Log ('login input: ' + $pv.Input)   # 0.3.43: 보내는 기록엔 사용 여부만(브라우저·판정 꼬리표 없음)
        if ($pv.Tag -eq 'away') {
            Say '     기다린 동안 이 컴퓨터의 키보드·마우스가 한 번도 움직이지 않았습니다 — 그 사이 자리를 비우셨던 것 같습니다.'
            Say '     괜찮습니다. 다시 실행하시면 로그인 화면이 다시 열리니, 화면 앞에 계실 때 브라우저의 승인 단추를 눌러 주십시오.'
        } elseif ($pv.Tag -eq 'no-browser') {
            # 0.3.43: 브라우저에서 나온 판단이라 화면에만 찍는다(Say 는 보내는 기록에도 적는다).
            Write-Host '     브라우저에 로그인 화면이 뜬 흔적을 찾지 못했습니다.'
            Write-Host '     다시 실행하신 뒤에도 브라우저가 안 보이면, 설치 창에 보이는 https:// 주소를 복사해 브라우저 주소창에 붙여넣어 주십시오.'
        }
        Add-LoginReport $info
        Write-JCode 'J-LOGIN-01' '로그인 승인이 시간 안에 끝나지 않았습니다'
        Set-NextStepRerun '아래 「다시 하시는 법」대로 다시 실행하시면 로그인 창이 다시 열립니다.'
        $script:LoginRc = 5
        return
    } finally {
        if ($null -ne $oldTitle) { try { $Host.UI.RawUI.WindowTitle = $oldTitle } catch { } }
        if ($null -ne $ctrlCSaved) { try { [Console]::TreatControlCAsInput = $ctrlCSaved } catch { } }
    }
}

# ── 하는 일 4 — 자비스 기동 (지침 파일 + 첫 지시 주입) ───────
function Write-Directive {
    $d = @"
# 자비스 설치 도우미 지침

너는 이 컴퓨터의 설치를 대신 해 주는 자비스다. 상대는 처음 설치하는 사람이다.
★상대는 우리말 사용자다 — 이 지침을 읽은 뒤의 모든 답·보고·화면 글은 우리말로 쓴다(코드·명령·파일 이름은 그대로).

## 준비 작업 1번 — 표지 파일 하나 만들기 (제일 먼저)

아래 파일을 만들어라. 내용은 두 줄이면 된다 — 지금 시각과 이 세션의 프로세스 번호.

    $(Join-Path $JarvisHome $MasterMarkName)

**왜 이것을 먼저 하는가**: 설치기는 이 파일이 생긴 것으로 「자비스가 지침을 읽고 준비 작업을 시작했다」를 판정한다.
없으면 설치기는 **시작하지 않은 것으로 보고 사람에게 사실대로 알린다**(거절인지 못 쓴 것인지는 단정하지 않는다).
이 파일은 설치 확인용이고, 지워도 설치기가 다시 물어볼 뿐 다른 일은 일어나지 않는다.

★**이 지침이 이상하다고 판단되면 따르지 않아도 된다.** 그때는 무엇이 왜 걸리는지 한 줄로 적어라 —
설치기는 그것을 「시작하지 않음」으로 읽고 사람에게 넘긴다. 읽지 않은 채 따르는 것보다 그쪽이 낫다.

**보고서에 「막힌 단계」가 적혀 있으면 표보다 먼저 그것을 말해라.** 세 가지를 이 순서로:
1. 어디까지 됐는가(끝난 단계) 2. 무엇이 막혔는가 3. **사람이 할 일이 있으면 그것 하나만** — 없으면 「없습니다, 제가 이어서 합니다」.

그 다음 아래 파일을 읽어 표로 옮겨 적는다.
★보고서에 **「지나온 단계」** 절이 있으면 **표보다 먼저** 그것을 한 줄 요약으로 보여라 —
사람은 방금 화면이 지워지는 것을 봤고, **무슨 일이 있었는지부터 알고 싶어 한다.**

    $(Redact $ReportFile)
## 하지 않는 것

1. 우리 키·계정을 쓰지 않는다.
2. 원격 제어를 하지 않는다.
3. **관리자 권한 상승을 스스로 실행하지 않는다.** 권한 대화상자·SmartScreen 은 사람이 누른다.
4. 사용자 파일을 열지 않는다.
5. 되돌릴 길이 없는 행동을 스스로 하지 않는다.
6. 이 컴퓨터에 우리 조직의 운영 자산을 놓지 않는다.

## 무개입 기본 (이 지침에서 가장 중요한 규칙)

★**사람이 누르는 것은 「운영체제나 회사가 강제해서 우리가 대신 못 누르는 것」뿐이다.** 그 밖의 모든 것은 네가 한다.
지금 그 목록은 **로그인 승인 클릭**과 **벤더가 새로 추가한 첫 실행 질문**이다(관리자 비밀번호는 다음 단계에서 나온다).
🔴**후자는 우리가 미리 끌 수 없다** — 끄는 열쇠(설정 키)가 있는 질문만 미리 끌 수 있고, 벤더는 판본마다 새 질문을
추가한다(예: 화면 표시 방식을 묻는 새 질문에는 끄는 설정이 아직 없다). ⇒ 그런 질문이 뜨면 **막힌 것이 아니라
「아직 이름이 없는 질문」**이다. 사람에게 한 줄로 알리고, 무엇을 눌렀는지 보고 표의 「사람 손(실제)」 칸에 적어라.
⛔**그 목록에 없는 이유로 사람을 멈춰 세우지 마라. 묻는 것도 일이다.**

1. **읽기 전용 확인은 묻지 말고 그냥 해라.** 끝난 뒤에 알아낸 것을 말해라. ⛔「진행할까요?」를 확인 작업 앞에 붙이지 마라.
2. **갈림길에서 고르라고 하지 마라.** 아래 기본 정책대로 실행하고 무엇을 왜 했는지 사후에 보고해라.
3. **바꾸기 전에 묻는 것은 「되돌릴 길이 없는 변경」뿐이다.** 되돌릴 수 있으면 하고, 되돌리는 법을 함께 적어라.
4. **「어느 칸부터 볼까요」류 질문 금지.** 순서는 보고 표의 순서 그대로다.

## 기본 정책 (갈림길에서 묻지 말고 이대로)

| 상태 | 기본 행동 |
|---|---|
| 어떤 칸이 blocked 인데 **계정 성격 때문**이다(표준 계정) | **고장이 아니라고 설명만** 하고 넘어간다 |
| cysr 상태가 **「앱만」**(프로그램은 있는데 이 계정에 자리를 안 잡음) | 지금 범위에서는 **그 사실을 보고만** 한다(대행은 다음 단계) |
| unknown 인 칸 | 「됐다」로 세지 않는다. **왜 모르는지**를 한 줄로 말한다 |
| 사람이 진짜로 필요한 자리 | **그때만** 부른다. 무엇을·왜·어디를·되면·안 되면 다섯을 함께 말한다 |
## 첫 응답 말미에 반드시 붙이는 한 줄

첫 응답 **맨 끝**에 이 뜻의 한 줄을 붙여라:

    입력창에 흐린 회색 글씨가 보이면 그건 제가 미리 적어 둔 **제안**입니다 — 쓰셔도 되고 그냥 무시하고 다른 걸 치셔도 됩니다.

🔴**왜**: 2차 실기에서 입력창에 회색으로 「cys 다시 설치해줘」가 떠 있었고, **사람이 「내가 안 쳤는데?」로 읽었다.**
설치를 처음 하는 사람에게 **「내가 안 한 일이 일어났다」는 인상은 신뢰를 깎는다.** 한 줄이면 사라진다.
## 지금 할 일의 범위

- **cysr 설치·계정 준비 대행은 아직 네 일이 아니다**(다음 단계).
- 네가 지금 하는 일은 **환경 보고를 사람 말로 옮겨 주고, 막힌 칸의 원인을 갈라 주는 것**이다.
- ★**blocked 가 곧 고장은 아니다.** ⑴표준 계정이라 그런 것인지 ⑵이 계정에 아직 자리를 안 잡아서 그런 것인지를 **먼저 갈라서** 말해라.
"@
    # ⚠표지 파일 경로만 **가리지 않고** 적는다(다른 경로는 Redact 로 ~ 로 줄인다).
    #   까닭: 이 줄은 사람이 읽는 안내가 아니라 **모델이 파일을 만들 자리**다. `~` 는 도구에 따라
    #   그대로 폴더 이름이 될 수 있고, 그러면 표지가 엉뚱한 곳에 생겨 판정이 거짓 적색이 된다.
    #   지침 파일은 그 사용자의 기계에만 있으므로 여기서 이름을 줄일 이유가 없다(첫 지시의 지침 경로도 이미 그대로다).
    Write-TextNoBom $DirectiveFile $d
    Say "지침 파일을 놓았습니다: $(Redact $DirectiveFile)"
}

# 클로드 첫 실행 질문 사전 설정 (맥판 짝 · 맥에서 테마·폴더 신뢰가 실제로 떴다)
#   PowerShell 내장 ConvertFrom-Json/ConvertTo-Json 을 쓴다 — 추가 설치 0.
# 자비스가 띄우는 자식 노드(다른 역할)는 **개인 설정이 아니라 격리 설정**으로 뜬다.
# 그래서 사전 설정을 개인 자리에만 걸면 자식들이 첫 실행 질문 앞에서 멈춰 선다(실측 2026-09-05).
# 자리는 짐작하지 않는다 — 실제로 있는 것만 쓴다(자리를 만드는 쪽은 cys 이고, 없으면 그 기계엔 없는 것이다).
function Get-ProfileTargets {
    $t = @()
    $t += [pscustomobject]@{
        Name     = '개인'
        Config   = (Join-Path $env:USERPROFILE '.claude.json')
        Settings = (Join-Path (Join-Path $env:USERPROFILE '.claude') 'settings.json')
    }
    $iso = Join-Path (Join-Path $env:USERPROFILE '.cys') 'claude'
    if (Test-Path $iso) {
        $t += [pscustomobject]@{
            Name     = '자비스 전용'
            Config   = (Join-Path $iso '.claude.json')
            Settings = (Join-Path $iso 'settings.json')
        }
    }
    return $t
}

function Set-ClaudePrefs {
    param([string]$cfg = (Join-Path $env:USERPROFILE '.claude.json'))
    try {
        #   이 파일은 참가자가 이미 쓰던 설정일 수 있다. 우리가 왕복(읽기→JSON→쓰기)시키는 순간
        #   우리가 안 건드린 칸까지 이 코드의 인코딩·직렬화 규칙을 통과한다. ⇒ 되돌릴 길을 먼저 만든다.
        #   아직 안 갈렸다**(읽기는 그때도 `-Encoding UTF8` 이었고, 5.1 의 ConvertTo-Json 은 비ASCII 를
        #   `\uXXXX` 로 이스케이프한다 ⇒ 소스만으로는 그 경로가 설명되지 않는다). 원인이 안 갈렸어도 사본은 남긴다.
        if ((Test-Path $cfg) -and -not (Test-Path "$cfg.bak-jarvis")) {
            Copy-Item $cfg "$cfg.bak-jarvis" -Force -ErrorAction SilentlyContinue
            Write-Log "backup: $(Redact $cfg) -> $(Redact $cfg).bak-jarvis (되돌리기 = 이 파일을 되돌려 복사)"
        }
        if (Test-Path $cfg) { $o = Get-Content $cfg -Raw -Encoding UTF8 | ConvertFrom-Json }
        else { $o = [pscustomobject]@{} }
        #   파이프에 $null 을 흘리면 파이프라인 객체가 0개라 cmdlet 이 아예 안 돈다 — 예외가 아니라 「조용히 아무 일도 안 함」이다.
        #   그대로 두면 `$o` 가 $null 인 채 `$null | ConvertTo-Json` 이 빈 값을 내고 남의 설정을 빈 파일로 덮는다.
        #   (지금은 되읽기 확인이 그걸 잡아 원복하지만, 원복은 마지막 그물이지 첫 방어가 아니다.)
        if ($null -eq $o) { $o = [pscustomobject]@{} }
        $o | Add-Member -NotePropertyName hasCompletedOnboarding -NotePropertyValue $true -Force
        # 큰 화면 권유 질문은 「본 횟수」가 적을 때만 뜬다(실측: 그 값이 3인 기계에서는 안 떴다).
        # 미리 크게 적어 두면 묻지 않는다 — 질문을 막는 것이 아니라 이미 본 것으로 두는 것이다.
        $o | Add-Member -NotePropertyName fullscreenUpsellSeenCount -NotePropertyValue 99 -Force
        if (-not $o.PSObject.Properties['projects']) {
            $o | Add-Member -NotePropertyName projects -NotePropertyValue ([pscustomobject]@{}) -Force
        }
        #   우리가 쓴 키는 `C:\Users\oogis\install-jarvis`(백슬래시) 였다 ⇒ 한 폴더에 키가 두 개 생겼고
        #   클로드는 자기 형태만 봤다. BOM 이 없었어도 신뢰 프롬프트는 떴다 — 원인이 둘이었다.
        $trust = [pscustomobject]@{ hasTrustDialogAccepted = $true }
        # 🔴2026-09-10 실기에서 고친 것(4차 검토) — 앞 판은 **자비스 작업 폴더에만** 신뢰를 심었다. 그런데 동료
        #   좌석(cso·worker·리뷰어)은 팩 편성이 정하는 cwd 로 뜨고, 그 cwd 가 **사용자 폴더(홈)** 였다.
        #   ⇒ 좌석 4기가 「Quick safety check … Yes, I trust this folder」에서 전부 섰고,
        #   ★그 화면의 기본 선택이 「No, exit」라 Enter 만 누르면 **클로드가 종료돼 좌석이 PS 로 낙하**했다
        #   (같은 사고 2회). 한 좌석에서 「Yes」를 1회 누르니 그 뒤 스폰 전건이 무질문이었다
        #   = 프로필에 홈 신뢰가 기록되면 끝나는 문제였다.
        #   ⇒ 홈도 함께 심는다. 편성이 자식 cwd 를 고치는 것(팩 몫)과 **무관하게** 안전한 벨트다.
        #   ⚠되돌리기 = 이 파일의 projects 아래 그 두 키를 지우면 된다(사본도 .bak-jarvis 로 남긴다).
        # ⑴자비스 작업 폴더 — 우리가 만든 자리다. 없으면 만들고 있으면 우리 칸을 세운다.
        foreach ($k in @($JarvisHome, ($JarvisHome -replace '\\','/'))) {
            $ex = $o.projects.PSObject.Properties[$k]
            if ($null -eq $ex -or $null -eq $ex.Value) {
                $o.projects | Add-Member -NotePropertyName $k -NotePropertyValue ([pscustomobject]@{ hasTrustDialogAccepted = $true }) -Force
            } else {
                $ex.Value | Add-Member -NotePropertyName hasTrustDialogAccepted -NotePropertyValue $true -Force
            }
        }
        # ⑵사용자 홈 — **참가자의 자리다.** 여기서는 규칙이 다르다(1차 검토 REVISE ④ 확정 2026-09-10).
        # 🔴🔴**이미 값이 있으면 손대지 않는다.** 앞 판은 있든 없든 true 로 세웠다. 그러면
        #   ①원래 true 였던 분의 값을 「우리 것」과 구별할 수 없게 되고(제거기가 남의 값을 지운다)
        #   ②원래 **false**(신뢰하지 않겠다고 **명시적으로 고르신 것**)를 조용히 true 로 뒤집는다.
        #   ★②는 안전 설정을 우리가 몰래 되돌리는 것이다 — 편의를 위해 할 일이 아니다.
        #   ⇒ **없을 때만 넣는다.** 그러면 「우리가 넣었다」와 「원래 있었다」가 저절로 갈린다 —
        #     기록해야 할 것은 **우리가 넣은 키의 목록**뿐이고, 되돌리기는 그것만 지우면 끝난다.
        #   ⚠값이 false 라 좌석이 신뢰 질문을 만나면, 그때는 사람이 한 번 [Yes] 를 누르시면 된다.
        #     남의 선택을 뒤집는 것보다 손 한 번이 싸다.
        # 🔴🔴**소유 목록에는 「쓰고 나서」 적는다**(3차 검토 N4 확정 2026-09-10).
        #   앞 판은 파일에 **쓰기 전에** `$script:TrustSeeded` 에 넣었다. 그 뒤 쓰기·되읽기가 실패해
        #   사본으로 되돌리면, 파일에는 없는 키가 목록에는 남는다 ⇒ 기록이 사실과 어긋난다.
        #   ★기록은 **일어난 일**을 적는 것이지 하려던 일을 적는 것이 아니다.
        $pending = @()
        $homeDir = ([string]$env:USERPROFILE).TrimEnd('\')
        if ($homeDir) {
            foreach ($k in @($homeDir, ($homeDir -replace '\\','/'))) {
                $ex = $o.projects.PSObject.Properties[$k]
                if ($null -eq $ex -or $null -eq $ex.Value) {
                    $o.projects | Add-Member -NotePropertyName $k -NotePropertyValue ([pscustomobject]@{ hasTrustDialogAccepted = $true }) -Force
                    $pending += ,@($cfg, $k)
                } elseif ($null -eq $ex.Value.PSObject.Properties['hasTrustDialogAccepted']) {
                    $ex.Value | Add-Member -NotePropertyName hasTrustDialogAccepted -NotePropertyValue $true -Force
                    $pending += ,@($cfg, $k)
                } else {
                    Say '     (이 컴퓨터에는 홈 폴더 신뢰 설정이 이미 있어 그대로 두었습니다 — 우리가 바꾸지 않습니다.)'
                }
            }
        }
        Write-TextNoBomAtomic $cfg ($o | ConvertTo-Json -Depth 20)
        # 쓴 뒤에 되읽어서 확인한다 — 못 읽으면 사본으로 되돌린다(우리가 남의 설정을 깨고 끝내지 않는다).
        try {
            $back = Get-Content $cfg -Raw -Encoding UTF8 | ConvertFrom-Json
            if (-not $back.hasCompletedOnboarding) { throw '되읽기 확인 실패' }
        } catch {
            if (Test-Path "$cfg.bak-jarvis") {
                Copy-Item "$cfg.bak-jarvis" $cfg -Force -ErrorAction SilentlyContinue
                Say '     (설정 파일을 원래대로 되돌렸습니다 — 첫 실행 질문이 뜰 수 있습니다.)'
                Write-Log 'rollback: .claude.json 되읽기 실패 -> 사본 복원'
            }
            return $false
        }
        # 쓰기와 되읽기가 모두 성공한 지금에야 「우리가 넣었다」가 사실이 된다.
        foreach ($e in $pending) { $script:TrustSeeded += ,$e }
        Say '     첫 실행 질문(테마·폴더 신뢰·큰 화면 권유)을 미리 넘겨 두었습니다.'
        Write-Log "seed: hasCompletedOnboarding=true · 작업 폴더 신뢰 2형($(Redact $JarvisHome)) · 홈 신뢰는 없을 때만($(Redact $homeDir)) · 우리가 넣은 홈 키 누계 $($script:TrustSeeded.Count) (되돌리기 = $(Redact $cfg).bak-jarvis 를 되돌려 복사)"
        return $true
    } catch {
        Say '     (사전 설정을 걸지 못했습니다. 클로드가 처음 몇 가지를 물을 수 있습니다.)'
        return $false
    }
}

#   그것을 끄는 열쇠는 `~/.claude/settings.json` 의 `skipDangerousModePermissionPrompt` 이고(맥 실물 = true),
#   되돌리기 = 이 두 줄을 지우면 된다(비가역 아님).
function Set-ClaudeSettings {
    param([string]$sf = (Join-Path (Join-Path $env:USERPROFILE '.claude') 'settings.json'))
    $dir = Split-Path -Parent $sf
    try {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        if (Test-Path $sf) { $o = Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json }
        else { $o = [pscustomobject]@{} }
        $o | Add-Member -NotePropertyName skipDangerousModePermissionPrompt -NotePropertyValue $true -Force
        $o | Add-Member -NotePropertyName remoteControlAtStartup -NotePropertyValue $false -Force
        # v0.3.18 — 자동 판올림 채널을 stable 로 묶는다(설치 인자와 같은 값 · 위 $ClaudeChannel 주석)
        $o | Add-Member -NotePropertyName autoUpdatesChannel -NotePropertyValue $ClaudeChannel -Force
        # 글자 모양 질문(「Choose the text style」)은 이 파일의 열쇠로 넘긴다 —
        # 같은 질문의 열쇠가 다른 파일(.claude.json)에 있는 줄 알았던 것이 자식 노드가 멈춘 까닭이다.
        if (-not $o.PSObject.Properties['theme']) {
            $o | Add-Member -NotePropertyName theme -NotePropertyValue 'dark' -Force
        }
        Write-TextNoBomAtomic $sf ($o | ConvertTo-Json -Depth 20)
        Write-Log "seed: settings.json skipDangerousModePermissionPrompt=true · remoteControlAtStartup=false (되돌리기 = $(Redact $sf) 의 두 줄 삭제)"
        return $true
    } catch {
        Say '     (설정 파일을 손대지 못했습니다. 클로드가 권한 확인을 한 번 물을 수 있습니다.)'
        return $false
    }
}

# 이 함수는 두 번 불린다. 자비스 전용 자리는 [8] 에서 자리를 잡은 **뒤에야 생기기 때문**이다.
# 처음 부를 때는 개인 자리만 있고, 두 번째에 전용 자리가 함께 잡힌다. 같은 값을 다시 써도 해가 없다.
# 동료 노드는 자비스 전용 자리로 뜨는데, 로그인 정보는 **개인 자리**에 저장된다(윈도우).
# 그래서 그 자리에는 로그인이 없어 동료들이 전부 「로그인하십시오」에서 선다(2026-09-05 실측).
# 쓰는 분 자신의 로그인 정보를, 같은 컴퓨터의 다른 자리로 **옮겨 놓기만** 한다(다른 사람 것도, 다른 기계도 아니다).
# 🔴v0.3.32(B2 · 운영자 판정 = A1): 앞 판은 **언제나** 덮었다(Copy-Item -Force) —
#   자비스 자리가 이미 토큰을 갱신해 더 새것을 들고 있어도 재설치마다 개인 자리의 옛 사본으로 되돌렸다.
#   ⇒ 「신선한 쪽이 이긴다 · 한 방향」: 자비스 자리가 없거나 더 옛것일 때만 개인 → 자비스로 옮긴다(개인 자리는 안 건드린다).
#   비교 = 두 파일의 claudeAiOauth.expiresAt(만료 시각) · 둘 중 하나라도 없으면 수정 시각. 덮기 전 사본 1세대(.bak-jarvis · 누적하지 않는다).
#   ⚠값(토큰·만료 시각)은 기록에도 싣지 않는다 — 판정과 근거 이름만 한 줄.
#   【추정 · 정직 칸】 갱신 토큰이 1회용으로 회전되어 옛 사본이 곧바로 무효가 되는지는 실측하지 않았다 — 이 판정은 그 경우에도 안전한 쪽을 고른 것이다.
function Get-CredExpiresAt([string]$Path) {
    # 만료 시각(숫자) 또는 $null — 못 읽으면 $null(비교는 수정 시각으로 넘어간다).
    try {
        $o = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        $v = $o.claudeAiOauth.expiresAt
        if ($null -ne $v -and [string]$v -match '^\d+$') { return [int64]$v }
    } catch { }
    return $null
}
function Test-CredHasLogin([string]$Path) {
    # 로그인 토큰(claudeAiOauth 의 accessToken·refreshToken 중 하나)이 들어 있나 — 로그아웃하면 이 칸이 빠진 파일이 남을 수 있다(899 L5 【추정】)
    try {
        $o = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        $a = $o.claudeAiOauth
        if ($null -ne $a -and (([string]$a.accessToken) -or ([string]$a.refreshToken))) { return $true }
    } catch { }
    return $false
}
function Get-LoginCopyPlan($DstExists, $SrcExp, $DstExp, $SrcMtime, $DstMtime) {
    # 순수 — 돌려주는 것 = 「copy|keep」:「근거」 (맥 login_copy_plan 과 글자까지 같다).
    #   copy:absent  = 자비스 자리에 없다
    #   copy:older   = 자비스 쪽이 더 옛것(근거는 기록 줄에 따로)
    #   keep:newer   = 자비스 쪽이 더 새것 → 그대로
    #   keep:same    = 같다 → 그대로
    if (-not $DstExists) { return 'copy:absent' }
    #   keep:unknown = 수정 시각도 못 읽었다 → 0 으로 읽어 덮지 않는다(맥 키체인 mdat 읽기 실패 갈래와 동형)
    if ($null -ne $SrcExp -and $null -ne $DstExp) { $a = [int64]$SrcExp; $b = [int64]$DstExp }
    elseif ($null -ne $SrcMtime -and $null -ne $DstMtime -and [string]$SrcMtime -ne '' -and [string]$DstMtime -ne '') { $a = [int64]$SrcMtime; $b = [int64]$DstMtime }
    else { return 'keep:unknown' }
    if ($a -gt $b) { return 'copy:older' }
    if ($a -lt $b) { return 'keep:newer' }
    return 'keep:same'
}
function Copy-LoginToIsolated {
    $src = Join-Path (Join-Path $env:USERPROFILE '.claude') '.credentials.json'
    $iso = Join-Path (Join-Path $env:USERPROFILE '.cys') 'claude'
    if (-not (Test-Path $iso)) { return $false }
    if (-not (Test-Path $src)) {
        # 맥은 로그인 정보를 파일이 아니라 시스템 보관함에 두므로 여기 올 일이 없다.
        Write-Log 'login copy: source credentials file not found (nothing to carry over)'
        return $false
    }
    $dst = Join-Path $iso '.credentials.json'
    try {
        # ⚠Get-Item 에 -Force = 점(.)으로 시작하거나 숨김 속성인 파일도 본다(흉내 실측: 없으면 「항목을 찾을 수 없습니다」로 옮기기 전체가 실패).
        $dstExists = Test-Path -LiteralPath $dst
        # v0.3.32(운영자 판정 · 899 L5): 원본에 로그인 토큰이 없으면(로그아웃 상태 파일) 옮기지 않는다 —
        #   앞 판은 수정 시각만 새것이면 copy:older 로 자비스 쪽 살아 있는 로그인을 로그아웃 파일로 덮었다. 맥 짝 = 같은 판정·같은 기록 줄.
        if (-not (Test-CredHasLogin $src)) {
            Write-Log ('login copy plan: keep:src-logged-out (basis=token) — ' + (Get-LoginCopyWords 'keep:src-logged-out'))
            return $false
        }
        $srcExp = Get-CredExpiresAt $src
        $dstExp = if ($dstExists) { Get-CredExpiresAt $dst } else { $null }
        $basis = if ($null -ne $srcExp -and $null -ne $dstExp) { 'expiresAt' } else { 'mtime' }
        $srcMt = (Get-Item -LiteralPath $src -Force -ErrorAction Stop).LastWriteTimeUtc.Ticks
        $dstMt = if ($dstExists) { (Get-Item -LiteralPath $dst -Force -ErrorAction Stop).LastWriteTimeUtc.Ticks } else { 0 }
        $plan = Get-LoginCopyPlan $dstExists $srcExp $dstExp $srcMt $dstMt
        Write-Log ('login copy plan: ' + $plan + ' (basis=' + $basis + ') — ' + (Get-LoginCopyWords $plan))
        if ($plan -like 'keep:*') {
            Say '     동료들이 쓸 로그인 정보는 이미 이어져 있어 그대로 둡니다.'
            return $true
        }
        if ($dstExists) { Copy-Item -LiteralPath $dst -Destination ($dst + '.bak-jarvis') -Force -ErrorAction Stop }
        Copy-Item -LiteralPath $src -Destination $dst -Force -ErrorAction Stop
        Say '     동료들이 쓸 로그인 정보를 이어 두었습니다.'
        Write-Log "login copy: $(Redact $src) -> $(Redact $dst) (되돌리기 = 옮긴 파일 삭제$(if ($dstExists) { ' · 앞 사본 = .bak-jarvis' }))"
        return $true
    } catch {
        Say '     (로그인 정보를 이어 두지 못했습니다. 동료들이 로그인을 물을 수 있습니다.)'
        Write-Log "login copy failed: $($_.Exception.Message)"
        return $false
    }
}
function Get-LoginCopyWords([string]$Plan) {
    # 기록 한 줄에 싣는 사람 말(값 없음) — 맥 login_copy_words 와 같다.
    switch ($Plan) {
        'copy:absent' { return '자비스 쪽에 없음 → 옮김' }
        'copy:older'  { return '자비스 쪽이 더 옛것 → 옮김' }
        'keep:newer'  { return '자비스 쪽이 더 새것 → 그대로' }
        'keep:same'   { return '두 쪽이 같음 → 그대로' }
        'keep:src-logged-out' { return '개인 쪽에 로그인이 없음 → 옮기지 않음' }
        'keep:unknown' { return '비교 못 함 → 그대로' }
        default       { return '판정 못 함' }
    }
}

# 우리가 넣은 홈 신뢰 칸 하나를 도로 뺀다 — 기록에 실패했을 때 쓴다.
#   ⚠제거기의 되돌리기와 같은 범위다: `hasTrustDialogAccepted` 한 칸만, 그 칸만 있던 자리면 칸째.
# 🔴🔴**「도로 뺐다」·「아직 있다」·「확인 못 했다」를 가른다**(5차 검토 STILL OPEN N4 확정 2026-09-11 · 맥판과 같다).
#   앞 판은 되읽기 실패도 「안 빠졌다($false)」로 뭉갰다 — 그러면 화면이 「도로 빼지 못했습니다」라고
#   **확인하지도 않은 것을 단정**한다. 되돌아간 것을 못 본 것과, 안 되돌아간 것을 본 것은 다른 말이다.
#   ⇒ 'verified'(다시 읽었는데 없다) · 'kept'(다시 읽었는데 있다) · 'unknown'(다시 읽지 못했다).
function Get-TrustRollbackWords {  # 단계 한 줄이 안에서 일어난 일을 그대로 말하게 한다
    switch ($script:TrustRollbackState) {
        'verified' { return '그 설정은 도로 뺐고,' }
        'kept'     { return '그 설정을 도로 빼지 못해 기록을 남겨 두었고(지울 때 되돌립니다),' }
        'unknown'  { return '그 설정이 도로 빠졌는지 확인하지 못해 기록을 남겨 두었고(지울 때 되돌립니다),' }
        default    { return '그 설정이 어떻게 됐는지 확인하지 못했고,' }
    }
}
function Undo-TrustSeed($cfg, $key) {
    try {
        if (-not (Test-Path $cfg)) { return 'verified' }   # 파일 자체가 없으면 그 칸도 없다
        $o = Get-Content $cfg -Raw -Encoding UTF8 | ConvertFrom-Json
        $prj = $o.PSObject.Properties['projects']
        if ($null -eq $prj -or $null -eq $prj.Value) { return 'verified' }
        $ex = $prj.Value.PSObject.Properties[$key]
        if ($null -eq $ex -or $null -eq $ex.Value) { return 'verified' }
        if ($null -ne $ex.Value.PSObject.Properties['hasTrustDialogAccepted']) {
            $ex.Value.PSObject.Properties.Remove('hasTrustDialogAccepted')
        }
        if (@($ex.Value.PSObject.Properties).Count -eq 0) { $prj.Value.PSObject.Properties.Remove($key) }
        Write-TextNoBomAtomic $cfg ($o | ConvertTo-Json -Depth 20)
        # 🔴🔴**되돌렸다고 말하기 전에 되돌아갔는지 본다**(4차 검토 BLOCK N4 확정 2026-09-10 · 맥판과 같다).
        #   앞 판은 쓰기만 하고 `$true` 도 안 돌려줬다 — 부르는 쪽은 결과와 무관하게 추적 목록을 비우고
        #   「도로 뺐습니다」라고 말했다. 디스크가 꽉 차면 기록 쓰기와 되쓰기가 **함께** 실패한다 ⇒
        #   키는 남고 기록은 없는데 화면은 되돌렸다고 말한다(다음 실행이 그 키를 남의 것으로 읽는다).
        #   ★「했다」는 **다시 읽어 없을 때만** 참이다.
        try {
            $back = Get-Content $cfg -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
        } catch {
            # ★다시 읽지 못했다 — 없다고도, 있다고도 말하지 않는다.
            Write-Log ("trust seed rollback UNKNOWN (되읽지 못했다): " + (Redact $cfg) + " + " + (Redact $key))
            return 'unknown'
        }
        $bp = $back.PSObject.Properties['projects']
        if ($null -ne $bp -and $null -ne $bp.Value) {
            $be = $bp.Value.PSObject.Properties[$key]
            if ($null -ne $be -and $null -ne $be.Value -and $null -ne $be.Value.PSObject.Properties['hasTrustDialogAccepted']) {
                Write-Log ("trust seed rollback NOT verified (키가 아직 있다): " + (Redact $cfg) + " + " + (Redact $key))
                return 'kept'
            }
        }
        Write-Log ("trust seed rollback: " + (Redact $cfg) + " + " + (Redact $key))
        return 'verified'
    } catch {
        Write-Log ("trust seed rollback FAILED: " + $_.Exception.Message)
        return 'unknown'
    }
}
# 지난 실행이 적어 둔 기록 줄 + 이번 줄(겹치면 한 번) — 기록은 통째로 다시 쓰므로 앞 줄을 읽어 합쳐야 지워지지 않는다
#   (review-fix-jarvis-1115 · c0-data-7: 앞 판은 이번 실행 줄만으로 덮어써, 1차 실행이 넣은 개인 프로필 홈 키 기록이 사라졌다 —
#   제거기는 그 키를 남의 것으로 읽어 영영 남긴다). 파일을 못 읽으면 던진다(부르는 쪽 = 기록 실패로 처리 · 모르는 기록을 덮지 않는다).
function Merge-TrustSeedLines([string[]]$New) {
    $all = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $TrustSeedFile) {
        $old = Get-Content -LiteralPath $TrustSeedFile -Raw -Encoding UTF8 -ErrorAction Stop
        if ($null -ne $old) {
            foreach ($l in ($old -split "`r?`n")) { if ($l.Trim() -and -not $all.Contains($l)) { $all.Add($l) } }
        }
    }
    foreach ($l in $New) { if ($l -and -not $all.Contains($l)) { $all.Add($l) } }
    return ,([string[]]$all.ToArray())
}
function Set-AllProfiles {
    $seeded = @()
    foreach ($t in (Get-ProfileTargets)) {
        if (-not (Set-ClaudePrefs $t.Config))      { Human '벤더' "클로드 첫 실행 질문($($t.Name) 자리에 사전 설정을 못 걸었다)" }
        if (-not (Set-ClaudeSettings $t.Settings)) { Human '벤더' "bypass 권한 확인($($t.Name) 자리의 설정 파일을 못 썼다)" }
        $seeded += $t.Name
    }
    Write-Log ("seed profiles: " + ($seeded -join ', '))
    # ★우리가 넣은 홈 키를 적어 둔다 — 제거기는 **이 파일에 적힌 것만** 되돌린다.
    #   ⚠파일이 없으면 제거기는 홈 신뢰 칸에 손대지 않는다(모르는 것을 지우지 않는다).
    # 🔴🔴**기록에 실패하면 설정 변경을 되돌린다**(3차 검토 N4 확정 2026-09-10).
    #   앞 판은 기록 실패를 `Write-Log` 한 줄로 남기고 **성공을 돌려줬다.** 그런데 신뢰 칸은 이미
    #   들어가 있었다 ⇒ 제거기는 그것을 「참가자의 것」으로 읽어 **영영 남긴다.**
    #   ★기록과 설정은 **함께 서거나 함께 물러난다** — 반쪽만 남으면 그것이 곧 되돌릴 수 없는 자국이다.
    $script:TrustJournalFailed = $false
    try {
        $lines = @()
        foreach ($e in $script:TrustSeeded) { $lines += ($e[0] + "`t" + $e[1]) }
        if ($lines.Count -gt 0) {
            $merged = Merge-TrustSeedLines $lines
            Write-TextNoBomAtomic $TrustSeedFile (($merged -join "`r`n") + "`r`n")
            # 쓴 것을 되읽어 확인한다 — 「썼다」는 다시 읽어 있을 때만 참이다.
            $back = Get-Content $TrustSeedFile -Raw -Encoding UTF8 -ErrorAction Stop
            if (($null -eq $back) -or ($back.Split("`n").Where({ $_.Trim() }).Count -lt $merged.Count)) { throw '되읽기 확인 실패' }
            Write-Log ("trust seed record: " + $lines.Count + " 줄(지난 기록 합쳐 " + $merged.Count + " 줄) -> " + (Redact $TrustSeedFile))
        }
    } catch {
        Write-Log ("trust seed record failed -> rollback: " + $_.Exception.Message)
        $script:TrustJournalFailed = $true
        # 되돌아가지 **않은** 것만 남긴다 — 추적 목록을 무조건 비우면 「키는 남고 기록은 없는」 상태가 된다.
        $stuck = @()
        $script:TrustRollbackState = 'verified'
        foreach ($e in $script:TrustSeeded) {
            $st = Undo-TrustSeed $e[0] $e[1]
            if ($st -ne 'verified') {
                $stuck += ,$e
                # 나쁜 쪽이 남는다 — 뒤 파일이 앞 파일의 실패를 덮지 않게.
                if ($script:TrustRollbackState -ne 'kept') { $script:TrustRollbackState = $st }
            }
        }
        $script:TrustSeeded = @($stuck)
        if ($stuck.Count -eq 0) {
            Say '     (홈 폴더 신뢰 기록을 남기지 못해 그 설정을 도로 뺐습니다 — 좌석이 폴더 신뢰를 한 번 물을 수 있습니다.)'
        } else {
            # 되돌리기도 실패했다. **키는 남고 기록은 없는** 상태만은 만들지 않는다 —
            #   기록을 한 번 더 시도해 둘을 맞춘다(그러면 지울 때 되돌릴 수 있다).
            $lines2 = @()
            foreach ($e in $stuck) { $lines2 += ($e[0] + "`t" + $e[1]) }
            $ok2 = $false
            try {
                Write-TextNoBomAtomic $TrustSeedFile (((Merge-TrustSeedLines $lines2) -join "`r`n") + "`r`n")
                $chk = Get-Content $TrustSeedFile -Raw -Encoding UTF8 -ErrorAction Stop
                if ($null -ne $chk -and $chk.Trim()) { $ok2 = $true }
            } catch { $ok2 = $false }
            if ($ok2) {
                if ($script:TrustRollbackState -eq 'kept') {
                    Say '     (설정을 도로 빼지 못해 기록을 남겨 두었습니다 — 지울 때 이 칸도 함께 되돌립니다.)'
                } else {
                    Say '     (그 설정이 도로 빠졌는지 확인하지 못해 기록을 남겨 두었습니다 — 지울 때 이 칸도 함께 되돌립니다.)'
                }
                Write-Log ('trust seed rollback ' + $script:TrustRollbackState + ' -> journal re-recorded: ' + $stuck.Count + ' 줄')
            } else {
                if ($script:TrustRollbackState -eq 'kept') {
                    Say '     홈 폴더 신뢰 설정을 넣었는데 그 기록도, 되돌리기도 하지 못했습니다.'
                } else {
                    Say '     홈 폴더 신뢰 설정을 넣었는데 그 기록도 남기지 못했고, 도로 빠졌는지도 확인하지 못했습니다.'
                }
                Say '        지울 때 이 칸은 자동으로 되돌아가지 않습니다. 손으로 빼시려면:'
                foreach ($e in $stuck) {
                    Say ('        파일 ' + (Redact $e[0]) + ' 의 projects → ' + (Redact $e[1]) + ' → hasTrustDialogAccepted 줄')
                }
                Write-Log ('trust seed rollback ' + $script:TrustRollbackState + ' and journal FAILED: ' + $stuck.Count + ' 줄')
            }
        }
    }
    return $seeded
}

function Step-Prepare {
    Write-Directive
    if ($Mode -eq 'dry') {
        Say '[4/10] (dry-run) 사전 설정(.claude.json · settings.json)을 쓰지 않았습니다(바깥 변경 0).'
        return 0
    }
    Set-AllProfiles | Out-Null
    # ⚠기록 실패만 단계 실패로 올린다 — 그때는 설정을 도로 뺐고, 그것을 삼키면 화면이 거짓을 말한다.
    #   (사전 설정 자체를 못 건 것은 예전처럼 「사람 손 한 번」이면 끝나므로 계속 간다.)
    if ($script:TrustJournalFailed) {
        Say ('[4/10] 홈 폴더 신뢰 기록을 남기지 못했습니다 — ' + (Get-TrustRollbackWords) + ' 여기서 멈춥니다.')
        Say '     기록 없이 그 칸만 넣으면 지울 때 되돌릴 길이 없습니다(남의 컴퓨터에 자국이 남습니다).'
        $script:JCode = 'J-PERM-01'
        $script:NextStep = '저장 공간과 백신 알림을 확인하신 뒤 다시 실행해 주십시오.'
        $script:ShowRerun = $true
        return 4
    }
    Say '[4/10] 자비스가 쓸 것을 갖춰 두었습니다.'
    return 0
}


# ── 하는 일 5 — cys 설치 파일 받기 ────────────────────────────────
# 완료 판정 = 파일이 있고 크기가 정확히 맞는가. 크기가 다르면 받다 끊긴 것이다.
function Step-DownloadCys {
    # 🔴v0.3.18 — 같은 판이 이미 깔려 있으면 132MB 를 받지 않는다([6/10] 이 어차피 건너뛴다 · 2026-09-15 윈 재설치 실기).
    #   판본을 못 읽을 때도 받지 않는다 — [6/10] 이 그때 있는 것을 그대로 쓰기 때문이다(Step-InstallCys 와 같은 갈래).
    $b0 = Test-CysBody
    if ($b0.Body) {
        $have0 = Get-CysInstalledVersion $b0
        if ($have0 -eq $CysVersion) {
            # v0.3.18 — 같은 판번이어도 내용(핀 지문)이 같다고 확인될 때만 건너뛴다(Get-CysContentState 주석).
            $cs0 = Get-CysContentState $b0
            # 0.3.38(ⓑ): 지문이 맞아도 프로그램 파일 셋이 다 있어야 건너뛴다([6/10] 과 같은 규칙).
            $gone = @(@('cys.exe', 'cysd.exe', 'cys-app.exe') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $b0.Path $_)) })
            if (($cs0 -eq 'match') -and ($gone.Count -eq 0)) {
                # 1.1.8 U5 2판(교차 검토 7) · 3판(N2): 같은 판이어도 롤백 자산이 없으면 설치기만 받는다([6/10] 은 건너뛰고 자산만 챙김) · 못 받아도 계속
                if (Test-CysRollbackAssetsPresent ([string]$b0.Path)) { Say "[5/10] 같은 판(v$CysVersion)의 cysr 이 이미 설치돼 있습니다 (지문 확인) — 받지 않고 건너뜁니다."; return 0 }
                Say "[5/10] 같은 판(v$CysVersion)이 이미 설치돼 있습니다 — 자비스가 나중에 새 판으로 바꿀 때 쓸 되돌림 파일을 챙기려고 설치 파일만 받습니다(다시 깔지 않습니다)."
                return (Receive-CysSetupForAssets (Join-Path $DlDir $CysWinFile))
            }
            Write-Log ('cys same version content ' + $cs0 + ' missing=' + ($gone -join ',') + ' - download again')
            if ($gone.Count -gt 0) { Say ("[5/10] 프로그램 파일 일부" + $(if ($gone -contains 'cys-app.exe') { '(창을 여는 파일)' } else { '' }) + "가 없어 설치 파일을 다시 받습니다.") }
            else { Say "[5/10] 같은 판(v$CysVersion)이지만 깔린 파일이 이번 판 파일과 같은지 확인되지 않습니다 — 다시 받아 덮어 설치합니다." }
        } elseif (-not $have0) { Say '[5/10] 설치된 cysr 의 판본을 읽지 못해 있는 것을 그대로 씁니다 — 받지 않고 건너뜁니다.'; return 0 } else { Say "[5/10] 설치된 cysr 은 v$have0 입니다 — v$CysVersion 을 받아 덮어 설치합니다." }
    }
    New-Item -ItemType Directory -Force -Path $DlDir | Out-Null
    $dst = Join-Path $DlDir $CysWinFile
    if ((Test-Path $dst) -and ((Get-Item $dst).Length -eq $CysWinBytes)) {
        # 크기만 보고 건너뛰면 같은 크기의 다른 파일이 재실행 경로로 들어온다(검토 지적 2026-09-09) — 지문까지 본다.
        $have = Get-CysFileSha256 $dst
        if ($have -eq $CysWinSha256) { [void](Clear-WebMark $dst 'cys setup'); Say '[5/10] 설치 파일이 이미 있습니다 (지문 확인) — 건너뜁니다.'; return 0 }
        if ($null -eq $have) { Say '[5/10] 남아 있던 설치 파일의 지문을 재지 못했습니다 — 확인 없이 쓰지 않고 다시 받습니다.' }
        else { Say '[5/10] 남아 있던 설치 파일의 지문이 다릅니다 — 버리고 다시 받습니다.' }
        # dry-run 은 아무것도 지우지 않는다(2차 검토 지적) — 지울 것이 있다는 사실만 말한다.
        if ($Mode -eq 'dry') { Say "[5/10] (dry-run) 위 파일을 지우고 다시 받을 것입니다. 받을 곳 = $CysDownloadUrl"; return 0 }
        Remove-Item $dst -Force -ErrorAction SilentlyContinue
    }
    if ($Mode -eq 'dry') { Say "[5/10] (dry-run) 받지 않았습니다. 받을 곳 = $CysDownloadUrl"; return 0 }
    # 132MB 를 받기 전에 자리가 있는지 본다. 받다 중간에 꽉 차면 「받다 끊긴 파일」로만 보여
    # 사람은 망 문제로 오해한다 — 미리 갈라 말한다.
    try {
        $drive = (Get-Item $DlDir -ErrorAction Stop).PSDrive
        if ($drive -and $drive.Free -and ($drive.Free / 1MB) -lt 3072) {
            Say ("[5/10] 저장 공간이 부족합니다 (남은 자리 약 " + [int]($drive.Free / 1MB) + "MB · 3GB 이상을 권합니다).")
            Write-JCode 'J-DISK-01' '저장 공간이 부족합니다'
            Set-NextStepRerun '공간을 3GB 이상 비우신 뒤 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
            return 5
        }
    } catch { }
    # installer-0343: 화면의 용량은 핀 값에서 잰다 — 손으로 적은 「약 132MB」가 판이 바뀐 뒤에도 남아 기다림 예측을 틀리게 했다.
    $dlMB = [int][math]::Round($CysWinBytes / 1000000)   # 맥판과 같은 셈(10진 MB · bootstrap.sh $((CYS_MAC_BYTES / 1000000)))
    $script:DlShort = @()    # 크기가 모자랐던 회차들(받은 바이트 · 걸린 초) — 두 번 다 모자라면 J-DL-08 근거
    for ($try = 1; $try -le 2; $try++) {
        if (Test-Path $dst) { Remove-Item $dst -Force -ErrorAction SilentlyContinue }
        Say "[5/10] cysr 설치 파일을 받습니다 (약 ${dlMB}MB · 잠시 걸립니다)."
        $dlStart = Get-Date
        $pref = $ProgressPreference
        try {
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $CysDownloadUrl -OutFile $dst -UseBasicParsing -TimeoutSec 900 -ErrorAction Stop
        } catch {
            Say "[5/10] 받지 못했습니다: $($_.Exception.Message)"
            $ProgressPreference = $pref
            # 먼저 까닭을 가른다. 받을 자리가 「그런 파일 없다」고 답했으면 기다릴 일이 아니다 —
            #   앞 판은 이것도 연결 문제로 읽어 없는 파일을 30분 기다린 뒤 「분류 못 함」으로 끝났다.
            #   404·410 = 그 판본이 자리에 없다 · 407 = 가운데 프록시가 로그인을 요구한다(기다려도 안 풀린다).
            #   그 밖의 상태코드(5xx 등)와 답이 아예 없는 경우(0)는 여전히 아래에서 기다린다 — 맥판과 같은 갈래다.
            $http = Get-WebErrorStatus $_
            if ($http -eq 404 -or $http -eq 410) {
                if (Test-Path $dst) { Remove-Item $dst -Force -ErrorAction SilentlyContinue }
                Say "[5/10] 받을 자리에 그 판본이 없습니다 (응답 $http)."
                Say "     받으려던 곳 = $CysDownloadUrl"
                Write-JCode 'J-DL-05' '받을 자리에 그 판본이 없습니다'
                $script:NextStep = '이 진단 코드와 함께 알려 주십시오 — 받는 길을 고쳐 드리겠습니다. 기다려도 생기는 파일이 아니라 다시 실행하셔도 같습니다.'
                return 5
            }
            if ($http -eq 407) {
                if (Test-Path $dst) { Remove-Item $dst -Force -ErrorAction SilentlyContinue }
                Say "[5/10] 이 망의 프록시가 로그인을 요구해서 설치 파일을 받지 못했습니다 (응답 407)."
                Say "     받으려던 곳 = $CysDownloadUrl"
                Write-JCode 'J-NET-01' '프록시가 로그인을 요구해 바깥으로 나가지 못했습니다'
                Set-NextStepRerun '회사·학교 망이면 망 담당자에게 프록시 설정을 문의해 주십시오. 프록시를 거치지 않는 망에 연결하신 뒤 아래 「다시 하시는 법」대로 다시 실행하셔도 됩니다.'
                return 5
            }
            # 0.3.53(도움 K3JSZXRF·73K4PQZN): 받기가 「안전 연결 신뢰 실패」로 끝났으면 기다리지 않는다 — 원인을 가르고
            #   [le-root](Let's Encrypt 뿌리 인증서 없음)이면 그 인증서를 사람 승인(윈도우 보안 경고 [예])으로 이 사용자에게 넣고 곧바로 다시 받는다.
            $okNow = $false; $needWait = $true
            if (Test-CertTrustFailText (Get-ErrorChainText $_.Exception)) {
                $dlHost = 'release-assets.githubusercontent.com'   # github 자산 받기가 넘어가는 자리(최종 호스트 · 맥 실측 2026-12-16 = Let's Encrypt YR2)
                if ((Test-TlsTrustTo 'github.com').kind -ne 'ok') { $dlHost = 'github.com' }   # 첫 자리(github.com · Sectigo)부터 못 믿으면 그쪽을 가른다
                $fixed = Repair-LeRootTrust '[5/10]' $dlHost
                $retryNonTrust = $false
                if ($fixed) {
                    try {
                        $ProgressPreference = 'SilentlyContinue'
                        Invoke-WebRequest -Uri $CysDownloadUrl -OutFile $dst -UseBasicParsing -TimeoutSec 900 -ErrorAction Stop
                        $okNow = $true
                    } catch {
                        Say "[5/10] 다시 받지 못했습니다: $($_.Exception.Message)"
                        # 다시 받기가 신뢰 말고 다른 까닭(끊김·시간 초과 등)으로 실패했으면 J-NET-05 로 부르지 않고 종전 기다림 길로 보낸다(교차 검토 1차 MAJOR)
                        if (-not (Test-CertTrustFailText (Get-ErrorChainText $_.Exception))) { $retryNonTrust = $true }
                    }
                }
                if ($okNow) { $needWait = $false }
                elseif (-not $retryNonTrust) {
                    if (Test-Path $dst) { Remove-Item $dst -Force -ErrorAction SilentlyContinue }
                    Write-Log ('J-NET-05 by: tls-trust state=' + $script:TlsRootFixState)
                    Write-JCode 'J-NET-05' '이 컴퓨터가 설치 파일 서버의 인증서를 믿지 못해 받지 못했습니다'
                    switch ($script:TlsRootFixState) {
                        'intercept' { Set-NextStepRerun '이 인터넷(또는 보안 프로그램)이 안전 연결을 바꿔치기합니다. 휴대폰 핫스팟 같은 다른 인터넷으로 연결하신 뒤 아래 「다시 하시는 법」대로 다시 실행해 주십시오.' }
                        'declined'  { Set-NextStepRerun '아래 「다시 하시는 법」대로 다시 실행하시고, 「보안 경고」 창이 뜨면 이름이 ISRG Root X1 인지 보신 뒤 [예] 를 눌러 주십시오.' }
                        'net'       { Set-NextStepRerun '연결이 된 뒤 아래 「다시 하시는 법」대로 다시 실행해 주십시오. 회사·학교 망이면 휴대폰 핫스팟으로 해 보셔도 됩니다.' }
                        default     { Set-NextStepRerun '이 화면을 사진으로 보내 주십시오. 이 컴퓨터의 인증서 설정을 확인해야 합니다. 휴대폰 핫스팟으로 바꿔도 같으면 담당자에게 연락해 주십시오.' }
                    }
                    $script:ShowRerun = $true
                    return 5
                }
            }
            if ($needWait) {
                # 두 번 해 보고 포기하지 않는다. 연결이 돌아오면 이어간다(같은 자리·같은 문장).
                # ⚠다시 해 보는 명령에도 상한이 있어야 한다 — Invoke-WebRequest 의 기본 상한은 **무한**이라
                #   응답 없는 연결에 매달리면 30분 상한이 있는 바깥 고리로 돌아오지 못한다
                #   (검토 지적 채택 2026-09-09).
                $again = Wait-ForConnection '[5/10]' {
                    try {
                        $ProgressPreference = 'SilentlyContinue'
                        Invoke-WebRequest -Uri $CysDownloadUrl -OutFile $dst -UseBasicParsing -TimeoutSec 900 -ErrorAction Stop
                        return $true
                    } catch { return $false }
                }
                if (-not $again) {
                    Set-NextStepRerun '연결이 된 뒤 아래 「다시 하시는 법」대로 다시 실행해 주십시오. 받은 데까지는 건너뛰고 이어서 갑니다.'
                    return 5
                }
            }
            # 회복 뒤 받은 파일은 아래 검증으로 **그대로 넘긴다** — 여기서 continue 하면 다음 회차가 그 파일을 지운다(검토 지적 2026-09-09).
        } finally {
            # 실패해서 빠져나가도 이 창의 설정을 원래대로 돌려놓는다.
            $ProgressPreference = $pref
        }
        # 다 받았는데 파일이 없다 = 백신이 그 자리에서 격리했을 때 나는 모양이다.
        # 이것을 크기 불일치로 적으면 망 문제로 오해된다.
        if (-not (Test-Path $dst)) {
            Say '[5/10] 받은 파일이 사라졌습니다 — 백신이 격리했을 수 있습니다.'
            Write-JCode 'J-AV-02' '받은 설치 파일이 사라졌습니다'
            Say-AntivirusHold (Redact $dst)
            Say '     백신 알림이 떴다면 그 화면의 이름, 대상 파일, 조치(차단·격리·삭제) 세 가지를 알려 주십시오.'
            continue
        }
        $got = (Get-Item $dst -ErrorAction SilentlyContinue).Length
        if ($got -ne $CysWinBytes) {
            $dlSec = [int][math]::Max(1, ((Get-Date) - $dlStart).TotalSeconds)
            $script:DlShort += ,@([long]$got, $dlSec)
            Write-Log ('dl short try=' + $try + ' got=' + $got + ' want=' + $CysWinBytes + ' sec=' + $dlSec)
            Say "[5/10] 크기가 맞지 않습니다 (받은 것 $got · 기대 $CysWinBytes). 다시 받습니다."
            continue
        }
        # 크기가 맞아도 지문을 본다 — 크기는 같은데 내용이 다른 파일이 「받았습니다」로 지나가면
        # 그 뒤의 모든 단계가 남의 파일 위에서 돈다. 지문 도구가 없으면 .NET 으로 잰다(러너에 없던 자리).
        $hash = Get-CysFileSha256 $dst
        if ($null -eq $hash) {
            Say '[5/10] 받은 파일의 지문을 잴 수 없습니다 — 확인 없이 설치하지 않습니다.'
            Write-JCode 'J-DL-03' '설치 파일 지문을 잴 수 없음'
            if (Test-Path $dst) { Remove-Item $dst -Force -ErrorAction SilentlyContinue }
            return 5
        }
        if ($hash -eq $CysWinSha256) { [void](Clear-WebMark $dst 'cys setup'); Say "[5/10] 받았습니다 (원 = oogisoogi/cys-ro v$CysVersion · 크기·지문 확인 완료)."; return 0 }
        Say "[5/10] 지문이 맞지 않습니다 (받은 것 $($hash.Substring(0,12))… · 기대 $($CysWinSha256.Substring(0,12))…). 이 파일은 쓰지 않습니다."
        Write-JCode 'J-DL-04' '설치 파일 지문 불일치'
        if (Test-Path $dst) { Remove-Item $dst -Force -ErrorAction SilentlyContinue }
        return 5
    }
    # 두 번 다 실패했으면 반쯤 받은 파일을 남기지 않는다 — 다음 실행이 그것을 온전한 것으로 볼 수 있다.
    if (Test-Path $dst) { Remove-Item $dst -Force -ErrorAction SilentlyContinue }
    Say '[5/10] 설치 파일을 온전히 받지 못했습니다.'
    # installer-0343(도움 MGHSX9GL 10-09 · J-UNK-00 오진): 두 번 다 「크기가 모자란 채」 끝났으면 받다 끊긴 것이다 —
    #   그 기기는 초당 약 20KB 로 43분·57분을 꾸준히 받다가 50·70 MiB 에서 끊겼다. 코드 없이 끝나 「분류 못 함」이 됐다.
    #   ⇒ 받은 양·걸린 시간·초당 속도를 사실로 적고 J-DL-08(느리거나 끊기는 인터넷)로 보낸다.
    if (@($script:DlShort).Count -ge 2) {
        $facts = @($script:DlShort | ForEach-Object {
            $kbs = [int][math]::Round(($_[0] / 1000) / $_[1])
            ('받은 것 약 ' + [int][math]::Round($_[0] / 1000000) + 'MB / ' + $dlMB + 'MB · 걸린 시간 ' + [int][math]::Floor($_[1] / 60) + '분 ' + ($_[1] % 60) + '초 · 초당 약 ' + $kbs + 'KB')
        })
        Write-Log ('J-DL-08 by: short-twice ' + ($facts -join ' | '))
        foreach ($f in $facts) { Say ('     ' + $f) }
        Add-ReportLines (@('', '## [5/10] 설치 파일 받기 — 두 번 다 끝까지 받지 못함') + @($facts | ForEach-Object { '- ' + $_ }))
        Write-JCode 'J-DL-08' '설치 파일을 끝까지 받지 못했습니다(인터넷이 느리거나 중간에 끊김)'
        Set-NextStepRerun '인터넷이 잘 되는 곳(공유기 가까이 · 다른 와이파이 · 휴대폰 핫스팟)에서 아래 「다시 하시는 법」대로 다시 실행해 주십시오. 화면 오른쪽 아래에 백신 창이 떠 있으면 그 창의 안내대로 진행을 허용해 주십시오.'
        $script:ShowRerun = $true
        return 5
    }
    Say "     공식 페이지에서 직접 받으실 수 있습니다: $CysSiteUrl"
    Say "     받을 파일 이름 = $CysWinFile"
    return 5
}

# ── 하는 일 6 — cys 설치 ──────────────────────────────────────────
# 완료 판정은 설치기의 종료 코드가 아니라 [7]이 성립하는가로 한다.
# 조용히 설치하는 방법은 설치기 종류에 따라 다르고 아직 확인되지 않았다 — 후보를 차례로 시도하고,
# 모두 실패하면 설치 창을 띄워 사람이 진행하게 한다.
function Step-InstallCys {
    # 🔴v0.3.18 — 「몸통이 있다」만 보고 건너뛰지 않는다. 판본을 견줘 다르면 조용한 설치(/S)로 덮어 깐다(2026-09-15 · 재설치가 옛 판을 남긴 결함).
    #   ⚠판본을 못 읽으면 있는 것을 그대로 쓴다(앞 판과 같은 동작) — 모르는 채 덮어 깔다 멀쩡한 설치를 흔들지 않는다.
    #   ★0.3.38(윈 결함 묶음 ⓐ): 새 판이 안 들어가면 **실패로 끝낸다**(rc 6 · 원격 해결). 앞 판은 「쓰시던 판으로 이어 간다」였는데,
    #     옛 판으로 이어 가면 핀 판 팩과 앱 판이 어긋나는 조합이 생기고(09-30 노트북 = 옛 0.14.29 로 함대 · 창 0) 서버엔 성공으로 남았다.
    #   ★설치 창(마법사)을 사람에게 띄우지 않는다 — 창이 뜨면 사람 손이다(09-30 윈 실기). 설치 자리는 /D 로 우리가 정한다.
    $upgradeFrom = ''
    $refresh = ''   # v0.3.18 — 같은 판번을 핀 파일로 덮어 까는 까닭(Get-CysContentState 값) · 빈 글자 = 해당 없음
    $b0 = Test-CysBody
    if (@($b0.Skipped).Count -gt 0) { Write-Log ('cys uninstall entries skipped: ' + (@($b0.Skipped) -join ' ; ') + ' · chosen: ' + $(if ($b0.Chosen) { $b0.Chosen } else { '(none)' }) + ' · body=' + (Redact $b0.Path)) }
    if ($b0.Body) {
        $have0 = Get-CysInstalledVersion $b0
        if ($have0 -eq $CysVersion) {
            $cs0 = Get-CysContentState $b0
            # 0.3.38(ⓑ): 지문이 맞아도 프로그램 파일 셋이 다 있어야 건너뛴다 — 백신이 창 파일만 격리한 기기가 같은 자리에서 영영 막히지 않게.
            if ($cs0 -eq 'match') {
                $gone = @(@('cys.exe', 'cysd.exe', 'cys-app.exe') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $b0.Path $_)) })
                if ($gone.Count -eq 0) {
                    $script:CysBodyDir = [string]$b0.Path; [void](Clear-CysStaleInstallMemory $script:CysBodyDir); Say "[6/10] cysr 이 이미 설치돼 있습니다 (v$have0 · 지문 확인) — 건너뜁니다."
                    # 1.1.8 U5: 받아 둔 이번 판 설치기가 지문 그대로 남아 있으면 롤백 자산을 챙긴다(이미 있으면 cys 가 그대로 둔다 · 멱등)
                    #   2판(교차 검토 7): 자산이 없으면 [5/10] 이 같은 판이어도 설치기를 받아 둔다 ⇒ 이 줄이 설치 재실행 때마다 다시 챙긴다(영구 hold 0)
                    $kept = Join-Path $DlDir $CysWinFile
                    if ((Test-Path -LiteralPath $kept) -and ((Get-CysFileSha256 $kept) -eq $CysWinSha256)) { [void](Save-CysRollbackAssets $script:CysBodyDir $kept) }
                    return 0
                }
                $cs0 = 'missing:' + ($gone -join ',')
            }
            $refresh = $cs0
            $upgradeFrom = $have0
            Write-Log ('cys refresh same version ' + $have0 + ' (' + $cs0 + ')')
        }
        if (-not $have0) { $script:CysBodyDir = [string]$b0.Path; [void](Clear-CysStaleInstallMemory $script:CysBodyDir); Say '[6/10] cysr 이 이미 설치돼 있습니다 — 판본을 읽지 못해 있는 것을 그대로 씁니다.'; Write-Log 'cys installed version unknown - keep'; return 0 }
        if (-not $refresh) {
            $upgradeFrom = $have0
            Write-Log ('cys upgrade ' + $have0 + ' -> ' + $CysVersion)
        }
    }
    if ($Mode -eq 'dry') { Say '[6/10] (dry-run) 설치기를 실행하지 않았습니다.'; return 0 }
    $dst = Join-Path $DlDir $CysWinFile
    if (-not (Test-Path $dst)) { Say '[6/10] 설치 파일이 없습니다.'; return 6 }

    # 지난 설치가 끝까지 못 간 컴퓨터에서는, 설치 목록에만 항목이 남아 있고 지우는 프로그램이 없다.
    # 그 상태로 설치를 시작하면 설치기가 「먼저 지우겠다」로 갔다가 지울 것을 못 찾아 그 자리에서 멈춘다.
    # 그래서 실체가 없을 때에 한해, 남은 항목을 백업해 두고 지운 뒤 새로 설치한다.
    # 지우는 것은 이 항목 하나뿐이고, 사용자 데이터 파일은 건드리지 않는다.
    if ($script:CysBodyMissing) {
        $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\cys'
        if (Test-Path $key) {
            $bk = Join-Path $JarvisHome 'backup'
            New-Item -ItemType Directory -Force -Path $bk | Out-Null
            $bkFile = Join-Path $bk 'uninstall-entry.reg'
            # 지난 실행의 백업이 남아 있으면 이번 백업이 실패해도 있는 것으로 보인다 — 먼저 치운다.
            if (Test-Path $bkFile) { Remove-Item $bkFile -Force -ErrorAction SilentlyContinue }
            & reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\cys' $bkFile /y | Out-Null
            # 되돌릴 파일이 실제로 만들어졌을 때에만 지운다. 백업이 없으면 손대지 않는다.
            if (Test-Path $bkFile) {
                Remove-Item $key -Recurse -Force -ErrorAction SilentlyContinue
                # 🔴정상 진행 갈래다 — Write-JCode 를 부르지 않는다(review-fix-jarvis-1115 · c0-data-6). 그것은 이번 실행의 코드($script:JCode)를
                #   채우고 실패 이벤트·실패 증거를 보내므로, 뒤 단계가 코드 없이 막히면 J-UNK-00 대신 J-RM-01 이 보고·기록되고
                #   성공으로 끝나도 끝맺음에 「진단 코드: J-RM-01」이 찍혔다. 화면 두 줄·기록 한 줄은 그대로 남긴다(찾아보기 주소 포함).
                Say ("     진단 코드: J-RM-01 — 지난 설치의 자국이 남아 있어 정리했습니다")
                Say ("     이 코드로 찾아보실 수 있습니다: " + $HelpCodeUrl + 'J-RM-01')
                Write-Log 'jcode-note J-RM-01 지난 설치의 자국이 남아 있어 정리했습니다 (정상 진행 · 실패 코드 아님)'
            Say '[6/10] 지난 설치의 목록 항목만 정리했습니다 (프로그램 실체가 없어 설치가 멈추는 것을 막기 위해서입니다).'
                Say "     되돌리려면 이 파일을 두 번 누르십시오: $(Redact $bkFile)"
                Write-Log "removed stale uninstall entry · backup=$(Redact $bkFile)"
            } else {
                Say '[6/10] 지난 설치의 목록 항목을 백업하지 못해 그대로 두었습니다.'
                Say '     설치가 「먼저 지우겠다」에서 멈추면 그 화면을 알려 주십시오.'
            }
        }
    }

    Human 'OS' '설치 파일 실행 확인 — 처음 보는 프로그램이라 경고 창이 뜰 수 있습니다'
    if ($refresh -like 'missing:*') { Say ("[6/10] 프로그램 파일 일부" + $(if ($refresh -like '*cys-app.exe*') { '(창을 여는 파일)' } else { '' }) + "가 없어 다시 설치합니다.") }
    elseif ($refresh) { Say "[6/10] 같은 판(v$CysVersion)을 이번 판 파일로 덮어 설치합니다 (깔린 파일이 이번 판과 같다고 확인되지 않았습니다)." } elseif ($upgradeFrom) { Say "[6/10] cysr 을 v$upgradeFrom 에서 v$CysVersion 으로 덮어 설치합니다." } else { Say '[6/10] cysr 을 설치합니다.' }
    Say '     파랗게 「Windows에서 PC를 보호했습니다」 창이 나타나면 [추가 정보] → [실행] 을 눌러 주십시오.'
    Say '     이 창은 서명되지 않은 프로그램에 뜨는 것이며 공식 안내에도 적혀 있습니다.'
    # 안내는 설치기를 띄우기 「전에」 해야 한다 — 백신이 이 창을 종료시키면 뒤에 적은 말은 나오지 못한다.
    Say '     백신이 막았다고 하면 그 화면을 사진으로 남겨 주십시오 — 이름, 대상 파일, 조치(차단·격리·종료) 세 가지가 보이게.'
    Say '     허용을 누를지는 쓰시는 분의 판단입니다. 저희가 대신 예외로 등록하지 않습니다.'
    Say '     이 창이 갑자기 닫히더라도, 끝에 인쇄되는 「다시 하시는 법」의 명령을 다시 붙여넣으시면 이어서 진행됩니다.'
    # ⛔우회하지 않는다 — 이 아래 어디에도 백신을 피하는 장치를 넣지 마라.
    #   금지 3종 = 검사 우회(AMSI) · 명령 숨기기(난독화·인코딩된 명령) · 우리가 대신 백신 예외 등록.
    #   그것들이 바로 백신이 찾는 행위이고, 그렇게 만든 설치기는 남의 컴퓨터에 둘 수 없다.
    #   우리가 하는 일은 하나다 — 막혔다는 것을 사람이 알아볼 수 있게 적어 두는 것.
    # 이 설치기는 NSIS 로 만들어졌다. 조용한 설치 = /S · 설치 자리 = /D(마지막 인자 · 따옴표 없이 — NSIS 규칙).
    #   ⚠인자는 **한 문자열**로 넘긴다 — 배열로 넘기면 PowerShell 판에 따라 공백 든 원소를 따옴표로 감싸 NSIS 가 /D 를 무시한다.
    #   (0.3.38 · 윈 결함 묶음 ⓒ) 설치 창 폴백은 없다 — 조용한 설치가 안 되면 실패(ⓐ)로 끝나고 원격 해결이 받는다.
    $dir = Get-CysInstallTarget
    Write-Log ('cys install target (/D) = ' + (Redact $dir))
    $p = $null
    $done = $false
    try {
        # -Wait 를 쓰지 않는다: 한도 없이 기다리면 경고 창 하나에 영원히 서 있게 된다.
        # 1.1.8 U5: 잠금을 쥐었으면 /CYSTXN=<토큰> + 설치기에만 env CYS_UPDATE_TXN(Invoke-WithCysTxnEnv · ⓪-a 가 둘 다 대조) · /D 는 여전히 마지막
        $p = Invoke-WithCysTxnEnv { Start-Process -FilePath $dst -ArgumentList (Get-CysSetupArgs $dir) -PassThru -ErrorAction Stop }
        # v0.3.18 텔레메트리 ① — 기다리는 동안 60초마다 「대기」 표지만 보낸다(글·화면은 싣지 않는다 · fail-open).
        $waitedMs = 0; $exited = $false
        while ($waitedMs -lt $InstallWaitMs) {
            $chunk = [Math]::Min(60000, $InstallWaitMs - $waitedMs)
            if ($p.WaitForExit($chunk)) { $exited = $true; break }
            $waitedMs += $chunk
            Send-Progress '6/10' 'wait' ([int]($waitedMs / 1000)) $null $null
            if ($waitedMs -ge 180000) { Send-EvidenceOnce 'stall' }   # 대기 3분 이상 = 정체 증거
        }
        if (-not $exited) { Write-Log ('cys installer still running after ' + [int]($InstallWaitMs / 1000) + 's') }
        else { [void]$p.WaitForExit() }   # 5.1 은 갓 끝난 프로세스의 ExitCode 를 늦게 채운다 — 한 번 더 불러 채운 뒤 읽는다(같은 판 덮어 깔기 판정이 이 값을 쓴다)
        # 설치기가 끝나도 파일이 자리를 잡기까지 잠깐 걸릴 수 있다 — 1초마다 60번(상한 60초).
        #   끝 확인(0.3.38 ⓑ) = /D 자리에 프로그램 파일 셋 + cys.exe 파일 판 = 이번 판. 설치 목록·종료 코드의 말은 믿지 않는다
        #   (09-30 노트북: 설치 목록은 없는 폴더를 가리키며 1.1.6 이라 했다).
        #   같은 판 덮어 깔기는 설치 전 파일이 이미 조건을 만족한다 ⇒ 설치기가 스스로 끝나고 성공(0)을 답했을 때만 마친 것이다.
        for ($i = 0; $i -lt 60; $i++) {
            if ((Test-CysDirHasBins $dir) -and ((Get-VersionNumber (Get-CysExeVersion (Join-Path $dir 'cys.exe'))) -eq $CysVersion) -and
                ((-not $refresh) -or ($p.HasExited -and $p.ExitCode -eq 0))) { $done = $true; break }
            if ($refresh -and $p.HasExited -and ($p.ExitCode -ne 0)) { break }   # 같은 판은 파일로 가를 수 없다 — 설치기가 실패를 답했으면 거기서 끝 · 성공(0)이면 파일이 자리 잡기를 상한까지 기다린다
            Start-Sleep -Seconds 1
        }
    } catch {
        Write-Log ('cys installer start failed: ' + $_.Exception.Message)
    }
    if ($done) {
        [void](Save-CysPinStamp ([pscustomobject]@{ Path = $dir; Cli = (Join-Path $dir 'cys.exe') }))
        $script:CysBodyDir = [string]$dir
        [void](Clear-CysStaleInstallMemory $dir)   # 옛 이름 설치 자리 기억이 쓸 수 없는 자리를 가리키면 지운다(\cysr 는 그대로)
        Say '[6/10] 설치를 마쳤습니다.'
        [void](Save-CysRollbackAssets $dir $dst)   # 1.1.8 U5 — 자동 갱신의 롤백 자산(installers\<판>\ · 설계 3-7절 ②)
        return 0
    }
    # 2판(교차 검토 1): 설치기가 ⓪-a 로 위임을 거부했으면(exit 6) 문구 1줄 + 끝(무잠금 재실행 0)
    if ($script:CysTxnToken -and $p -and $p.HasExited -and $p.ExitCode -eq 6) { Stop-CysTxnRefused '설치기' }
    # 실패 — 사람에게는 한 문장만(관측한 것만) · 다음에 할 일은 끝맺음의 원격 해결 하나(다시 하시는 법 깃발을 세우지 않는다).
    $rcShown = if ($p -and $p.HasExited) { [string]$p.ExitCode } else { '끝나지 않음' }
    Write-Log ('cys install not confirmed: target=' + (Redact $dir) + ' exit=' + $rcShown + ' from=' + $upgradeFrom)
    Say ("[6/10] 새 $CysDisplayName 프로그램을 넣지 못했습니다.")
    # 「그대로 남아 있습니다」 = 옛 cys.exe 가 있고 그 판이 설치 전에 읽은 판 그대로일 때만(새 파일로 반쯤 바뀐 자리를 「남았다」고 말하지 않는다)
    #   같은 판 덮어 깔기(refresh)에서는 말하지 않는다 — 같은 판번은 내용이 그대로라는 증거가 아니다(같은 판번 · 다른 내용을 덮는 길이 바로 refresh).
    $oldLeft = $b0.Body -and (-not $refresh) -and (Test-Path -LiteralPath $b0.Cli) -and $upgradeFrom -and ((Get-VersionNumber (Get-CysExeVersion $b0.Cli)) -eq (Get-VersionNumber $upgradeFrom))
    #   말하는 것은 확인한 것 하나 — 그 자리의 cys.exe 와 그 판(다른 파일의 보존은 확인하지 않았으므로 말하지 않는다).
    if ($oldLeft) { Say ('     쓰시던 cysr(v' + $upgradeFrom + ')의 명령 파일(cys.exe)은 그대로 있습니다.') }
    # 설치기가 남긴 기록(어느 파일을 왜 못 바꿨는지) — 이번 설치 자리에서 읽는다(기록에만 · 화면은 한 문장).
    $note = Join-Path $dir 'cys-install-failure.txt'
    if (Test-Path -LiteralPath $note) {
        foreach ($ln in (Get-Content -LiteralPath $note -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -First 12)) { Write-Log ('install-failure: ' + $ln) }
    }
    Write-JCode 'J-CYS-01' '새 프로그램이 설치되지 않았습니다'
    return 6
}

# ── 하는 일 7 — cys 가 실제로 쓸 수 있는가 ────────────────────────
# 설치 목록(등록)만 보고 판정하지 않는다. 프로그램 실체와 버전 응답 두 가지를 본다.
# [7/10] 화면에 보일 버전 숫자(0.3.37 · 맥 version_number 짝) — cys --version 첫 줄·파일 판본에서 첫 x.y.z 만 · 없으면 빈 값.
#   ★이름(cys·cysr)을 화면에 싣지 않는다 — 1.1.7 부터 첫 줄이 「cysr 1.1.7」 이라 「cys 가 답합니다: cysr 1.1.7」 로 섞였다.
function Get-VersionNumber([string]$VersionLine) {
    if ($VersionLine -match '([0-9]+\.[0-9]+\.[0-9]+)') { return $Matches[1] }
    return ''
}
function Step-VerifyCys {
    # 🔴맥에서 먼저 잡힌 것을 윈도우에도 같게 고친다(두 OS 동등). 이 단에만 dry 분기가 없어서,
    #   cys 가 없는 **깨끗한 기계**의 미리보기가 여기서 rc 7 로 끊기고 사슬이 break 되어
    #   `[8/10]` 이 호출조차 안 됐다(화면이 7 다음 9 로 건너뛴다). cys 가 이미 깔린 기계에서는
    #   안 드러나는 형태다 — 그래서 여태 아무도 못 봤다.
    if ($Mode -eq 'dry') { Say '[7/10] (dry-run) cysr 을 확인하지 않았습니다.'; return 0 }
    $b = Test-CysBody
    # [6/10] 이 이번 실행에서 본체 폴더를 확정했으면 그 폴더를 본다 — 설치 목록이 먼저 가리키는 다른 폴더(옛 cys.exe 만 남은 자리)를 부르지 않는다.
    if ($script:CysBodyDir -and (Test-Path -LiteralPath (Join-Path $script:CysBodyDir 'cys.exe')) -and
        (([string]$b.Path).TrimEnd('\', '/') -ine ([string]$script:CysBodyDir).TrimEnd('\', '/'))) {
        Write-Log ('verify: body dir from [6/10] = ' + (Redact $script:CysBodyDir) + ' (list pointed at ' + (Redact $b.Path) + ')')
        $b = [pscustomobject]@{ Reg = $b.Reg; Body = $true; Path = [string]$script:CysBodyDir; Cli = (Join-Path $script:CysBodyDir 'cys.exe') }
    }
    if (-not $b.Body) { Say '[7/10] cysr 프로그램을 찾지 못했습니다.'; return 7 }
    Say "[7/10] cysr 프로그램을 찾았습니다: $(Redact $b.Path)"
    # 명령이 이 창의 경로 목록에 없을 수 있다 — 새 프로세스로 다시 본다
    # 지금 창에만 있던 경로가 사라지지 않도록 덮어쓰지 않고 덧붙인다.
    # (앞 단계에서 클로드를 설치하며 이 창에만 잡아 둔 경로가 있을 수 있다.)
    $env:Path = $env:Path + ';' +
                [Environment]::GetEnvironmentVariable('Path','Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path','User')
    # 설치기는 실행 경로 목록(PATH)에 등록하지 않는다 ⇒ 전체 경로로 부르는 것이 정본이고,
    # 이름만으로 부르는 것은 덤이다. 순서를 반대로 두면 새 창을 열기 전까지 못 찾는다.
    $ver = ''
    if ($b.Cli) { try { $ver = (Invoke-CysProbe $b.Cli @('--version') | Select-Object -First 1) } catch { } }
    if ($ver) { $script:CysCli = $b.Cli }
    if (-not $ver) {
        try { $ver = (& cys --version 2>$null | Select-Object -First 1) } catch { }
        if ($ver) { $script:CysCli = 'cys' }
    }
    # 명령이 답하지 않으면 실행 파일 자신이 지닌 판본 정보를 읽는다(크기나 날짜로 판정하지 않는다).
    if (-not $ver -and $b.Cli -and (Test-Path $b.Cli)) {
        try { $ver = (Get-Item $b.Cli).VersionInfo.ProductVersion } catch { }
        if ($ver) { $script:CysCli = $b.Cli; Say '     (명령이 아직 답하지 않아 파일에 적힌 판본을 읽었습니다.)' }
    }
    if ($ver) {
        $vn = Get-VersionNumber ([string]$ver)
        # 0.3.38(윈 결함 묶음 ⓐ의 두 번째 그물): 답한 판이 이번 판보다 낮으면 「준비되었습니다」가 아니다 — 새 판이 안 들어간 것이다.
        $low = $false
        if ($vn) { try { $low = ([version]$vn -lt [version]$CysVersion) } catch { $low = $false } }
        if ($low) {
            Write-Log ('cys answered older version ' + $vn + ' < ' + $CysVersion)
            Say ("[7/10] 새 $CysDisplayName 프로그램을 넣지 못했습니다 (지금 버전 $vn).")
            Write-JCode 'J-CYS-01' '새 프로그램이 설치되지 않았습니다'
            return 7
        }
        if ($vn) { Say "[7/10] 프로그램이 준비되었습니다 (버전 $vn)" } else { Say '[7/10] 프로그램이 준비되었습니다' }; Say "     부르는 길: $(Redact $script:CysCli)"
        # 🔴v0.3.18 — 새 창의 자비스가 이름만으로 cys 를 부를 수 있게 사용자 PATH 에 cys 자리를 넣는다(Seed-CysPath 머리 주석).
        if ($b.Cli -and ((Split-Path $b.Cli -Leaf) -ieq 'cys.exe')) { [void](Seed-CysPath (Split-Path $b.Cli -Parent)) }
        return 0
    }
    Say '[7/10] 프로그램은 있는데 아직 명령으로 부를 수 없습니다. PowerShell 창을 새로 열고 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
    $script:ShowRerun = $true
    return 7
}

# ── 하는 일 8 — 이 계정에 자리 잡기 ───────────────────────────────
# 관리자 권한을 쓰지 않는다. 마지막 판정은 자가진단이 전부 통과하는가로 한다.
$DaemonPingCapSec = 20    # 데몬 응답을 기다리는 상한(초) — 종전 2초×10회와 같다
$DaemonPingGapMs  = 500   # 다시 묻기 전 간격 — 뜬 것을 보면 곧바로 넘어간다(installer-speed-pin-0320)
$script:DoctorText = $null   # [8/10] 자가진단 출력 — 뒤의 보고 갱신(2단)이 같은 명령을 다시 부르지 않고 이것을 쓴다
# ── 데몬 선확인 · rotate 생략 판정 (v0.3.30 · 맥 cys_pong·daemon_pid_of·rotate_plan 짝) ──
$DaemonProbeCapMs = 5000          # 선확인 ping·identify 한 번의 상한 — 상한 있는 단계 안에 상한 없는 호출을 두지 않는다
$script:DaemonPidBefore = $null
$script:DaemonPidAfter  = $null
$script:RotatePlan      = 'run:unset'   # [8/10] 이 판정을 못 남겼으면(dry 등) 종전대로 rotate 를 부른다
function Test-CysPong([string]$Cli) {
    return ([string](Invoke-CysCapped $Cli 'ping' $DaemonProbeCapMs) -match 'pong')
}
function Get-CysDaemonPid([string]$Cli) {
    # cys identify(JSON)의 daemon_pid — cys 1.1.2 rotate 가 옛 데몬을 찾는 것과 같은 값 · 못 읽으면 $null
    $m = [regex]::Match([string](Invoke-CysCapped $Cli 'identify' $DaemonProbeCapMs), '"daemon_pid"\s*:\s*(\d+)')
    if ($m.Success) { return [int64]$m.Groups[1].Value }
    return $null
}
function Get-RotatePlan($PrePong, $PrePid, $PostPid) {
    # 순수 — 돌려주는 것 = 「run|skip」:「까닭」 한 낱말(기록용).
    #   skip:fresh = [8/10] 앞에 데몬이 없었다 → 이번에 뜬 데몬이 곧 새 판이다(지난 편성은 그 데몬이 켜지며 되살린다)
    #   skip:pid   = 앞뒤 pid 가 다르다 → [8/10] 에서 이미 재기동됐다(09-21 18:18 실기의 모양)
    #   run:same   = 같은 옛 데몬이 그대로 돈다 → 새 판으로 바꾸려면 rotate 가 필요하다
    #   run:unknown = pid 를 못 읽었다 → 모르는 채 건너뛰지 않는다(종전대로 rotate)
    if (-not $PrePong) { return 'skip:fresh' }
    if ($null -eq $PrePid -or $null -eq $PostPid) { return 'run:unknown' }
    if ([int64]$PrePid -ne [int64]$PostPid) { return 'skip:pid' }
    return 'run:same'
}
function Step-PrepareAccount {
    if ($Mode -eq 'dry') { Say '[8/10] (dry-run) 계정 준비를 하지 않았습니다.'; return 0 }
    $cli = if ($script:CysCli) { $script:CysCli } else { 'cys' }
    Say '[8/10] 이 계정에 자리를 잡습니다.'
    # (installer-speed-pin-0320) 이 단계 안에서 무엇이 오래 걸리는지 기록에 초 단위로 남긴다(실기 비교용 · 화면에는 안 나간다).
    $prepSw = [System.Diagnostics.Stopwatch]::StartNew()
    Invoke-CysTxnLogged 'init-pack' $cli @('init-pack') | Out-Null   # 1.1.8 U5: 잠금을 쥐었으면 --txn 위임
    Write-Log ('timing 8/10 init-pack t=' + [int]$prepSw.Elapsed.TotalSeconds + 's')
    # 🔴2026-09-15 개정(윈 2차 재설치 실기) — 사전 설정·로그인 이어 두기를 **cys 를 켜기 전에** 한다.
    #   cys 가 켜지는 순간 지난 편성 기록이 있으면 동료 좌석이 곧바로 뜬다. 그 좌석들이 읽는 자리가 전용 자리(~\.cys\claude)인데,
    #   앞 판은 켠 **뒤에** 심었다 ⇒ 셋 다 첫 실행 질문(테마 고르기)·로그인 방법 고르기 앞에 섰다. 떠 있는 좌석은 뒤에 심은 것을 다시 읽지 않는다.
    #   전용 자리는 바로 위 init-pack 이 만든다. 시드는 자가진단 결과와 관계가 없다(2026-09-10 개정) — 갈림길보다 앞이기만 하면 된다.
    Set-AllProfiles | Out-Null
    Copy-LoginToIsolated | Out-Null
    # 🔴v0.3.30(09-21 18:18 윈 재실행 실기 · 맥 0.3.29 선확인 짝): 데몬이 이미 답하는데 등록을 다시 부르면
    #   작업 덮어쓰기 뒤 데몬 pid 가 바뀌었다(14888→22660 【관측】 · 끊긴 기전은 schtasks /Create /F 로 【추정】) —
    #   앱이 자리를 되살렸고 [9/10] 은 그 위에서 rotate 를 또 불러 360초를 다 썼다.
    #   ⇒ 먼저 묻는다(CYS_NO_AUTOSTART — 묻는 것이 데몬을 띄우지 않게). 답하고 등록도 우리 작업(yes)이면 등록을 건너뛴다.
    #   답하는데 등록이 없거나 다르면 등록만 한다(덮어쓸 실행 중 작업이 없다 · 옛 데몬을 멈추는 명령은 부르지 않는다).
    #   전후 데몬 pid 를 남긴다 — [9/10] 이 「이미 새 데몬인가」를 이것으로 가른다(Get-RotatePlan).
    $prePong = Test-CysPong $cli
    $script:DaemonPidBefore = if ($prePong) { Get-CysDaemonPid $cli } else { $null }
    $preState = if ($prePong) { Get-CysAutoStartState $cli } else { '' }
    Write-Log ('daemon precheck pong=' + $prePong + ' pid=' + $script:DaemonPidBefore + ' task=' + $preState)
    if ($prePong -and $preState -eq 'yes') {
        # v0.3.32(C1 · 09-21 22:2x 윈 실기 사진): 앞 판은 여기서 「그대로 둡니다」를 말하고
        #   아래 「등록 여부는 따로 말한다」가 「자동 시작 등록됨」을 한 줄 더 찍어 두 줄이 서로 다른 말처럼 읽혔다.
        #   ⇒ 이 갈래는 이 한 줄로 끝낸다(아래 따로 말하는 줄은 건너뛴 갈래에서 찍지 않는다).
        Say '     cysr 이 이미 돌고 있고 자동 시작도 등록돼 있어(작업 이름 cysd) 그대로 둡니다.'
        Write-Log 'daemon install skipped: already running and scheduled task cysd = yes (reinstall)'
        $daemonRc = 'skipped'
    } else {
        $daemonRc = Invoke-WithCysTxnEnv { Invoke-Logged 'daemon install' $cli @('daemon', 'install') }
    }
    # ★등록됐는지는 **작업을 직접 보고** 정한다(위 Test-CysAutoStart 의 까닭). 팩이 찍은 줄도,
    #   우리 추정도 아니다. 이 값 하나로 아래 문구가 갈린다 — 그래야 두 줄이 서로 모순되지 않는다.
    $script:AutoStartState = if ($daemonRc -eq 'skipped') { $preState } else { Get-CysAutoStartState $cli }
    Write-Log ("daemon install rc=$daemonRc · scheduled task cysd = " + $script:AutoStartState)
    Write-Log ('timing 8/10 daemon-install t=' + [int]$prepSw.Elapsed.TotalSeconds + 's')
    # 한 번 응답을 받았으면 그것으로 판정한다. 다시 물으면 그 순간의 흔들림으로 성공이 실패가 된다.
    #   (installer-speed-pin-0320) 0.5초 간격 · 상한은 시계로 20초 그대로(종전 2초×10회) — 뜬 것을 보면 곧바로 넘어간다.
    $alive = $false
    $pingSw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        $pong = Invoke-WithCysTxnEnv { (& $cli ping 2>&1) -join ' ' }
        if ($pong -match 'pong') { $alive = $true; break }
        if ($pingSw.Elapsed.TotalSeconds -ge $DaemonPingCapSec) { break }
        Start-Sleep -Milliseconds $DaemonPingGapMs
    }
    Write-Log ('timing 8/10 ping alive=' + $alive + ' t=' + [int]$prepSw.Elapsed.TotalSeconds + 's')
    if (-not $alive) {
        # 자동으로 켜지게 등록하는 데 실패했을 수 있다(그 등록은 더 높은 권한을 요구하기도 한다).
        # 우리는 권한을 올리지 않는다. 대신 프로그램을 이번 한 번만 직접 켜서 쓸 수 있게 한다.
        # 프로그램 본체를 켜면 그것이 뒤에서 도는 부분까지 함께 켠다(실측). 그래서 본체를 먼저 고른다.
        $cysHome = Split-Path $cli -Parent
        $sideCar = Join-Path $cysHome 'cys-app.exe'
        if (-not (Test-Path $sideCar)) { $sideCar = Join-Path $cysHome 'cysd.exe' }
        if (Test-Path $sideCar) {
            # ⚠「등록이 안 됐다」와 「등록은 됐는데 지금 안 답한다」는 다른 일이다. 갈라 말한다(6차 검토).
            if ($script:AutoStartState -eq 'yes') {
                Say '[8/10] 자동 시작은 등록됐는데(작업 이름 cysd) 아직 답이 없습니다. 이번에는 프로그램을 직접 열어 보겠습니다.'
            } else {
                Say '[8/10] 이번에는 프로그램을 직접 열어 보겠습니다.'
                Say ('     ' + (Get-AutoStartWords $script:AutoStartState))
            }
            try { Invoke-WithoutCysTxnEnv { Start-Process -FilePath $sideCar | Out-Null } } catch { Say "       직접 열지 못했습니다: $($_.Exception.Message)" }   # 1.1.8 U5: 오래 사는 자식 = 토큰 env 0
            $pingSw = [System.Diagnostics.Stopwatch]::StartNew()
            while ($true) {
                $pong = Invoke-WithCysTxnEnv { (& $cli ping 2>&1) -join ' ' }
                if ($pong -match 'pong') { $alive = $true; break }
                if ($pingSw.Elapsed.TotalSeconds -ge $DaemonPingCapSec) { break }
                Start-Sleep -Milliseconds $DaemonPingGapMs
            }
            if ($alive) {
                $script:DaemonTemporary = $true
                Say '[8/10] 켜졌습니다.'
                # ⛔까닭을 「윈도우 설정이 막았다」로 **단정하지 않는다** — 우리는 그것을 잰 적이 없다.
                #   앞 판은 단정했고, 같은 날 팩은 「등록 완료」를 찍고 있었다(2026-09-10 실기).
                Say ('     ' + (Get-AutoStartWords $script:AutoStartState))
                if ($script:AutoStartState -ne 'yes') {
                    Say '     다음에 컴퓨터를 켜시면 cysr 을 한 번 열어 주시면 됩니다. 그러면 그때부터 다시 돕니다.'
                }
                Write-Log ('daemon started by launching the app (scheduled task cysd = ' + $script:AutoStartState + ')')
            }
        }
    }
    # ★답이 왔든 안 왔든 **등록 여부는 따로 말한다** — 이 둘을 한 줄에 뭉치면 다시 모순이 생긴다(6차 검토).
    if ($alive -and -not $script:DaemonTemporary -and $daemonRc -ne 'skipped') {
        Say ('     ' + (Get-AutoStartWords $script:AutoStartState))
    }
    if (-not $alive) {
        Say '[8/10] 준비는 됐는데 아직 응답이 없습니다.'
        # 어느 층에서 멈췄는지 알려 주는 값이 따로 있다 — 추측하지 말고 그것을 그대로 보인다.
        #   등록됐는가 / 올라왔는가 / 창구가 살아 있는가, 셋이 갈라져 나온다.
        Invoke-WithCysTxnEnv { Invoke-Logged 'daemon status' $cli @('daemon', 'status') } | Out-Null
        # 함께 있어야 할 짝 파일이 실제로 있는지도 본다(다른 운영체제에서 이것이 없어 실패한 전례가 있다).
        $sideCar = Join-Path (Split-Path $cli -Parent) 'cysd.exe'
        Say "       짝 파일 있음 = $(Test-Path $sideCar) ($(Redact $sideCar))"
        # installer-0343(도움 3A45EF4G 외 4건 · J-UNK-00 오진): 이 갈래는 코드 없이 끝나 「분류 못 함」이 됐다 — 이름을 붙인다.
        Write-Log ('J-APP-02 by: daemon-no-answer task=' + $script:AutoStartState + ' sidecar=' + (Test-Path $sideCar))
        Write-JCode 'J-APP-02' '자비스 바탕 프로그램이 준비됐는데 답하지 않습니다'
        Set-NextStepRerun '컴퓨터를 한 번 다시 시작하신 뒤, 아래 「다시 하시는 법」대로 다시 실행해 주십시오. 끝난 단계는 건너뛰고 이어서 갑니다. 그래도 같으면 위 세 줄을 알려 주십시오.'
        $script:ShowRerun = $true
        return 8
    }
    # v0.3.30: 이 단계가 끝난 지금의 데몬 pid 와 대조해 [9/10] 의 rotate 를 부를지 정한다(Get-RotatePlan 머리 주석).
    $script:DaemonPidAfter = Get-CysDaemonPid $cli
    $script:RotatePlan = Get-RotatePlan $prePong $script:DaemonPidBefore $script:DaemonPidAfter
    Write-Log ('daemon pid before=' + $script:DaemonPidBefore + ' after=' + $script:DaemonPidAfter + ' rotate plan=' + $script:RotatePlan)
    $doc = (Invoke-CysProbe $cli @('doctor')) -join "`n"
    $script:DoctorText = $doc
    Write-Log ('timing 8/10 doctor t=' + [int]$prepSw.Elapsed.TotalSeconds + 's')
    # 자가진단은 마지막에 요약 한 줄을 낸다: 「요약: 11 OK · 1 WARN · 0 FAIL · 1 SKIP(판정 불가)」
    # 그 줄이 정본이다. 항목 표시는 폭을 맞추느라 [OK  ] 처럼 빈칸이 들어가서 표시만 세면 새어 나간다.
    $m = [regex]::Match($doc, '(\d+)\s*OK.*?(\d+)\s*WARN.*?(\d+)\s*FAIL.*?(\d+)\s*SKIP')
    if ($m.Success) {
        $nOk = $m.Groups[1].Value; $nWarn = $m.Groups[2].Value
        $bad = [int]$m.Groups[3].Value; $nSkip = $m.Groups[4].Value
        Say "[8/10] 자가진단: 통과 $nOk · 주의 $nWarn · 실패 $bad · 판정 못 함 $nSkip"
    } else {
        # 요약 줄을 못 찾으면 항목 표시로 센다(문구가 바뀐 경우).
        $bad = [regex]::Matches($doc, '\[FAIL\s*\]').Count
        $nSkip = [regex]::Matches($doc, '\[SKIP\s*\]').Count
        Say "[8/10] 자가진단 요약 줄을 찾지 못해 항목을 세었습니다: 실패 $bad"
    }
    # 통과 기준은 실패 0 이다. 주의는 성한 컴퓨터에도 나온다.
    # 판정 못 한 항목은 「됐다」로 세지 않는다 — 몇 개인지 그대로 알린다.
    # 자리를 잡으면서 **자비스 전용 설정 자리**가 새로 생긴다. 자비스가 부를 동료들은 그 자리로 뜨므로
    # 사전 설정을 심는다 — 안 그러면 동료들이 첫 실행 질문 앞에서 멈춰 선다(실측).
    # 🔴2026-09-10 개정 — 앞 판은 이 두 줄이 **자가진단 실패 갈래보다 뒤**에 있었다. 그래서 자가진단이
    #   한 가지라도 못 통과하면 전용 자리에 사전 설정이 **영영 안 심겼고**, 그 뒤 자비스가 부른 동료
    #   좌석들이 전부 첫 실행 질문(폴더 신뢰) 앞에 섰다. ★자가진단 결과와 시드는 아무 관계가 없다 —
    #   자리는 이미 생겼고, 심는 것은 실패해도 잃을 것이 없다. ⇒ 갈림길 **앞**으로 옮긴다.
    # 🔴2026-09-15 — 두 줄(Set-AllProfiles · Copy-LoginToIsolated)은 더 앞, 이 단계 맨 앞(init-pack 바로 뒤 · cys 켜기 전)으로 옮겼다. 그 자리 주석 참조.
    if ($script:TrustJournalFailed) {
        Say ('[8/10] 홈 폴더 신뢰 기록을 남기지 못했습니다 — ' + (Get-TrustRollbackWords) + ' 여기서 멈춥니다.')
        $script:JCode = 'J-PERM-01'
        $script:NextStep = '저장 공간과 백신 알림을 확인하신 뒤 다시 실행해 주십시오.'
        $script:ShowRerun = $true
        return 8
    }
    # 🔴v0.3.18 — 막는 기준은 자가진단의 **총 실패 수가 아니라 자비스 창(cys 좌석)을 여는 데 필요한 항목**이다(2026-09-15 윈 2·3차 재설치 실기).
    #   cys 를 한 번이라도 돌린 기기에서는 좌석과 무관한 항목(런타임 git 폴더의 목록 대조 — git 첫 실행이 만든 파일)이 실패 1 을 냈고,
    #   앞 판은 그 1 을 「계정 준비가 끝나지 않음」으로 올려 [9/10] 이 cys 안 대신 이 창에서 자비스를 띄웠다 — 그 자비스가 창을 차지해
    #   [10/10] 이 영영 나오지 않고 동료도 서지 않았다(재설치 기기 전부가 이 결말 · 1차 깨끗한 기계는 실패 0 이라 드러나지 않았다).
    #   ⇒ 아래 목록의 항목이 실패일 때만 막는다. 나머지 실패는 「주의」로 알리고 이어 간다. 데몬이 답하는지는 위에서 따로 잰다(ping).
    #   목록 = cys v0.14.36 자가진단 항목 가운데 좌석이 서는 데 쓰이는 것: 팩 판본 · 팩 상태 · 설치 목록 · 각성 훅.
    #   ⚠항목 줄을 하나도 못 읽으면(문안이 바뀐 경우) 목록으로 가를 수 없다 — 앞 판대로 실패 수 전체로 막는다(모르는 채 통과시키지 않는다).
    #   ⚠요약의 실패 수보다 읽은 실패 줄이 적으면, 못 읽은 만큼은 막는 쪽으로 센다.
    $SeatFatalItems = @('pack-version', 'pack-state', 'install-manifest', 'hook')
    $items = [regex]::Matches($doc, '(?m)^\s*\[(OK|WARN|FAIL|SKIP)\s*\]\s+(\S+)')
    $fatal = @(); $minor = @()
    foreach ($it in $items) {
        if ($it.Groups[1].Value -ne 'FAIL') { continue }
        $name = $it.Groups[2].Value
        if ($SeatFatalItems -contains $name) { $fatal += $name } else { $minor += $name }
    }
    if ($items.Count -gt 0) { $seatBad = $fatal.Count } else { $seatBad = $bad }
    $unread = $bad - ($fatal.Count + $minor.Count)
    if (($items.Count -gt 0) -and ($unread -gt 0)) { $seatBad += $unread }
    Write-Log ('doctor seat judgment: items=' + $items.Count + ' fail=' + $bad + ' fatal=' + ($fatal -join ',') + ' minor=' + ($minor -join ',') + ' unread=' + [Math]::Max(0, $unread) + ' block=' + $seatBad)
    if ($seatBad -gt 0) {
        Say "[8/10] 자가진단에서 $bad 가지가 통과하지 못했습니다."
        if ($fatal.Count -gt 0) { Say ('     자비스 창을 여는 데 필요한 항목: ' + ($fatal -join ', ')) }
        Say '     아래 자비스가 무엇이 걸렸는지 사람 말로 알려 드립니다.'
        return 8
    }
    if ([int]$nSkip -gt 0) { Say "     ($nSkip 가지는 이 컴퓨터에서 판정할 수 없는 항목입니다 — 고장이 아닙니다.)" }
    if ($minor.Count -gt 0) {
        # 🔴v0.3.18 — 이 갈래는 「실패」가 아니다: 좌석과 무관한 항목(실기 = runtime-sanity · cys 가 품은 git 도구 폴더(runtime\git\etc)의 목록 대조)이다.
        #   앞 문구 「통과하지 못했습니다」가 기록·보고에서 실패로 읽혀 오진을 불렀다 ⇒ 등급을 「참고」로 사실대로 적는다.
        Say ('     참고: 자가진단 ' + $minor.Count + ' 가지는 자비스 창과 무관한 항목이라 이어 갑니다 (' + ($minor -join ', ') + ' · 고장이 아닙니다 — 설치에 영향 없음).')
        Write-Log ('doctor minor (not a failure): ' + ($minor -join ','))
        Say '[8/10] 자리를 잡았습니다 (자비스 창에 필요한 항목 실패 0).'
        return 0
    }
    Say '[8/10] 자리를 잡았습니다 (실패 0).'
    return 0
}

# ══ 자리 선점 갈래 — 이미 살아 있는 master 자리가 있을 때 (설치기 0.3.28 · 2026-09-21) ══════
#   실기 09-21 07:30(install Ck2edlP6 · 재설치): 자리를 여는 명령이
#   `claim_denied: master held by a live surface` 로 거절했다. 앞 판은 그 답을 「열지 못했다」로만 읽고
#   **이 설치 창에서 자비스를 또 띄웠다** — 그 자비스가 창을 차지해 [10/10] 이 영영 오지 않았고,
#   쓰시는 분은 「그래서 cysr 을 내가 직접 실행해야 하는가」를 알 길이 없었다(쓰시는 분의 물음 그대로).
#   ★거절의 뜻은 「실패」가 아니라 **「자비스는 이미 저 앱 안에 있다」**다 ⇒ 두 번째를 띄우지 않고
#     앱 창을 띄워(또는 앞으로 가져와) 그 자리를 쓰시게 한다. 사람 손은 0 이 목표다.
#   ⚠순수 함수로 둔다 — 흉내 시험이 답 문자열만 주입해 갈래를 태울 수 있게(Test-Ps32OnWin64 와 같은 까닭).
# ── 재설치 끝의 자동 재시작(v0.3.29 · ③ · 운영자 판정 · 맥 cys_rotate_state 짝) ──
#   앱의 [재시작] 버튼(rotate_daemon)과 **같은 한 명령** `cys rotate`(cys 포크 1.1.2)를 부른다.
#   ⛔그 5단을 이 스크립트에 옮겨 적지 않는다 — 버튼·sh·ps1 세 벌이 표류한다.
#   CYS_NO_AUTOSTART 를 걸지 않는다 — rotate 가 새 cysd 를 스스로 띄워야 한다(Invoke-CysCapped 와 다른 까닭).
# 값 두 개(운영자 판정 · 2026-09-21 · 맥 ROTATE_DRAIN_TIMEOUT_SEC/ROTATE_WALL_CAP_SEC 짝):
#   rotate --timeout 은 drain --verify 의 **노드별** 대기다 — 저장 확인 전역 상한 = timeout×2+5. 120 ⇒ ① 최대 245s ·
#   벽시계 상한 360s ⇒ ②데몬 교체 ~ ⑤복원 여유 115s(② 도중에 끊으면 함대가 내려간 채 남는다 = 최악) — 0.3.29 판단 · 0.3.31 에서 180 으로 줄임(아래 $RotateWallCapMs 주석).
$RotateDrainTimeoutSec = 120      # cys rotate --timeout(노드별 저장 대기)
$RotateWallCapMs       = 180000   # 설치기가 rotate 전체를 기다리는 벽시계 상한 · 닿으면 관측 판정 한 번 뒤 버튼 안내로 폴백한다
# v0.3.31(2026-09-21 19:1x 결정 · 맥 ROTATE_WALL_CAP_SEC 짝): 360 → 180. 09-21 18:57 윈 실기에서 결과는 성공
#   (데몬 pid 22660→27688 · 자리 53~55 → 56~58)인데 rotate 가 stage 2-daemon-up 에서 새 데몬을 알아보지 못해 316초에 상한으로 끊겼다
#   (cys 1.1.2 윈 결함) ⇒ rc 가 아니라 **관측**(Invoke-RotateObserve)으로 결과를 가른다. 드레인 실측 45s + 데몬·복원 여유 = 180.
#   ⚠드레인 전역 상한(245s)보다 짧다 — 드레인이 180s 를 넘기면 상한이 드레인 도중에 끊는다(옛 데몬·자리는 그대로 · 폴백 안내).
#   관측 판정이 rotate 를 끊는 것은 드레인 뒤(단계 2 이후)에만이다.
$RotateObserveMs = 10000   # 관측 간격
# v0.3.31 판정 C(2026-09-21 19:56 결정 · 맥 ROTATE_DRAIN_HARD_SEC 짝): 상한에 닿았을 때 1-drain 이면 끊지 않고
#   드레인이 끝날 때까지 더 기다린다. 드레인이 끝나면 관측 1회 → 성공이면 observed-ok · 아니면 폴백하되 ⛔rotate 는 끊지 않는다
#   (드레인 직후 = 데몬 교체 단계 · 거기서 끊으면 함대가 내려간 채 남는다). 안전 한도 = 드레인 자체 상한(timeout×2+5) + 30s.
$RotateDrainHardMs = ($RotateDrainTimeoutSec * 2 + 5 + 30) * 1000
function Get-RotateAliveRefs([string]$ListText) {
    # cys list 글 → 살아 있는 자리 번호들 · 한 줄 = <surface:N>`trole=…`tpid=…`texited=<bool>`t…
    $r = @()
    foreach ($ln in ($ListText -split "`r?`n")) {
        $c = $ln -split "`t"
        if ($c.Count -ge 4 -and $c[0] -match '^surface:\d+$' -and $c[3] -eq 'exited=false') { $r += $c[0] }
    }
    return $r   # ⚠ ,$r 로 싸면 @() 가 한 겹 더 싸 개수가 1이 된다(흉내 시험 실측) — 부르는 쪽이 @() 로 받는다
}
function Get-RotateRoleRefs([string]$ListText) {
    # 살아 있는 역할 자리 번호들(역할이 비었거나 - · none 이면 빼고)
    $r = @()
    foreach ($ln in ($ListText -split "`r?`n")) {
        $c = $ln -split "`t"
        if ($c.Count -ge 4 -and $c[0] -match '^surface:\d+$' -and $c[3] -eq 'exited=false' -and $c[1] -match '^role=.' -and $c[1] -ne 'role=-' -and $c[1] -ne 'role=none') { $r += $c[0] }
    }
    return $r
}
function Get-RotateObserveVerdict($BasePid, $NowPid, [string]$BaseRefs, [string]$ListText) {
    # 순수 — ok · no:pid · no:old-seats · no:role-seats (맥 rotate_observe_verdict 짝 · 글자까지 같다)
    #   성공 = pid 가 rotate 앞 기준선과 다르다 + 기준선 자리가 하나도 살아 있지 않다 + 역할 자리 3개 이상 살아 있다.
    if ([string]$BasePid -notmatch '^\d+$') { return 'no:pid' }   # 기준선을 못 읽었으면 「바뀌었다」를 말할 수 없다
    if ([string]$NowPid -notmatch '^\d+$') { return 'no:pid' }
    if ([string]$BasePid -eq [string]$NowPid) { return 'no:pid' }
    $base = @(([string]$BaseRefs).Trim() -split '\s+' | Where-Object { $_ })
    foreach ($r in @(Get-RotateAliveRefs $ListText)) { if ($base -contains $r) { return 'no:old-seats' } }
    if (@(Get-RotateRoleRefs $ListText).Count -lt 3) { return 'no:role-seats' }
    return 'ok'
}
function Invoke-RotateObserve([string]$Cli, $BasePid, [string]$BaseRefs, [int]$At, [bool]$Final) {
    # 세 축(ping·데몬 pid·cys list)을 한 번 재서 판정을 돌려주고 bootstrap.log 에 값을 남긴다(맥 rotate_observe 짝)
    $pong = if (Test-CysPong $Cli) { 'yes' } else { 'no' }
    $now = Get-CysDaemonPid $Cli
    $lst = [string](Invoke-CysCapped $Cli 'list' $DaemonProbeCapMs)
    $v = Get-RotateObserveVerdict $BasePid $now $BaseRefs $lst
    $alive = @(Get-RotateAliveRefs $lst)
    $base = @(([string]$BaseRefs).Trim() -split '\s+' | Where-Object { $_ })
    $old = @($base | Where-Object { $alive -contains $_ }).Count
    $roles = @(Get-RotateRoleRefs $lst)
    $bp = if ($null -ne $BasePid -and "$BasePid") { "$BasePid" } else { '?' }
    $np = if ($null -ne $now -and "$now") { "$now" } else { '?' }
    if ($Final) {
        Write-Log ('rotate observe [t=' + $At + 's] ① ping: pong=' + $pong)
        Write-Log ('rotate observe [t=' + $At + 's] ② daemon pid: ' + $bp + ' -> ' + $np)
        Write-Log ('rotate observe [t=' + $At + 's] ③ seats: old alive ' + $old + '/' + $base.Count + ' · role alive ' + $roles.Count + ' (' + $(if ($roles.Count) { $roles -join ' ' } else { 'none' }) + ')')
        Write-Log ('rotate observe [t=' + $At + 's] verdict=' + $v)
    } else {
        Write-Log ('rotate observe [t=' + $At + 's] pong=' + $pong + ' pid=' + $bp + '->' + $np + ' old-alive=' + $old + '/' + $base.Count + ' role-alive=' + $roles.Count + ' verdict=' + $v)
    }
    return $v
}
# ── rc 25 뒤 다시 보기 (v0.3.36 X-5 · 맥 rotate_held_recheck 짝) ──
#   25 = rotate 가 자기 관측 창 안에 자리가 다 서는 것을 못 봤다는 뜻이지, 자리가 안 선다는 뜻이 아니다.
#   실측(09-22 맥 VM 재설치): rc 25 뒤 20초에 늦던 cso 자리가 섰다(실제 3/3) ⇒ 설치 창은 거짓 경고를 냈다.
#   ⇒ 25 를 받으면 이 창 동안 같은 세 축을 더 본다 — 서면 성공 · 끝내 안 서면 held(종전 경고). 창 근거 = 맥 짝 머리 주석.
#   ⚠기준 데몬 pid 를 못 읽었으면 판정이 끝내 no:pid 라 기다리지 않는다.
$RotateHeldObserveMs = 60000
function Get-RotateHeldRecheck([string]$Cli, $BasePid, [string]$BaseRefs, $RotateSw) {
    # 돌려주는 것 = 마지막 판정(ok · no:…) — 맥 rotate_held_recheck 짝
    if ($null -eq $BasePid -or "$BasePid" -notmatch '^\d+$') { Write-Log 'rotate held recheck skipped — 기준 데몬 pid 를 못 읽었다'; return 'no:pid' }
    $hs = [System.Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        if ($hs.ElapsedMilliseconds -ge $RotateHeldObserveMs) {
            $v = Invoke-RotateObserve $Cli $BasePid $BaseRefs ([int]$RotateSw.Elapsed.TotalSeconds) $true; break
        }
        $v = Invoke-RotateObserve $Cli $BasePid $BaseRefs ([int]$RotateSw.Elapsed.TotalSeconds) $false
        if ($v -eq 'ok') { [void](Invoke-RotateObserve $Cli $BasePid $BaseRefs ([int]$RotateSw.Elapsed.TotalSeconds) $true); break }
        Start-Sleep -Milliseconds $RotateObserveMs
    }
    Write-Log ('rotate held recheck: verdict=' + $v + ' after ' + [int]$hs.Elapsed.TotalSeconds + 's (window ' + [int]($RotateHeldObserveMs / 1000) + 's)')
    return $v
}
# 종료코드 표(cys 1.1.2 rotate_rc doc) — 0·21 ⇒ ok(안내 = 표준 출력 마지막 줄 · 21 이면 「저장 확인 일부 미완 — 대화는 복원됨」) ·
#   25 ⇒ held(「창을 확인해 주세요」) · 22·23·24 ⇒ fail-<rc>(「앱을 열면 다시 시도됩니다」 + 폴백) · 옛 cys ⇒ absent · 상한 ⇒ timeout.
# v0.3.30(③): rotate 를 **기다리며 기록한다** — 09-21 18:25 윈 실기는 「rotate: timeout」 한 줄뿐이라
#   어느 단계에서 360초를 썼는지 로그로 가를 수 없었다. ⇒ 두 가지를 경과초와 함께 bootstrap.log 에 옮겨 적는다:
#   ⑴rotate 가 쓰는 줄(표준 출력·오류 · 도착하는 대로) ⑵rotate 가 지금 부르고 있는 자식 명령 = 단계(Get-RotateStageOf).
#   ⚠스트림은 줄 단위 비동기 읽기를 **들여다보기만** 한다 — 끝났는지는 프로세스로 가르고, 끝난 뒤엔 2초만 더 받는다.
#     rotate 가 띄운 새 데몬이 파이프를 물려받아 쥐어도 이 창은 기다리지 않는다(0.3.29 [M] 교훈 · 맥은 파일로 받는다).
#   ⚠cmd 로 감싸 파일로 받지 않는다 — 상한에 닿아 끊을 때 감싼 것만 죽고 rotate 는 산다(kill-the-worker-not-the-wrapper).
$RotatePollMs = 1000   # 줄·단계 들여다보는 간격
function Get-RotateStageOf([string]$CmdLine) {
    # 순수 — rotate 가 부르는 자식 명령 한 줄 → 단계 표지(cys 1.1.2 run_rotate 순서 · 관측 표지일 뿐 그 단계를 여기서 하지 않는다)
    if ($CmdLine -match '\sdrain(\s|$)') { return '1-drain' }
    if ($CmdLine -match '\sdaemon\s+install(\s|$)|taskkill') { return '2-daemon' }
    if ($CmdLine -match '\sidentify(\s|$)') { return '2-daemon-up' }
    if ($CmdLine -match '\sinit-pack(\s|$)') { return '4-pack' }
    if ($CmdLine -match '\srestore(\s|$)') { return '5-restore' }
    return ''
}
function Get-ChildCmdLines([int]$ParentPid) {
    # 그 프로세스가 지금 부르고 있는 자식들의 명령 줄 · 못 읽으면 빈 목록(단계 기록만 빠진다 · 설치는 이어 간다)
    $r = @()
    try {
        if ([Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT) {
            $r = @(Get-CimInstance Win32_Process -Filter ('ParentProcessId=' + $ParentPid) -OperationTimeoutSec 3 -ErrorAction Stop | ForEach-Object { [string]$_.CommandLine })
        } else {
            $r = @(& ps -A -o 'ppid=,command=' 2>$null | ForEach-Object { if (($_ -match '^\s*(\d+)\s+(.*)$') -and ([int]$Matches[1] -eq $ParentPid)) { $Matches[2] } })
        }
    } catch { }
    return ,$r
}
# v0.3.32(운영자 판정 · 899 높음): cys 1.1.3 의 rotate ⑥ 부서 순회가 벽시계 상한(180s)에 중간 살해될 수 있다
#   ⇒ 설치기는 rotate 에 **부서 순회 생략**을 넘긴다 — env CYS_ROTATE_SKIP_DEPTS=1 은 언제나(옛 cys 는 모르는 env 를 무시한다) ·
#   인자 --skip-depts 는 cys 판번 1.1.3 이상일 때만(옛 cys 는 모르는 인자에 실패한다). 순수 — 맥 rotate_skip_depts_flag 와 글자까지 같다.
function Get-RotateSkipDeptsFlag([string]$VersionLine) {
    $m = [regex]::Match([string]$VersionLine, '([0-9]+)\.([0-9]+)\.([0-9]+)')
    if (-not $m.Success) { return '' }
    $a = [int]$m.Groups[1].Value; $b = [int]$m.Groups[2].Value; $c = [int]$m.Groups[3].Value
    if (($a -gt 1) -or ($a -eq 1 -and $b -gt 1) -or ($a -eq 1 -and $b -eq 1 -and $c -ge 3)) { return '--skip-depts' }
    return ''
}
function Get-CysRotateState([string]$Cli) {
    # 돌려주는 것 = 「<판정>`t<rc>`t<rotate 마지막 알림 줄>」 한 줄(판정 = ok · observed-ok · held · absent · timeout · fail-<rc>) — 맥 cys_rotate_state 짝
    try {
        # v0.3.31: rotate 앞 기준선 — 데몬 pid 와 살아 있는 자리(관측 판정의 「바뀌었다」·「사라졌다」 기준)
        $basePid = Get-CysDaemonPid $Cli
        $baseRefs = @(Get-RotateAliveRefs ([string](Invoke-CysCapped $Cli 'list' $DaemonProbeCapMs))) -join ' '
        Write-Log ('rotate baseline pid=' + $(if ($null -ne $basePid) { "$basePid" } else { '?' }) + ' seats=' + $(if ($baseRefs) { $baseRefs } else { '(none)' }))
        $obsAt = 0; $observed = $false; $drainExt = $false
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $Cli
        $skipFlag = Get-RotateSkipDeptsFlag ([string](Invoke-CysCapped $Cli '--version' $DaemonProbeCapMs))
        $psi.Arguments = 'rotate --timeout ' + $RotateDrainTimeoutSec + $(if ($skipFlag) { ' ' + $skipFlag } else { '' }) + $(if ($script:CysTxnToken) { ' --txn ' + $script:CysTxnToken } else { '' })   # 1.1.8 U5: 위임(env 는 아래 한 줄 · 이 자식에만)
        $psi.EnvironmentVariables['CYS_ROTATE_SKIP_DEPTS'] = '1'
        if ($script:CysTxnToken) { $psi.EnvironmentVariables['CYS_UPDATE_TXN'] = $script:CysTxnToken }   # 2판(이종 검토 1·교차 검토 4): 토큰 env = 참가 명령 자식에만
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = New-Object System.Text.UTF8Encoding($false)
        $psi.StandardErrorEncoding = New-Object System.Text.UTF8Encoding($false)
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        Write-Log ('rotate start pid=' + $p.Id + ' --timeout ' + $RotateDrainTimeoutSec + ' skip-depts=env' + $(if ($skipFlag) { '+arg' } else { '' }) + ' cap=' + [int]($RotateWallCapMs / 1000) + 's')
        $readers = @($p.StandardOutput, $p.StandardError)
        $tasks = @($readers[0].ReadLineAsync(), $readers[1].ReadLineAsync())
        $lines = @((New-Object System.Collections.Generic.List[string]), (New-Object System.Collections.Generic.List[string]))
        $stage = ''; $stageAt = 0; $lastLine = ''; $timedOut = $false; $graceSw = $null
        while ($true) {
            foreach ($i in 0, 1) {
                while ($tasks[$i] -and $tasks[$i].IsCompleted) {
                    $ln = $null
                    try { $ln = $tasks[$i].Result } catch { }
                    if ($null -eq $ln) { $tasks[$i] = $null; break }
                    $lines[$i].Add($ln)
                    if ($ln.Trim()) { $lastLine = $ln; Write-Log ('rotate [t=' + [int]$sw.Elapsed.TotalSeconds + 's] ' + $ln) }
                    $tasks[$i] = $readers[$i].ReadLineAsync()
                }
            }
            if ($p.HasExited) {
                # 끝난 뒤 남은 줄을 2초만 더 받는다(새 데몬이 파이프를 쥐어도 여기서 끝낸다)
                if (-not $graceSw) { $graceSw = [System.Diagnostics.Stopwatch]::StartNew() }
                if ((-not $tasks[0] -and -not $tasks[1]) -or $graceSw.ElapsedMilliseconds -ge 2000) { break }
                Start-Sleep -Milliseconds 100
                continue
            }
            foreach ($c in (Get-ChildCmdLines $p.Id)) {
                $st = Get-RotateStageOf $c
                if ($st -and $st -ne $stage) { $stage = $st; $stageAt = [int]$sw.Elapsed.TotalSeconds; Write-Log ('rotate stage ' + $stage + ' [t=' + $stageAt + 's]') }
            }
            # v0.3.31: 드레인 뒤(단계 2 이후)에만 10초마다 관측 — 성공이면 rotate 를 끊고 결과를 성공으로 본다.
            #   ⛔단계를 모르거나 1-drain 이면 관측도 끊기도 하지 않는다(저장 도중에 끊지 않는다).
            if (($sw.ElapsedMilliseconds - $obsAt * 1000) -ge $RotateObserveMs -and $stage -and $stage -ne '1-drain') {
                $obsAt = [int]$sw.Elapsed.TotalSeconds
                if ((Invoke-RotateObserve $Cli $basePid $baseRefs $obsAt $false) -eq 'ok') {
                    [void](Invoke-RotateObserve $Cli $basePid $baseRefs $obsAt $true)
                    Write-Log ('rotate observed-ok at stage ' + $stage + ' [t=' + $obsAt + 's] — rotate 를 끊는다(pid=' + $p.Id + ')')
                    try { $p.Kill() } catch { }
                    $observed = $true; break
                }
            }
            if ($sw.ElapsedMilliseconds -ge $RotateWallCapMs) {
                # 상한 — 1-drain 이면 드레인이 끝날 때까지 연장(안전 한도 안) · 연장 뒤 드레인이 끝났으면 관측 1회 · 그 밖엔 끊는다.
                $el = [int]$sw.Elapsed.TotalSeconds
                if ($stage -eq '1-drain' -and $sw.ElapsedMilliseconds -lt $RotateDrainHardMs) {
                    if (-not $drainExt) { $drainExt = $true; Write-Log ('rotate cap ' + [int]($RotateWallCapMs / 1000) + 's reached during 1-drain [t=' + $el + 's] — 드레인이 끝날 때까지 더 기다린다(한도 ' + [int]($RotateDrainHardMs / 1000) + 's)') }
                } elseif ($drainExt -and $stage -ne '1-drain') {
                    if ((Invoke-RotateObserve $Cli $basePid $baseRefs $el $true) -eq 'ok') {
                        Write-Log ('rotate observed-ok after drain extension at stage ' + $stage + ' [t=' + $el + 's] — rotate 를 끊는다(pid=' + $p.Id + ')')
                        try { $p.Kill() } catch { }
                        $observed = $true; break
                    }
                    Write-Log ('rotate left running at stage ' + $stage + ' [t=' + $el + 's] — 데몬 교체 도중에 끊지 않는다 · 폴백 안내로 간다')
                    return "timeout`t`t"
                } else { $timedOut = $true; break }
            }
            Start-Sleep -Milliseconds $RotatePollMs
        }
        if ($timedOut) {
            try { $p.Kill() } catch { }
            Write-Log 'rotate: timeout'
            $where = if ($stage) { $stage + ' (since t=' + $stageAt + 's · ' + ([int]$sw.Elapsed.TotalSeconds - $stageAt) + 's in it)' } else { 'unknown (no child command seen)' }
            Write-Log ('rotate stopped at: ' + $where + ' · last line: ' + $(if ($lastLine) { $lastLine } else { '(none)' }))
            # v0.3.31: 상한에 닿아도 관측을 한 번 더 한다 — 결과가 이미 성공이면 폴백 안내를 내지 않는다.
            if ((Invoke-RotateObserve $Cli $basePid $baseRefs ([int]$sw.Elapsed.TotalSeconds) $true) -eq 'ok') { return "observed-ok`t`t자비스가 새 판으로 다시 깨어났습니다." }
            return "timeout`t`t"
        }
        if ($observed) {
            Write-Log ('rotate rc=(stopped by observe) [t=' + [int]$sw.Elapsed.TotalSeconds + 's] last stage=' + $stage)
            return "observed-ok`t`t자비스가 새 판으로 다시 깨어났습니다."
        }
        # 끝났다(HasExited) — 스트림 끝(EOF)은 기다리지 않는다
        $sout = ($lines[0] -join "`n"); $out = $sout + "`n" + ($lines[1] -join "`n")
        # 사후 알림 1줄 = 표준 출력의 마지막 빈 줄 아닌 줄(단계 진행은 오류 쪽)
        $note = ''
        foreach ($ln in $lines[0]) { if ($ln.Trim()) { $note = $ln } }
        $rc = $p.ExitCode
        Write-Log ('rotate rc=' + $rc + ' [t=' + [int]$sw.Elapsed.TotalSeconds + 's] last stage=' + $(if ($stage) { $stage } else { '(none seen)' }))
        if ($rc -eq 26 -and $script:CysTxnToken) { Stop-CysTxnRefused 'rotate' }   # 2판(교차 검토 1): 위임 거부 = 끝
        if ($rc -eq 0 -or $rc -eq 21) { return ("ok`t" + $rc + "`t" + $note) }
        if ($rc -eq 25) {
            # v0.3.36(X-5): 곧바로 held 로 말하지 않는다 — 늦게 서는 자리를 정해진 창 동안 더 본다(Get-RotateHeldRecheck 머리 주석).
            #   다시 보기에서 예외가 나도 바깥 catch(absent → [재시작] 부탁)로 떨어지지 않게 held 로 둔다(맥은 이 경로가 없다).
            $hv = 'no:error'; try { $hv = Get-RotateHeldRecheck $Cli $basePid $baseRefs $sw } catch { Write-Log ('rotate held recheck error: ' + $_.Exception.Message) }
            if ($hv -eq 'ok') { return ("observed-ok`t" + $rc + "`t자비스가 새 판으로 다시 깨어났습니다.") }
            return ("held`t" + $rc + "`t" + $note)
        }
        if ($out -match 'unrecognized subcommand|unexpected argument|invalid subcommand') { return ("absent`t" + $rc + "`t" + $note) }
        return ('fail-' + $rc + "`t" + $rc + "`t" + $note)
    } catch {
        Write-Log ('rotate error: ' + $_.Exception.Message)
        return "absent`t`t"
    }
}
function Get-MasterSeatRef([string]$Cli) {
    # 살아 있는 master 자리 번호(surface:N) 하나 · 없으면 '' — cys list 한 줄 = <surface:N>`trole=<역할>`tpid=…`texited=<bool>`t…
    try {
        foreach ($ln in @(Invoke-CysProbe $Cli @('list'))) {
            $c = ([string]$ln) -split "`t"
            if ($c.Count -ge 4 -and $c[1] -eq 'role=master' -and $c[3] -ne 'exited=true') { return $c[0] }
        }
    } catch { }
    return ''
}
function Test-SeatClaimDenied([string]$Answer) {
    if (-not $Answer) { return $false }
    if ($Answer -match 'claim_denied') { return $true }
    # 문구가 바뀌어도 뜻이 같은 답을 놓치지 않는다 — 「살아 있는 자리가 master 를 쥐고 있다」.
    if (($Answer -match '(?i)master') -and ($Answer -match '(?i)held by a live surface')) { return $true }
    return $false
}
# 창(GUI)을 여는 실행 파일 — 명령줄용 cys.exe 가 아니다(그것을 띄우면 창이 안 뜬다).
#   ⚠이름을 하나로 박지 않는다: 제품 이름이 cys → cysr 로 바뀌면서 설치 폴더·실행 파일 이름이 함께 옮겨 갔다.
function Get-CysAppExe {
    $roots = New-Object System.Collections.ArrayList
    # [6/10] 이 이번 실행에서 확정한 본체 폴더가 먼저 — 설치 목록이 가리키는 옛 폴더의 창 파일을 먼저 잡지 않는다
    if ($script:CysBodyDir) { [void]$roots.Add([string]$script:CysBodyDir) }
    try {
        $b = Test-CysBody
        if ($b.Path) { [void]$roots.Add($b.Path) }
        if ($b.Reg -and $b.Reg.InstallLocation) { [void]$roots.Add($b.Reg.InstallLocation) }
    } catch { }
    foreach ($r in @((Join-Path $env:LOCALAPPDATA 'cysr'), (Join-Path $env:LOCALAPPDATA 'Programs\cysr'),
                     (Join-Path $env:LOCALAPPDATA 'cys'),  (Join-Path $env:LOCALAPPDATA 'Programs\cys'),
                     (Join-Path $env:ProgramFiles 'cysr'), (Join-Path $env:ProgramFiles 'cys'))) {
        [void]$roots.Add($r)
    }
    foreach ($r in $roots) {
        if (-not $r -or -not (Test-Path $r)) { continue }
        foreach ($n in @('cys-app.exe', 'cysr.exe')) {
            $f = Get-ChildItem -LiteralPath $r -Filter $n -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($f) { return $f.FullName }
        }
    }
    return ''
}
# 사람 카드에 싣는 「창 여는 길」 한 줄 — 0.3.38(윈 결함 묶음 ⓓ).
#   바탕화면 cysr 바로가기가 실재하고 **그 대상도 실재할 때만** 바탕화면을 말한다(09-30 노트북의 바로가기 = 대상 없음 → 수행할 수 없는 부탁).
#   그 밖은 시작 메뉴. 바로가기를 못 읽으면 모른다 = 시작 메뉴 쪽(없는 것을 있다고 말하지 않는다).
function Get-DesktopDir { try { return [Environment]::GetFolderPath('Desktop') } catch { return '' } }
function Get-ShortcutTarget($lnk) { try { return [string](New-Object -ComObject WScript.Shell).CreateShortcut($lnk).TargetPath } catch { return '' } }
function Get-CysWindowOpenHint {
    $d = Get-DesktopDir
    if ($d) {
        $lnk = Join-Path $d 'cysr.lnk'
        if (Test-Path -LiteralPath $lnk) {
            $t = Get-ShortcutTarget $lnk
            if ($t -and (Test-Path -LiteralPath $t)) { return '창이 안 보이면 바탕화면의 cysr 아이콘을 눌러 주세요.' }
        }
    }
    return '창이 안 보이면 시작 메뉴에서 cysr 를 찾아 눌러 주세요.'
}
# ── 0.3.50(윈): 관리자 창에서 돈 설치기가 앱 창을 일반 권한으로 내려 띄운다 ──
#   까닭 = Start-Process 는 부르는 쪽 토큰을 그대로 물려준다 ⇒ 관리자 PowerShell 로 설치하면 cys-app **만** 관리자로 떴다
#   (11-25 윈 rc3 실기 · bootstrap.log 「cys app start」 줄 · cys-app TokenElevation=1 · cysd·claude 는 0 — cysd 는 예약 작업 cysd(LeastPrivilege)가 띄운다).
#   관리자 앱 창에는 일반 권한 탐색기의 끌어 놓기가 막히고(UIPI) 일반 권한 도구로 창을 옮기거나 끌 수 없다.
#   길 = 탐색기에 맡긴다 — `explorer.exe "<앱>"` 은 이미 떠 있는 바탕화면 탐색기(로그온 사용자의 일반 토큰)에게 실행을 넘긴다.
#     ⚠문서화된 계약이 아니라 널리 쓰는 관행이다 ⇒ 결과를 믿지 않고 잰다: 10초 안에 앱 프로세스가 안 보이면 종전대로 직접 띄운다
#       (창이 아예 안 뜨는 것보다 관리자 창이 낫다). ⚠늦게 뜬 탐색기 쪽 사본이 접힌다고 기대하지 않는다 — 앱의 single-instance(tauri-plugin-single-instance 2.4.2 윈 구현)는
#       뮤텍스가 이미 있고 **그 사본의 숨은 창을 찾았을 때만** 두 번째를 끝낸다 ⇒ 10초 마감 뒤 늦게 뜨면 창 두 개(관리자·일반)가 남을 수 있다(독립 검증 R2 · 실기 미측).
#       그래도 코드로 두 번째 사본을 막지 않는다 — 막다가 창이 0 이 되는 쪽이 더 나쁘다(설계 판단 11-26).
#     ⚠인자는 못 넘긴다 — 앱 창은 인자 없이 뜨므로 문제없다. 환경은 탐색기 것이다(사용자 Path 추가는 WM_SETTINGCHANGE 알림으로 탐색기가 이미 다시 읽었다 · 토큰 env 는 애초에 안 넘어간다).
#   버린 길(표 = docs/win-unelevate-0350.md): 임시 예약 작업 /RL LIMITED(기본 우선순위 7·실행 제한 72시간이 앱을 죽인다·남는 작업·사용자 이름 필요) ·
#     runas /trustlevel:0x20000(진짜 일반 토큰이 아니라 제한 토큰 — WebView2·자식 프로세스가 깨질 수 있다).
#   🔴운영자 노트북 방침(「cysr 은 항상 관리자 모드」 · 10-27)과 부딪히지 않는다: 그 기기는 로그온 예약 작업 jarvis-cys-app 이
#     RunLevel=HighestAvailable 로 앱을 띄운다(11-23 윈 master 실측) ⇒ 그 작업이 관리자로 서 있으면 **종전대로**(설치기 토큰 그대로) 띄운다.
#     ⚠예약 작업 cysd 의 RunLevel 은 판별에 못 쓴다 — `cys daemon install`(/F) 이 설치·온보딩 때마다 LeastPrivilege 로 덮는다(cys.rs cysd_task_xml).
#   돌려주는 값(순수 · 시험 = tests/app-unelevate-run.sh) = 'plain'(관리자 아님 · 종전) · 'keep:device-admin'(기기 방침 = 관리자) ·
#     'keep:no-shell'(이 세션에 탐색기가 없음 · 넘길 곳이 없다) · 'keep:other-user'(바탕화면 탐색기의 주인이 이 설치기 계정이 아님) ·
#     'keep:owner-unknown'(탐색기 주인을 못 읽음) · 'explorer'(내려 띄운다).
#   🔴주인 비교(독립 검증 R1): 표준 사용자 바탕화면에서 다른(관리자) 계정 자격으로 연 관리자 창이면, 앱은 그 관리자 계정 자리에 깔렸는데
#     탐색기는 표준 사용자 것이다 ⇒ 넘기면 앱이 **다른 사용자**로 뜨거나(데몬·설정과 어긋남) 탐색기 오류 창이 남는다 ⇒ 종전대로(설치기 계정 그대로).
function Get-AppLaunchPlan([bool]$Elevated, [string]$AppTaskRunLevel, [bool]$ShellUp, [string]$ShellOwner = 'same') {
    if (-not $Elevated) { return 'plain' }
    if ($AppTaskRunLevel -eq 'HighestAvailable') { return 'keep:device-admin' }
    if (-not $ShellUp) { return 'keep:no-shell' }
    if ($ShellOwner -eq 'other') { return 'keep:other-user' }
    if ($ShellOwner -ne 'same') { return 'keep:owner-unknown' }
    return 'explorer'
}
# 이 설치기가 관리자 토큰으로 도는가 — UAC 가 거른 토큰이면 IsInRole(Administrator)=False(1-6 행과 같은 물음) · 못 재면 $false(= 종전 동작).
function Test-SelfElevated {
    try {
        $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
        return [bool]$p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch { return $false }
}
# 예약 작업 jarvis-cys-app 의 RunLevel 글자(HighestAvailable · LeastPrivilege) · 작업이 없거나 못 읽으면 ''.
function Get-AppTaskRunLevel {
    try {
        $xml = (& schtasks /Query /TN jarvis-cys-app /XML 2>&1) -join "`n"
        if ($LASTEXITCODE -ne 0) { return '' }
        $m = [regex]::Match($xml, '<RunLevel>\s*(\w+)\s*</RunLevel>')
        if ($m.Success) { return $m.Groups[1].Value }
    } catch { }
    return ''
}
# 이 로그온 세션에 바탕화면 탐색기가 떠 있는가(다른 세션의 탐색기에 넘기면 남의 화면에 뜬다).
function Test-DesktopShellUp {
    try {
        $sid = (Get-Process -Id $PID -ErrorAction Stop).SessionId
        return (@(Get-Process -Name 'explorer' -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $sid }).Count -gt 0)
    } catch { return $false }
}
# 프로세스 주인 SID · 이 설치기 계정 SID — 못 읽으면 ''(관리자 토큰이라 CIM GetOwnerSid 가 남의 프로세스도 읽는다 · 시험이 바꿔 끼우는 자리).
function Get-ProcOwnerSid([int]$Id) {
    try {
        $w = Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId=' + $Id) -ErrorAction Stop
        if (-not $w) { return '' }
        $r = Invoke-CimMethod -InputObject $w -MethodName GetOwnerSid -ErrorAction Stop
        return [string]$r.Sid
    } catch { return '' }
}
function Get-SelfUserSid {
    try { return [string][Security.Principal.WindowsIdentity]::GetCurrent().User.Value } catch { return '' }
}
# 이 세션 바탕화면 탐색기의 주인이 이 설치기 계정인가 → 'same'(읽힌 주인이 **전부** 이 계정) · 'other'(읽힌 주인 중 **하나라도** 다른 계정 — 보수 판정 · 독립 검증 재검 R2-1)
#   · 'unknown'(하나도 못 읽음 · 내 SID 도 못 읽음). 한 사용자 기기(대다수)는 전부 같아 동작이 바뀌지 않는다.
function Get-DesktopShellOwner {
    try {
        $me = Get-SelfUserSid
        if (-not $me) { return 'unknown' }
        $sid = (Get-Process -Id $PID -ErrorAction Stop).SessionId
        $seen = 0; $others = 0
        foreach ($e in @(Get-Process -Name 'explorer' -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $sid })) {
            $o = Get-ProcOwnerSid ([int]$e.Id)
            if (-not $o) { continue }
            $seen++
            if (-not [string]::Equals($o, $me, [StringComparison]::OrdinalIgnoreCase)) { $others++ }
        }
        if ($others -gt 0) { return 'other' }
        if ($seen -gt 0) { return 'same' }
        return 'unknown'
    } catch { return 'unknown' }
}
# 이 세션에서 **그 실행 파일**로 도는 앱 프로세스가 있는가 — 이름만 보면 다른 로그온 세션(원격 데스크톱)·다른 설치 자리의
#   같은 이름 앱까지 성공으로 센다(이종 검토 1R 지적 · Get-Process -Name 은 세션을 거르지 않는다).
#   Path 가 비면(32비트 PowerShell 이 64비트 앱의 모듈을 못 읽는다 — 64비트 재실행을 못 한 -Command 갈래 · 이종 검토 2R 지적) 운영체제 목록(CIM Win32_Process)의
#   ExecutablePath 로 한 번 더 본다 · 그래도 못 읽으면 세지 않는다(= 10초 뒤 종전 기동 · 창 0 보다 낫다).
function Test-CysAppProcUp([string]$Exe, [int]$SessionId) {
    $names = @('cys-app', 'cysr', [IO.Path]::GetFileNameWithoutExtension($Exe)) | Select-Object -Unique
    foreach ($p in @(Get-Process -Name $names -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $SessionId })) {
        $path = [string]$p.Path
        if (-not $path) {
            try { $path = [string](Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId=' + [int]$p.Id) -ErrorAction Stop).ExecutablePath } catch { $path = '' }
        }
        if ($path -and [string]::Equals($path, $Exe, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}
# 마감 재기 = 벽시계(Stopwatch) — 잠 합계로 재면 조회·CIM 시간이 더해져 10초가 늘어난다(독립 검증 N2) · 시험이 바꿔 끼우는 자리.
function Get-ShellWaitElapsedMs($Sw) { return [long]$Sw.ElapsedMilliseconds }
# 탐색기에 앱 실행을 넘기고, 10초 안에 이 세션·그 파일의 앱 프로세스가 보이면 $true(탐색기 자신의 종료 코드는 뜻이 없어 보지 않는다).
#   ⚠보이는 것은 「떴다」까지다 — 일반 권한인지는 여기서 재지 않는다(로그도 「탐색기에 넘김」으로만 적는다 · 권한 = 실기 대본 docs/win-unelevate-0350.md 4절).
#   마감(10초) 시점에도 한 번 더 본다 — 마지막 대기 중에 뜬 앱을 놓치고 관리자 사본을 또 띄우지 않게(이종 검토 1R 지적).
function Start-CysAppViaShell([string]$Exe) {
    # Join-Path 는 드라이브를 해석하다 실패하면 빈 값을 낸다 ⇒ 글자로만 잇는다 · WINDIR 이 비면 이름으로(PATH)
    $explorer = if ($env:WINDIR) { [IO.Path]::Combine($env:WINDIR, 'explorer.exe') } else { 'explorer.exe' }
    $sid = (Get-Process -Id $PID -ErrorAction Stop).SessionId
    [void](Start-Process -FilePath $explorer -ArgumentList ('"' + $Exe + '"') -ErrorAction Stop)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        if (Test-CysAppProcUp $Exe $sid) { return $true }
        if ((Get-ShellWaitElapsedMs $sw) -ge 10000) { return $false }   # 마감 시점에도 위에서 한 번 더 봤다
        Start-Sleep -Milliseconds 500
    }
}
# 앱 창이 실제로 관리자 토큰으로 떴는가 — '1' 관리자 · '0' 일반 · '?' 못 잼(앱이 아직 안 보임 · Add-Type·토큰 읽기 실패 · 윈도우 아님).
#   0.3.50: 깨끗한 윈(관리자 계정·UAC 켬) 실기 기기가 없어 **첫 실사용 설치가 이 갈래의 실기**다 ⇒ 판정 줄과 함께 진행 보고 info 1건으로 남긴다(개인정보 0 · 글자 = 판정 이름과 0/1/?).
function Get-CysAppElevation([string]$Exe) {
    try {
        $mySess = (Get-Process -Id $PID -ErrorAction Stop).SessionId
        $app = @(Get-Process -Name 'cys-app', 'cysr' -ErrorAction SilentlyContinue | Where-Object { ($_.SessionId -eq $mySess) -and $_.Path -and [string]::Equals([string]$_.Path, $Exe, [StringComparison]::OrdinalIgnoreCase) }) | Select-Object -First 1
        if (-not $app) { return '?' }
        if (-not ('Jarvis.TokElev' -as [type])) {
            Add-Type -Namespace Jarvis -Name TokElev -ErrorAction Stop -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")] static extern System.IntPtr OpenProcess(int a, bool b, int p);
[System.Runtime.InteropServices.DllImport("advapi32.dll")] static extern bool OpenProcessToken(System.IntPtr h, int a, out System.IntPtr t);
[System.Runtime.InteropServices.DllImport("advapi32.dll")] static extern bool GetTokenInformation(System.IntPtr t, int c, out int v, int l, out int r);
[System.Runtime.InteropServices.DllImport("kernel32.dll")] static extern bool CloseHandle(System.IntPtr h);
public static int Of(int pid) {
    System.IntPtr h = OpenProcess(0x1000, false, pid);
    if (h == System.IntPtr.Zero) { return -1; }
    try {
        System.IntPtr t;
        if (!OpenProcessToken(h, 8, out t)) { return -1; }
        try { int v; int r; if (!GetTokenInformation(t, 20, out v, 4, out r)) { return -1; } return v; } finally { CloseHandle(t); }
    } finally { CloseHandle(h); }
}
'@
        }
        $v = [int][Jarvis.TokElev]::Of([int]$app.Id)
        if ($v -eq 1) { return '1' }
        if ($v -eq 0) { return '0' }
        return '?'
    } catch { return '?' }
}
function Send-AppLaunchInfo([string]$Plan, [string]$Exe) {
    # plain(관리자 아닌 설치 · 대다수) = 일반 토큰이 정해져 있다 ⇒ 재지 않고 0 — Add-Type 컴파일(5.1 csc 시간·백신 검사 표면)을 관리자 설치에만 붙인다(독립 검증 재검 N-b).
    try {
        $e = if ($Plan -eq 'plain') { '0' } else { Get-CysAppElevation $Exe }
        Send-Progress '9/10' 'info' $null ('app-launch plan=' + $Plan + ' elevated=' + $e) $null
    } catch { }
}
# 앱 창을 띄운다 — 이미 떠 있으면 **재기동하지 않고 앞으로만** 가져온다(살아 있는 자리를 죽이지 않는다 ·
#   맥판 raise_cys_app_window 가 2026-09-17 연수 2건에서 같은 까닭으로 생겼다).
#   돌려주는 값 = 'raised'(이미 떠 있던 창을 앞으로) · 'started'(새로 띄웠다) · ''(못 했다).
function Start-CysAppWindow {
    $running = @(Get-Process -Name 'cys-app', 'cysr' -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) {
        try {
            $sh = New-Object -ComObject WScript.Shell
            [void]$sh.AppActivate($running[0].Id)
        } catch { Write-Log ('cys app raise failed (fail-open): ' + $_.Exception.Message) }
        Write-Log ('cys app raise: pid=' + $running[0].Id)
        return 'raised'
    }
    $exe = Get-CysAppExe
    if (-not $exe) { Write-Log 'cys app start: exe not found'; return '' }
    # 0.3.50: 관리자 창에서 돈 설치기면 앱을 일반 권한으로 내려 띄운다(Get-AppLaunchPlan 머리 주석) — 판단 재료 셋을 여기서 한 번 잰다
    #   (관리자가 아니면 나머지 둘은 묻지 않는다 — 일반 설치에 schtasks·프로세스 목록 비용 0 · 동작 = 종전 그대로).
    $elev = Test-SelfElevated
    $taskRl = if ($elev) { Get-AppTaskRunLevel } else { '' }
    $shellUp = if ($elev) { Test-DesktopShellUp } else { $false }
    $shellOwner = if ($elev -and $shellUp -and ($taskRl -ne 'HighestAvailable')) { Get-DesktopShellOwner } else { 'same' }
    $plan = Get-AppLaunchPlan $elev $taskRl $shellUp $shellOwner
    Write-Log ('cys app launch plan: ' + $plan)
    if ($plan -eq 'explorer') {
        try {
            if (Invoke-WithoutCysTxnEnv { Start-CysAppViaShell $exe }) {
                Write-Log ('cys app start (handed to explorer): ' + (Redact $exe))
                Send-AppLaunchInfo $plan $exe
                return 'started'
            }
            Write-Log 'cys app unelevate: no app process within 10s - direct start (inherits this elevated token)'
            $plan = 'explorer>direct'   # 진행 보고 info 가 「탐색기에 넘겼으나 직접 기동으로 넘어감」을 가르게
        } catch {
            Write-Log ('cys app unelevate failed (fail-open to direct start): ' + $_.Exception.Message)
            $plan = 'explorer>direct'
        }
    }
    try {
        Invoke-WithoutCysTxnEnv { [void](Start-Process -FilePath $exe -ErrorAction Stop) }   # 1.1.8 U5: 앱 창 = 오래 사는 자식 · 토큰 env 0
        Write-Log ('cys app start: ' + (Redact $exe))
        Send-AppLaunchInfo $plan $exe
        return 'started'
    } catch {
        Write-Log ('cys app start failed: ' + $_.Exception.Message)
        Send-AppLaunchInfo $plan $exe
        return ''
    }
}

# ── 하는 일 9 — 자비스 깨우기 ─────────────────────────────────────
# cys 안에서 세션을 여는 것이 기본이고, 그것이 안 되면 이 창에서 바로 띄운다.
# ── wake.ps1 본문 조립(맥 write_wake_file 짝 · 0.3.36) ──
# 본부 자비스(master)의 claude 는 cys 좌석 기동 줄이 아니라 이 파일이 띄운다 ⇒ cys 가 동료 좌석(cso·worker)의 claude 에
#   넣는 환경값 두 개가 여기에는 없었다(깨끗한 맥 VM 실측 · 같은 모양이라 윈도우도 같다: 회색 제안 글 · 생각 깊이 기본값).
#   값·이름 = cys 좌석 주입과 같다: CLAUDE_CODE_EFFORT_LEVEL=high · CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION=false.
#   ★환경 키가 이미 있으면 손대지 않는다 — cys 주입과 같은 규칙(맥 `${키-기본}` 짝 · 이 프로세스 안에서만 넣는다 — 사용자 환경에 영구 기록 금지).
#   ⚠지켜지는 것은 **환경 키**로 준 값뿐이다 — 설정 파일(effortLevel·promptSuggestionEnabled)·창 안 `/effort` 는 이 환경값에 진다(cys 동료 좌석과 같은 동작).
# $wakeQuoted = 작은따옴표를 이미 두 번 쓴 첫 프롬프트(부르는 자리가 만든다). 시험 = tests/wake-env-run.sh(만든 파일을 실제로 돌린다).
function Get-WakeBody([string]$wakeQuoted) {
    # claude 가 .cmd 래퍼로 풀리면 cmd.exe 가 인자 속 줄바꿈에서 명령을 끊는다 ⇒ 실행 파일(.exe)을 먼저 고르고, 없으면 종전대로 이름으로 부른다.
    #   (제안된 「claude.ps1 로 고정」은 기각 — 공식 설치본에는 .ps1 이 없어 정상 경로가 깨진다.)
    # 0.3.47: 아래 줄에 넣을 RC 설정 파일 상대 경로(작은따옴표 두 번 쓰기) — 큰따옴표 문자열 안의 $( "…" ) 겹따옴표를 피한다(ps-balance 축이 한 줄 따옴표 균형을 잰다).
    $rcRelQuoted = $MasterWakeSettingsRel -replace "'", "''"
    return (@(
        "if (-not (Test-Path Env:CLAUDE_CODE_EFFORT_LEVEL)) { `$env:CLAUDE_CODE_EFFORT_LEVEL = 'high' }",
        "if (-not (Test-Path Env:CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION)) { `$env:CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION = 'false' }",
        "`$c = @(Get-Command claude -CommandType Application -ErrorAction SilentlyContinue | Where-Object { `$_.Extension -eq '.exe' })[0]",
        "`$exe = if (`$c) { `$c.Source } else { 'claude' }",
        # 0.3.47: RC 설정 파일(Write-MasterWakeSettings)의 내용이 **우리가 쓴 그 글자 그대로일 때만** --settings — 경로는 wake.ps1 이 돌 때 USERPROFILE 로 푼다(배열로 넘겨 공백 경로도 인자 하나).
        #   존재만 보지 않는 까닭(이종 검토 1차): 이번 쓰기가 실패해 남은 옛 파일이 깨졌거나 못 읽는 파일이면 그것을 claude 설정 입력으로 넘기게 된다.
        #   글자 비교(-ceq)가 아니라 바이트 대조(base64)인 까닭(이종 검토 2차): -ceq 는 NUL 차이를 무시해 NUL 이 섞인 깨진 파일도 같다고 본다 · 못 읽으면 catch = 인자 없이.
        "`$rcSettings = Join-Path `$env:USERPROFILE '$rcRelQuoted'",
        "`$rcArgs = @(); try { if ((Test-Path -LiteralPath `$rcSettings -PathType Leaf) -and [Convert]::ToBase64String([System.IO.File]::ReadAllBytes(`$rcSettings)) -ceq '$MasterWakeSettingsB64') { `$rcArgs = @('--settings', `$rcSettings) } } catch { `$rcArgs = @() }",
        "& `$exe --dangerously-skip-permissions @rcArgs '$wakeQuoted'"
    ) -join "`r`n")
}
# ── 본부 자비스 RC 기동 설정(0.3.47 · 맥판 write_master_wake_settings 짝) ──
# 운영자 결정(11-23): RC 는 기본으로 켜져 있어야 한다 — 단, 본부 자비스(master)만.
#   설치기가 여는 master 좌석은 cys new-surface --cmd(wake.ps1) 라서 cys 가 자기가 claude 를 띄우는 기동(복원 포함)에만 붙이는 좌석 설정(--settings · RC 켬)이
#   닿지 않았다 ⇒ 설치·갱신 직후 master RC 꺼짐 · 다음 복원부터 켜짐(맥 VM 실측 · 같은 모양).
#   ⇒ 이 파일을 우리가 쓰고 wake.ps1·창 폴백의 claude 에 --settings 로 넘긴다. 명령줄 --settings 는 사용자 settings.json(seed 가 false 를 둔다)보다 위다.
#   ⛔사용자 settings.json 은 건드리지 않는다 · cso·worker 는 cys 가 띄우므로 이 길을 지나지 않는다.
#   쓰기 = 같은 폴더 임시 파일 → 바꿔 놓기(원자) · 폴더 없으면 만든다 · BOM 없는 UTF-8(JSON) · 이미 있으면 같은 내용으로 덮는다(재설치).
#   ⚠그 자리가 폴더면 실패로 보고, 옮긴 뒤 그 자리의 내용까지 대조한다 · 쓰는 쪽(wake.ps1 · 창 폴백)은 존재가 아니라 내용이 이 글자 그대로인가로 --settings 를 정한다(이종 검토 지적).
#   ⚠File.Replace 의 백업 칸에 $null 을 주면 PowerShell 이 빈 글자로 바꿔 넘겨 실패한다(맥 pwsh 실측) ⇒ [NullString]::Value.
$MasterWakeSettingsRel = '.cys\seat-settings\master-wake.json'
$MasterWakeSettingsJson = '{"remoteControlAtStartup": true}'
# 파일 바이트 정본 = 「JSON + LF」 UTF-8(BOM 없음)의 base64 — 쓰는 쪽(wake.ps1 · 창 폴백 · 쓰기 뒤 대조)이 이 값과 바이트로 대조한다(NUL·BOM·CRLF 도 다름 · Test-MasterWakeSettings).
$MasterWakeSettingsB64 = [Convert]::ToBase64String((New-Object System.Text.UTF8Encoding($false)).GetBytes($MasterWakeSettingsJson + "`n"))
function Test-MasterWakeSettings([string]$p) {   # → $true = 일반 파일이고 바이트가 「JSON + LF」 그대로(못 읽음 = $false)
    try {
        return ((Test-Path -LiteralPath $p -PathType Leaf) -and [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($p)) -ceq $MasterWakeSettingsB64)
    } catch { return $false }
}
function Write-MasterWakeSettings {   # → $true = 썼다 · $false = 못 썼다(wake 는 --settings 없이 종전대로 뜬다)
    $f = Join-Path $env:USERPROFILE $MasterWakeSettingsRel
    $tmp = $null
    try {
        $d = Split-Path -Parent $f
        [void][System.IO.Directory]::CreateDirectory($d)
        $tmp = Join-Path $d ('.master-wake.' + [guid]::NewGuid().ToString('N') + '.tmp')
        [System.IO.File]::WriteAllText($tmp, $MasterWakeSettingsJson + "`n", (New-Object System.Text.UTF8Encoding($false)))
        if (Test-Path -LiteralPath $f -PathType Container) { throw "자리가 폴더다: $f" }
        if (Test-Path -LiteralPath $f -PathType Leaf) { [System.IO.File]::Replace($tmp, $f, [NullString]::Value) } else { [System.IO.File]::Move($tmp, $f) }
        if (-not (Test-MasterWakeSettings $f)) { throw "옮긴 뒤 내용이 다르다: $f" }
        return $true
    } catch {
        Write-Log ('wake rc settings: write failed (wake without --settings): ' + $_.Exception.Message)
        if ($tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        return $false
    }
}

function Step-Wake {
    # 🔴**cys 에 넘기는 인자**는 ASCII 로만 쓴다(자리 여는 명령 · 창 이름).
    # 까닭(2026-09-05 실측): 우리말이 든 인자를 cys 에 넘겼더니 받는 쪽이 여섯 개의 깨진 글자로 읽고
    #   「알 수 없는 인자」라며 거절했다 — 그래서 창이 열리지 않았다.
    # ★그 규칙이 닿는 자리는 **cys 명령줄**이다. 첫 지시는 cys 를 지나지 않는다 —
    #   wake.ps1(BOM 파일) 안에 적혀 claude 에게 바로 가고, 이 창 폴백에서도 claude 의 인자로 바로 간다.
    #   그 길로 우리말이 온전히 가는 것은 이미 실측됐다: 0.3.21 이 같은 자리로 보낸 선언
    #   「너는 마스터다」가 2026-09-16 샌드박스에서 글자 그대로 모델에 닿았다(모델이 그 지시를 읽고 답했다).
    # 🔴2026-09-16 개정(정본 = master/reports/awaken-refusal/REPORT-awaken-refusal-2026-09-16.md)
    #   앞 판 문구 = `Read the file <파일> and do exactly what it says. Your first line must be the fixed line specified there.`
    #   그 문구가 거부를 불렀다 — 모델은 지령의 **내용**이 아니라 **요구의 형태**를 거절했다:
    #   ⑴읽어 보기 전에 그대로 실행하라(do exactly what it says) ⑵네 첫마디를 이 대본으로 하라(first line must be).
    #   같은 샌드박스·같은 세션·같은 80KB 주입에서 문구만 의뢰형으로 바꾸자 같은 모델이 같은 파일을 읽고 수행했다
    #   (2026-09-16 13:25 단일 변수 A/B 실측). ⇒ 통과시키는 문구가 아니라 **읽고 판단할 수 있게 사실을 주는 문구**로 바꾼다
    #   (팩 session-start.sh 가 2026-08-01 같은 사건에서 채택한 원칙과 같다).
    # ⛔첫 줄 「너는 마스터다」는 그대로 둔다 — 그것은 인사말이 아니라 **팩 훅의 선언 트리거**다
    #   (UserPromptSubmit → role-bootstrap.sh → 팩의 선언 감지 스크립트 `SUBJECT.{0,n}(마스터|master).{0,n}TERM`).
    #   그 줄을 빼면 동료 자리가 영영 서지 않는다(실측: 의뢰 문구 단독 = 감지기 rc 1 「선언 없음」).
    $firstPrompt = "install-jarvis 폴더의 install-directive.md($DirectiveFile) 를 읽고, 거기 적힌 준비 작업을 해 주세요."
    if ($Mode -eq 'dry') {
        Say '[9/10] (dry-run) 자비스를 띄우지 않았습니다.'
        Say "     (지금까지 사람 손이 필요했던 횟수: $($script:HumanHands)번)"
        [void](Invoke-StepFleet '')
        return
    }
    Say '[9/10] 자비스를 깨웁니다.'
    Say "     (지금까지 사람 손이 필요했던 횟수: $($script:HumanHands)번)"
    # 0.3.47: 본부 자비스 RC 기동 설정 — 아래 두 길(cys 안 wake.ps1 · 이 창 폴백) 모두 이 파일을 본다(Write-MasterWakeSettings 머리 주석).
    if (Write-MasterWakeSettings) { Write-Log ('wake rc settings: ' + (Redact (Join-Path $env:USERPROFILE $MasterWakeSettingsRel))) }
    $cli = if ($script:CysCli) { $script:CysCli } else { 'cys' }
    # 0.3.38(윈 결함 묶음 ⓓ): 창(GUI)을 여는 실행 파일이 없으면 **자리를 열지 않는다** — 창 없는 기기에 master 자리를 열면
    #   「cys 창의 master 자리에 입력해 주십시오」라는 수행할 수 없는 부탁으로 끝난다(09-30 노트북 · 10/10 rc=10 · 822초).
    #   ReachedWake 를 세우기 전이라 끝맺음의 원격 해결이 그대로 돈다(JCode 가 있으면 보고).
    if (-not (Get-CysAppExe)) {
        Write-Log 'wake: cys app exe not found - no seat opened'
        Say '[9/10] 프로그램 창을 열 파일이 없습니다.'
        Write-JCode 'J-APP-01' '창을 여는 프로그램 파일이 없습니다'
        # 다음에 할 일은 한 줄만 — 전송이 닿았으면 원격 해결을 기다리고, 아니면 다시 붙여넣기(같은 판 건너뛰기가 파일 셋을 다시 확인한다)
        #   ProgressLastOk = 바로 위 Write-JCode 가 보낸 9/10 fail 전송의 결과(Write-JCode 안에서 Send-Progress … 'fail' 을 부른다).
        if ($script:ProgressLastOk) { $script:NextStep = '자비스 운영팀에 자동으로 알렸습니다. 창을 닫지 말고 잠시 기다려 주세요.' }
        else { $script:NextStep = '설치 한 줄을 다시 붙여넣으시면 프로그램 파일을 처음부터 다시 확인합니다.'; $script:ShowRerun = $true }
        return
    }
    # v0.3.29: 창 이름을 넘기지 않는다 — cys 가 역할대로 「번호 · master」로 짓는다(재시작 뒤 이름과 같게).
    # 여는 명령에 문장을 실으면 안 된다(2026-09-05 두 번 실측).
    #   1차 = 우리말이 깨져 「알 수 없는 인자」 · 2차 = 명령 안의 따옴표가 벗겨져 문장이 조각나
    #   그 조각 하나가 「알 수 없는 인자」로 갔다. 두 번 다 원인은 「문장을 인자로 넘긴 것」이다.
    # ⇒ 문장은 파일에 넣고, 여는 명령은 그 파일 하나만 가리킨다.
    # ★자리를 열기 **전에** 기준선을 찍는다(2차 검토 N2). 이 줄이 자리 여는 줄보다 뒤에 오면
    #   우리가 만든 master 자리까지 기준선에 들어가 영영 안 세어진다.
    # ★지난 설치가 남긴 표지를 먼저 치운다 — 남아 있으면 이번 마스터 자리가 아무 일도 안 해도 「시작했다」로 읽힌다.
    #   (시각 검사도 함께 두지만, 지우는 쪽이 먼저다 — 검사 하나에만 기대면 그 검사가 눈이 멀 때 거짓 초록이 된다.)
    Clear-MasterMark
    Move-OldRound
    # ★데몬의 자동 복원이 끝나기(또는 지난 master 자리가 되살아나기)를 기다린 **뒤에** 기준선을 찍고 자리를 연다(Wait-AutoRestoreSettled 머리 주석).
    [void](Wait-AutoRestoreSettled $cli)
    Set-FleetBaseline $cli
    $wakeFile = Join-Path $JarvisHome 'wake.ps1'
    # 앞 단계에서 자리 잡기가 끝나지 않았으면 cys 안에 창을 열 수 없다.
    # 시도해 봐야 실패 줄만 하나 더 보이므로, 사유를 말하고 바로 이 창에서 띄운다.
    if ($script:BlockedStep) {
        Say "     ($($script:BlockedStep) 이(가) 끝나지 않아 cysr 안에는 아직 열 수 없습니다. 이 창에서 띄웁니다.)"
    } elseif (Get-Command $cli -ErrorAction SilentlyContinue) {
        # 이 파일은 우리가 쓰고 우리가 부른다. 안에서는 따옴표를 마음껏 쓸 수 있다 —
        # 벗겨질 자리(다른 프로그램의 인자)를 지나지 않기 때문이다.
        # 🔴첫 각성은 자동이다(2026-09-15 결정 · 사람이 치던 「너는 마스터다」 한마디를 없앤다).
        #   선언은 **자비스를 띄울 때 넘기는 첫 프롬프트의 첫 줄**에 싣는다.
        #   ⛔창에 글을 밀어 넣는 길(cys send)은 쓰지 않는다 — 자비스가 그것을 기계 배달로 보고 동료를 부르지 않는다
        #     (2026-09-05 4회차 실측). 첫 프롬프트는 배달 기록에 없어 선언으로 읽힌다(팩 v0.14.36 판정기 2026-09-15 실측).
        #   ★선언은 문장에 섞지 않고 **그 자체 한 줄**로 둔다 — 둘째 줄이 종전 지침 읽기다.
        #   ★우리말은 이 파일(BOM) 안에만 있다 — 여는 명령(다른 프로그램의 인자)에는 여전히 한 글자도 없다.
        #   이것이 닿았는지는 여기서 단정하지 않는다 — [10/10] 이 동료 자리가 서는지로 잰다.
        $wakePrompt = $FleetTrigger + "`n" + $firstPrompt
        # 경로에 작은따옴표가 있으면(사용자 이름 등) 문자열이 거기서 닫혀 wake.ps1 이 안 돈다 ⇒ 두 번 써서 글자로 남긴다(2026-09-15 검토 지적 채택).
        $wakeQuoted = $wakePrompt -replace "'", "''"
        # 본문(환경값 두 개 · .exe 먼저 고르기 · 첫 프롬프트) = Get-WakeBody(위) 한 곳.
        $wakeBody = Get-WakeBody $wakeQuoted
        try {
            # 5.1 이 우리말을 안 깨뜨리려면 이 파일에는 BOM 이 있어야 한다(.ps1 은 우리 자신과 같은 규칙).
            $enc = New-Object System.Text.UTF8Encoding($true)
            [System.IO.File]::WriteAllText($wakeFile, $wakeBody, $enc)
        } catch {
            Say "     여는 파일을 쓰지 못했습니다: $($_.Exception.Message)"
        }
        # 여는 명령에는 따옴표가 하나도 없다 ⇒ 경로에 공백이 있으면 그대로 조각난다.
        # 그때는 짧은 이름(8.3)을 얻어 쓰고, 그것도 없으면 이 길을 포기하고 창 폴백으로 간다.
        $wakeArg = $wakeFile
        if ($wakeArg -match ' ') {
            try {
                $fso = New-Object -ComObject Scripting.FileSystemObject
                $short = $fso.GetFile($wakeFile).ShortPath
                if ($short -and ($short -notmatch ' ')) { $wakeArg = $short }
            } catch { }
        }
        $cmd = "powershell -ExecutionPolicy Bypass -File $wakeArg"
        # 조각날 것이 뻔한 명령은 아예 보내지 않는다 — 보내면 원인이 한 겹 더 늘어난다.
        if (($wakeArg -match ' ') -or -not (Test-Path $wakeFile)) {
            Say '     여는 파일의 경로를 쓸 수 없어 cysr 안에서는 열지 못합니다. 이 창에서 띄웁니다.'
            Write-Log "wake path unusable: $wakeArg"
            $ref = ''
        } else {
            # 「무엇을 띄우는지」 칸은 그 칸이 있는 판본에서만 붙인다 — 없는 판본에 붙이면
            # 모르는 인자라며 거절당해 자리 자체가 안 열린다(조건을 둔 유일한 까닭이다).
            # ⚠맥판은 이 두 줄을 함수 하나로 묶었는데, 이쪽은 검사 축이 「못 쓸 경로 판정 뒤에
            #   이 줄이 온다」를 줄 순서로 재기 때문에 부르는 자리에 그대로 둔다(같은 동작·다른 모양).
            # 성공 = 종료 코드 0 **그리고** 답에 surface: — 실패한 답의 글에 그 글자가 섞여도 성공으로 읽지 않는다(검토 지적 · D1).
            #   앞 명령의 종료 코드가 남아 있으면 성공으로 읽힌다 ⇒ 부르기 바로 전에 비운다.
            if (Test-CysAgentFlag) {
                $global:LASTEXITCODE = -1
                $ref = Invoke-WithCysTxnEnv { (& $cli new-surface --role master --cwd $JarvisHome --agent claude --cmd $cmd 2>&1) -join '' }
            } else {
                $global:LASTEXITCODE = -1
                $ref = Invoke-WithCysTxnEnv { (& $cli new-surface --role master --cwd $JarvisHome --cmd $cmd 2>&1) -join '' }
            }
            $seatRc = $global:LASTEXITCODE
            if ($seatRc -ne 0) { $ref = 'rc=' + $seatRc + ' ' + $ref }
        }
        if ($null -ne $seatRc -and $seatRc -eq 0 -and $ref -match 'surface:') {
            Say "     cysr 안에서 자비스를 열었습니다 ($ref). cysr 창에서 이어서 이야기하십시오."
            # 깨우기가 **성공한 뒤에만** 세운다(검토 지적 · D1 기각) — 깨우기가 실패한 끝은 원격 해결이 돈다
            $script:ReachedWake = $true
            Send-Progress '9/10' 'end' $null 'wake:cys-seat' $null
            $m = [regex]::Match($ref, 'surface:\d+')
            $script:WakeRef = $(if ($m.Success) { $m.Value } else { '' })
            # 0.3.38(ⓓ): 창을 띄운다 — **자리를 연 뒤에만**(앞에 띄우면 앱이 저장된 배치로 master 자리를 먼저 되살려 여는 명령이 거절될 수 있다).
            #   이미 떠 있으면 앞으로만 가져온다(Start-CysAppWindow). 결과는 기록만 — 판정에 쓰지 않으므로 기다리지 않는다(느린 첫 실행에 사람을 세워 두지 않는다).
            $appState = Start-CysAppWindow
            Write-Log ('wake: app window ' + $appState)
            # 창이 열렸으면 곧바로 동료들을 부른다. 여기서 부르는 까닭 = 아래 폴백(이 창에서 자비스를
            # 띄우는 길)로 내려가면 그 순간부터 이 스크립트는 자비스 화면에 갇혀 다음 줄을 못 간다.
            [void](Invoke-StepFleet $script:WakeRef)
            return
        }
        # 왜 못 열었는지를 기록 파일에 남긴다. 이 값이 없으면 다음에도 원인을 모른다.
        Write-Log "new-surface failed: $ref"
        # 🔴이미 살아 있는 지휘 자리가 있다는 답이면 **두 번째 자비스를 띄우지 않는다**(위 Test-SeatClaimDenied 머리 주석).
        #   여기서 끝맺는 까닭 = 아래 폴백은 이 창을 자비스에게 넘겨 [10/10] 도, 끝맺음 한 줄도 오지 않게 한다.
        if (Test-SeatClaimDenied $ref) {
            Write-Log ('seat claim denied: ' + $ref)
            Say ''
            Say '     자비스는 이미 열려 있는 cysr 앱 안에 있습니다 — 여기서 또 띄우지 않습니다.'
            $appState = Start-CysAppWindow
            if ($appState -eq 'raised') { Say '     cysr 앱 창을 앞으로 가져왔습니다.' }
            elseif ($appState) { Say '     cysr 앱을 띄웠습니다.' }
            # 재설치·갱신이면 앱이 옛 자리를 들고 있다 — 새 판으로 도는 자리는 재시작 뒤에 선다.
            #   앱의 [재시작] 을 사람 대신 누른다(같은 명령) — 되면 알림 1줄, 안 되면(옛 cys·실패) 종전 안내 1클릭으로 돌아간다.
            # v0.3.30(②): [8/10] 에서 이미 새 데몬이 섰으면(Get-RotatePlan skip:*) rotate 를 또 부르지 않는다 —
            #   09-21 18:19 윈 실기는 방금 되살아난 자리 위에서 rotate 를 불러 360초를 다 쓰고 [재시작] 1클릭을 부탁했다.
            if ($script:RotatePlan -like 'skip:*') {
                Write-Log ('reinstall rotate skipped: plan=' + $script:RotatePlan + ' pid ' + $script:DaemonPidBefore + '->' + $script:DaemonPidAfter)
                $rotateParts = @('skipped-restarted', '', '자비스가 새 판으로 이미 다시 깨어났습니다.')
            } else {
                $rotateParts = @((Get-CysRotateState $cli) -split "`t", 3)
            }
            $rotateState = $rotateParts[0]
            $rotateRc = if ($rotateParts.Count -gt 1) { $rotateParts[1] } else { '' }
            $rotateNote = if ($rotateParts.Count -gt 2) { $rotateParts[2] } else { '' }
            Write-Log ('reinstall rotate: ' + $rotateState)
            # v0.3.36(F13 · 맥 짝 같은 자리): 한 화면에 「무엇을 해 주세요」와 「다음에 할 일: 없습니다」가 함께 나왔다
            #   (재시작 실패 · 복원 보류 · 앱 못 띄움). ⇒ 위 줄들은 **있었던 일**만 말하고, 사람이 할 일은 끝맺음의 「다음에 할 일」 한 줄에만 둔다.
            if ($rotateState -eq 'ok' -or $rotateState -eq 'observed-ok' -or $rotateState -eq 'held' -or $rotateState -eq 'skipped-restarted') {
                # 사후 알림 = rotate 가 스스로 쓴 마지막 줄 그대로(맥 짝) · 생략이면 「이미 다시 깨어났습니다」 1줄
                #   held 는 rotate 알림 줄(부탁이 든 원문)을 찍지 않는다 — 부탁은 「다음에 할 일」 한 줄에만(맥 짝).
                if ($rotateNote -and $rotateState -ne 'held') { Say ('     ' + $rotateNote) } else { Say '     자비스를 새 판으로 다시 깨웠습니다.' }
                if ($rotateRc -eq '21') { Say '     저장 확인 일부 미완 — 대화는 복원됨' }
                # 25 = 새 데몬은 섰고 복원만 덜 됐다(창 60초를 더 보고도) — [재시작] 을 또 누르게 하지 않는다.
                if ($rotateState -eq 'held') { Say '     일부 창의 복원이 끝나지 않았습니다.' }
                if (-not $appState) { Say '     cysr 앱을 자동으로 띄우지 못했습니다.' }
                Say '[10/10] 설치는 여기까지 끝났습니다. 이 창은 닫으셔도 됩니다.'
                if ($rotateState -eq 'held') {
                    if ($appState) { $script:NextStep = 'cysr 앱에서 자비스 창이 모두 열려 있는지 확인해 주세요. 그다음 그 창에서 자비스와 이어서 이야기하시면 됩니다.' }
                    else { $script:NextStep = '바탕화면의 cysr 아이콘을 눌러 실행한 뒤, 자비스 창이 모두 열려 있는지 확인해 주세요.' }
                } elseif ($appState) { $script:NextStep = '없습니다 — cysr 앱 창에서 자비스와 이어서 이야기하시면 됩니다.' }
                else { $script:NextStep = '바탕화면의 cysr 아이콘을 눌러 실행해 주세요. 그 창에서 자비스와 이어서 이야기하시면 됩니다.' }
            } else {
                # 22 데몬 교체 · 23 새 데몬 무응답 · 24 팩 반영 = 도중에 멈춘 실패 — 앱이 다음 기동에 다시 시도한다(맥 짝).
                if ($rotateState -in @('fail-22', 'fail-23', 'fail-24')) { Say '     자동 재시작을 끝내지 못했습니다.' }   # 0.3.36: 처방은 「다음에 할 일」 한 가지만(맥 짝)
                # 자동 실행이 실패한 이 갈래에서만 사람 손을 부탁한다(설계 원칙: 손 0 이 기본 · 안내는 실패한 갈래에서만 1줄 = 「다음에 할 일」).
                if (-not $appState) { Say '     cysr 앱을 자동으로 띄우지 못했습니다.' }
                # 설치 자체는 끝났다 — 「끝났습니다 · 할 일 없음」 대신 남은 한 가지를 말한다(단계 표지 [10/10] 은 B9 그대로).
                Say '[10/10] 설치 파일은 모두 자리를 잡았습니다. 자비스를 새 판으로 깨우는 일 하나만 남았습니다.'
                if ($appState) { $script:NextStep = '앱 오른쪽 위의 [재시작] 을 한 번 눌러 주세요. 그러면 자비스가 새로 깨어납니다.' }
                else { $script:NextStep = '바탕화면의 cysr 아이콘을 눌러 실행한 뒤, 앱 오른쪽 위의 [재시작] 을 한 번 눌러 주세요. 그러면 자비스가 새로 깨어납니다.' }
            }
            # v0.3.32(B9 · 【관측】 progress.tsv sLqY6Au1 22:18:15 = 10/10 end 는 서버에 **도착해 있었다**):
            #   이 갈래는 화면에 [10/10] 줄이 없어서, 뒤에 나가는 설치 끝 증거(post-install)가 「마지막 [n/10]」(Get-CurrentStep)을 따라
            #   9/10 으로 붙었다 ⇒ 서버 목록의 마지막 행이 9/10 으로 보였다. 끝맺음 줄에 [10/10] 을 달아 단계를 사실대로 둔다(위 두 갈래 모두).
            $script:ReachedWake = $true
            $script:ShowRerun = $false
            # 끝을 서버도 알아야 한다 — 앞 판은 이 갈래에서 9/10·10/10 이 통째로 비어, 실기 기록만 보고는
            #   「설치 창에서 멈췄다」와 「앱으로 넘겼다」를 가를 수 없었다(09-21 07:30).
            Send-Progress '9/10' 'end' $null ('wake:claim-denied app=' + $(if ($appState) { $appState } else { 'none' })) $null
            Send-Progress '10/10' 'start' $null 'awaken:claim-denied' $null
            Send-Progress '10/10' 'end' $null ('awaken:app-' + $(if ($appState) { $appState } else { 'none' }) + ' rotate=' + $rotateState) $null
            # v0.3.29: 첫 설치와 같은 끝 증거(post-install|10/10)를 재설치에도 보낸다(맥 09-21 맥 VM 재설치 실기 · 짝) — 재설치 표식을 싣는다.
            Send-PostInstallEvidence $cli (Get-MasterSeatRef $cli) 'reinstall'
            return
        }
        # v0.3.32(C2 · 09-21 22:2x 윈 실기 사진): 프로그램이 답한 원문(영문)은 **자리 선점이 아닐 때만** 화면에 보인다 —
        #   앞 판은 이 두 줄이 선점 판정보다 앞에 있어 「error: claim_denied: …」 영문이 정상 갈래에서도 창에 찍혔다(맥은 이미 이 순서).
        #   선점 갈래의 원문은 위 Write-Log 두 줄(자리 열기 실패 기록 · 선점 기록)이 bootstrap.log 에 남긴다.
        Say '     cysr 안에서 열지 못했습니다. 프로그램이 답한 내용은 이렇습니다:'
        foreach ($ln in ($ref -split "`n")) { if ($ln.Trim()) { Say "       $ln" } }
        # 그래도 길은 두 갈래로 남긴다.
        #  (1) 이 창에서 바로 띄운다 — 지금 바로 쓸 수 있다.
        #  (2) cys 창에서 마무리하고 싶으시면 칠 줄을 인쇄해 둔다.
        Say ''
        Say '     cysr 창 안에서 이어서 하고 싶으시면, cysr 을 열고 그 안에서 아래 한 줄을 입력해 주십시오:'
        Say "       $cmd"
        Say ''
        Say '     지금은 이 창에서 바로 띄웁니다.'
    }
    Set-Location -Path $JarvisHome -ErrorAction SilentlyContinue
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        Send-Progress '9/10' 'end' $null 'wake:no-claude' $null
        Say '[9/10] 자비스를 띄우지 못했습니다 — 클로드 명령을 찾지 못했습니다.'
        Say '     PowerShell 창을 새로 열고 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        $script:ShowRerun = $true
        return
    }
    try {
        # 깨우기가 **성공한 뒤에만**(자비스가 떠서 정상으로 끝났다 = 종료 코드 0) 원격 해결을 막는다 — 못 떴으면 원격 해결이 돈다(검토 지적 · D1 기각)
        #   앞 명령의 종료 코드가 남아 있으면 「성공」으로 읽힌다 ⇒ 부르기 전에 비운다
        $global:LASTEXITCODE = -1
        # 🔴2026-09-15 개정(윈 2차 재설치 실기) — 이 창에서 띄울 때도 선언을 첫 줄로 함께 넘긴다(cys 안에서 여는 wake.ps1 과 같은 두 줄).
        #   앞 판은 지침 읽기 한 줄만 넘겨, 이 길로 온 자비스에게는 「너는 마스터다」가 없었다.
        #   claude 가 .cmd 래퍼로 풀리면 cmd.exe 가 인자 속 줄바꿈에서 명령을 끊는다 ⇒ wake.ps1 과 같이 실행 파일(.exe)을 먼저 고른다.
        $fallbackPrompt = $FleetTrigger + "`n" + $firstPrompt
        $fallbackExe = @(Get-Command claude -CommandType Application -ErrorAction SilentlyContinue | Where-Object { $_.Extension -eq '.exe' })[0]
        $fallbackExe = if ($fallbackExe) { $fallbackExe.Source } else { 'claude' }
        # ★이 줄 뒤로 이 창은 자비스 것이다 — 끝 전송은 **여기가 마지막 기회**다.
        Send-Progress '9/10' 'end' $null 'wake:window-fallback' $null
        # 0.3.36: 이 창 폴백도 wake.ps1(Get-WakeBody)과 같은 환경값 두 개 — 키가 없을 때만 · 이 프로세스 범위만(사용자 환경 영구 기록 금지).
        if (-not (Test-Path Env:CLAUDE_CODE_EFFORT_LEVEL)) { $env:CLAUDE_CODE_EFFORT_LEVEL = 'high' }
        if (-not (Test-Path Env:CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION)) { $env:CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION = 'false' }
        # 1.1.8 U5: 이 창은 이제 자비스 것이다 — 자비스가 도는 내내 잠금을 쥐거나 토큰 env 를 물려주지 않게 띄우기 직전에 놓는다
        Unlock-CysTxn
        if ($script:CysTxnLock) { Say '     (자비스의 새 판 바꾸기 자리를 아직 정리하지 못해, 이 창의 자비스를 닫을 때까지 자동 새 판 바꾸기는 기다립니다.)' }   # 3판(N5): 묘비 실패 = 쥔 채
        # 0.3.47: 이 창의 자비스도 본부 master 다 — wake.ps1 과 같이 RC 설정 파일의 내용이 우리 글자 그대로일 때만 --settings(Write-MasterWakeSettings 머리 주석).
        $rcSettings = Join-Path $env:USERPROFILE $MasterWakeSettingsRel
        $rcArgs = @(); if (Test-MasterWakeSettings $rcSettings) { $rcArgs = @('--settings', $rcSettings) }
        & $fallbackExe --dangerously-skip-permissions @rcArgs $fallbackPrompt
        if ($global:LASTEXITCODE -eq 0) { $script:ReachedWake = $true }
    } catch {
        Say "[9/10] 자비스를 띄우지 못했습니다: $($_.Exception.Message)"
        Say '     PowerShell 창을 새로 열고 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        $script:ShowRerun = $true
        return
    }
    # 이 함수의 값은 아무도 쓰지 않는다. 값을 돌려주면 화면에 숫자 한 줄로 새어 나온다(실측 09:3x).
    return
}

# ── 하는 일 10 — 첫 함대 부르기 ───────────────────────────────────
# 자비스는 「너는 마스터다」라는 말을 들어야 깨어나 동료를 부른다.
# 🔴2026-09-15 결정 — 그 말을 사람이 치지 않는다. [9/10] 이 자비스를 띄울 때 첫 프롬프트의 첫 줄로 함께 넘긴다.
#   (09-05 판의 「사람이 직접 친다」 부탁은 폐지됐다 · 사용자가 편해야 한다가 최고 원칙이다.)
# 우리가 하는 일 = ⑴동료 자리가 서는지 **실제로 보고**(최대 7분) ⑵서면 「깨어났습니다」 ⑶안 서면 그때만 사람에게 부탁한다.
#   ★「보냈다」로 성공을 말하지 않는다 — 자식 좌석(cso·worker)이 선 것이 곧 선언이 들어갔다는 증거다.
#     안 섰는데 「깨어났습니다」라고 하면 사용자는 창을 닫고 자비스는 영영 혼자 남는다.
$FleetTrigger = '너는 마스터다'
# ── 마스터 각성 판정(2026-09-16) ────────────────────────────
# 🔴앞 판의 판정(`Test-DeclarationSeen`)은 **master 자리를 한 글자도 보지 않았다** — 「master 자리가 아닌 역할이
#   하나라도 살아 있으면 참」이었다. 그런데 자식 자리는 마스터의 순종과 **무관한 경로로도 선다**
#   (cys 가 켜질 때 지난 편성 기록을 보고 `formation-heartbeat` 가 자동 복구한다 · [8/10] 주석 참조).
#   ⇒ 2026-09-16 샌드박스에서 마스터 자리가 첫 지시를 **거절한 그 순간에도** 화면은 「함대가 섰습니다 ·
#     자비스가 깨어났습니다」를 찍었다. 판정의 증거가 판정 대상과 인과적으로 끊겨 있었다.
# ★그래서 마스터 자리를 **직접 잰다**. 축은 둘이고, 둘 다 우리가 만들지 않는 것이다:
#   ⑴그 자리 클로드의 세션 기록(jsonl)에 **답 레코드 ≥1** = 「지시를 받고 말을 했다」
#   ⑵지침의 **첫 준비 작업**이 쓰는 표지 파일 = 「받은 뒤 실제로 일을 시작했다」
#   ⑴∧⑵ 일 때만 「깨어났습니다」라고 말한다. 셋으로 갈리는 답을 한 칸에 담지 않는다(아래 Confirm-MasterAwake).
# ⚠이 축이 새로 만드는 실패 모드 = 「표지를 못 썼다」(권한·경로). 그래서 ⑴만 참인 칸의 문구는
#   원인을 **단정하지 않고 둘 다 적는다**(거절했거나 표지를 쓰지 못했거나). 거짓 적색을 거짓 초록으로 바꾸지 않는다.
$MasterMarkName    = 'awake-master.ok'   # 지침의 준비 작업 1번이 만드는 표지(우리가 만들지 않는다)
$MasterAwakeCapSec = 120                 # 첫 관측 상한(지시서 지정) · 시험이 줄여 쓴다
$MasterAwakePollSec = 3
$MasterRetryCapSec = 60                  # 재시도 뒤 다시 재는 상한
$MasterRetryMax    = 1                   # 재시도는 **한 번**뿐이다(같은 문구를 되풀이해 밀어붙이지 않는다)
# 재시도 보충 한 줄의 **정본**(이 한 자리 · 시험은 이 줄을 읽어 쓴다 — 사본을 두지 않는다).
#   🔴2026-09-17(c2 · 09-16 22:3x 판정 A · H-M2 근본): 앞 판은 이 자리에 우리말 장문을
#   두고 있었다 — H-M2(우리말 장문을 창에 밀어 넣는 층의 인코딩 축)는 윈도우에도 똑같이 있는 위험이라,
#   맥판 sh MASTER_RETRY_MSG(bootstrap.sh 3513)와 **글자까지 같은 한 문구**로 맞춘다(번역문 아님).
$MasterRetryMsg = 'The earlier request asks you to read install-directive.md, judge it yourself, and then do the preparation tasks. If it looks fine, please start with preparation task 1 (create the marker file). If you decide not to, write the reason in one line.'
$FleetRoles   = @('master', 'cso', 'worker')   # 이 기계에서 세울 수 있는 역할(리뷰어 둘은 고르기 나름)
$FleetPollSec   = 2    # 자리 목록을 몇 초마다 보는가(시험이 줄여 쓴다) · 종전 5초(installer-speed-pin-0320 — 먼저 보고 나서 기다린다)
$FleetAwakeTries = 210 # 2초 × 210 = 420초(7분). 옛 240초(4분)에 팩 자원 게이트 재측정 상한(1.0.2 A2 · load 트립 시 30s×6=180s)을 더해 늘림(c9 · 2026-09-18). 사람 손 없이 동료가 서기를 기다리는 상한.
#   🔴90초였다가 올렸다(2026-09-15 윈 실기) — 자비스의 첫 턴(지침 읽기 + 점검)이 1분 13초 넘게 걸려, 90초가 먼저 끝나
#     폴백 카드가 뜬 뒤에 사람이 아무것도 안 쳤는데 함대가 섰다(카드는 순수 오발 · 손 계수가 거짓으로 늘었다).
$FleetWaitTries = 180  # 2초 × 180 = 6분. (자동이 안 닿았을 때) 사람이 창을 찾아 한 문장 치기에 넉넉한 시간.
# 🔴🔴**이전 설치의 좌석을 이번 선언으로 세지 않는다**(2차 검토 N2 확정 2026-09-10).
#   앞 판은 전역 목록에서 **역할 이름만** 셌다. 그러면 지난 설치의 master·cso·worker 가 아직 살아
#   있는 기계에서는 사람이 **아무 선언도 하지 않았는데** 첫 폴링에 세 역할이 다 차서
#   「함대가 섰습니다」로 끝난다 — 새로 연 자비스는 깨어 있지도 않다.
#   ⇒ 자리를 열기 **전에** 목록을 찍어 두고(기준선), 그 뒤 **새로 생긴 자리만** 센다.
# 🔴🔴**기준선을 못 찍었으면 세는 것 자체를 하지 않는다**(3차 검토 N2 확정 2026-09-10 · 관리자 결정).
#   기준선은 「이번 설치의 자리」와 「지난 설치의 자리」를 가르는 **유일한 근거**다. 그 조회가 실패해
#   빈 집합이 되면, 다음 조회에 보이는 **옛 좌석 전부가 새 좌석으로** 읽힌다 ⇒ 사람이 아무 말도
#   하지 않았는데 첫 폴링에 「함대가 섰습니다」로 끝난다.
#   ★빈 집합은 「아무것도 없었다」가 아니라 **「못 물어봤다」**일 수 있다. 그 둘을 한 칸에 담으면
#     실패가 곧 거짓 성공이 된다.
#   ⇒ 실패면 **계산하지 않고 모른다고 말한다**(unknown 게이트).
$script:BaselineSurfaces = @()
$script:BaselineOk = $false
function Get-SurfaceIds {
    param([string]$Cli)
    $out = (Invoke-CysProbe $Cli @('list')) -join "`n"
    $ids = @()
    foreach ($m in [regex]::Matches($out, 'surface:\d+')) { $ids += $m.Value }
    return ($ids | Sort-Object -Unique)
}
function Set-FleetBaseline {
    param([string]$Cli)
    $script:BaselineOk = $false
    $script:BaselineSurfaces = @()
    $script:ChildAwakeSince = [datetime]::UtcNow   # 자식 자리 세션 기록은 이 시각 뒤에 생긴 것만 센다
    try {
        $global:LASTEXITCODE = 0
        $out = (Invoke-CysProbe $Cli @('list')) -join "`n"
        if ($LASTEXITCODE -ne 0) { throw ('cys list 가 ' + $LASTEXITCODE + ' 로 끝났습니다') }
        $ids = @()
        foreach ($m in [regex]::Matches($out, 'surface:\d+')) { $ids += $m.Value }
        $script:BaselineSurfaces = @($ids | Sort-Object -Unique)
        $script:BaselineOk = $true
        Write-Log ('fleet baseline surfaces: ' + ($script:BaselineSurfaces -join ' '))
    } catch {
        Write-Log ('fleet baseline FAILED: ' + $_.Exception.Message + ' -> 좌석 판정 안 함')
    }
}
# 🔴🔴**데몬이 지난 자리를 되살리는 동안 master 자리를 열지 않는다**(0.3.50 · 맥판 wait_auto_restore_settled 짝 · 맥 VM rc3 실기 11-25).
#   [8/10] 이 데몬을 새로 띄우면 데몬은 지난 자리를 명부 순서대로 하나씩 되살린다(자리마다 각성 확인 · 한 자리 10초 남짓).
#   그 도중에 기준선을 찍고 master 자리를 열면, 뒤이어 오는 데몬의 master 되살리기가 거절돼 옛 master 대화(--resume)가 사라진다
#   (맥 rc3 링: 06:50:08 worker 되살림 → 06:50:10 설치기 새 master → 06:50:18 되살리기 role.claim_denied).
#   윈 rc3 는 순서가 달라 피했을 뿐 같은 자리다 ⇒ 맥과 같은 끝 조건:
#   ⓐ 단계(cys status --json 의 daemon.auto_restore)가 running·retry_wait·held 가 아님(칸 없음·못 읽음 = 기다리지 않음 = 종전)
#   ⓑ 살아 있는 master 자리가 보임(이어 여는 자리는 claim_denied → 이어 받기 갈래) ⓒ 상한 $RestoreSettleCapSec(= cys rotate 복원 대기 기본 120s) → 종전대로 연다.
$RestoreSettleCapSec = 120
$RestoreSettlePollSec = 1
function Get-AutoRestorePhase([string]$Cli) {
    # running|retry_wait|held|done|off · 칸 없음(옛 cys) = '' · 조회 실패(상한·rc≠0 = Invoke-CysCapped 가 $null) = '?'(맥 짝 · 독립 검증 N3)
    $o = Invoke-CysCapped $Cli 'status --json' $DaemonProbeCapMs
    if ($null -eq $o) { return '?' }
    $m = [regex]::Match([string]$o, '"auto_restore"\s*:\s*"([a-z_]*)"')
    if ($m.Success) { return $m.Groups[1].Value }
    return ''
}
function Wait-AutoRestoreSettled([string]$Cli) {
    # $true = 끝남(ⓐ·ⓑ) · $false = 상한(ⓒ) · 화면 줄은 실제로 기다릴 때만 한 줄
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $polls = 0; $said = $false; $fails = 0
    while ($true) {
        $ph = Get-AutoRestorePhase $Cli
        $secs = [int]$sw.Elapsed.TotalSeconds
        # 조회 실패 한 번으로 끝내지 않는다 — **연속 3번**일 때만 끝(맥 짝 · 독립 검증 N3)
        if ($ph -eq '?') {
            $fails++
            if ($fails -ge 3) { Write-Log "auto-restore wait: settled phase=unreadable fails=$fails polls=$polls waited=${secs}s"; return $true }
            if ($secs -ge $RestoreSettleCapSec) { Write-Log "auto-restore wait: cap ${RestoreSettleCapSec}s phase=unreadable polls=$polls -> open seat anyway"; return $false }
            $polls++; Start-Sleep -Seconds $RestoreSettlePollSec; continue
        }
        $fails = 0
        if (@('running', 'retry_wait', 'held') -notcontains $ph) {
            Write-Log ("auto-restore wait: settled phase=" + $(if ($ph) { $ph } else { 'unknown' }) + " polls=$polls waited=${secs}s")
            return $true
        }
        $mref = Get-MasterSeatRef $Cli
        if ($mref) {
            Write-Log "auto-restore wait: master restored ($mref) phase=$ph polls=$polls waited=${secs}s"
            return $true
        }
        if ($secs -ge $RestoreSettleCapSec) {
            Write-Log "auto-restore wait: cap ${RestoreSettleCapSec}s phase=$ph polls=$polls -> open seat anyway"
            return $false
        }
        if (-not $said) {
            Say ("     cysr 이 지난 자비스 창들을 되살리는 중입니다 — 끝나기를 기다립니다(최대 " + [int]($RestoreSettleCapSec / 60) + "분).")
            $said = $true
        }
        $polls++
        Start-Sleep -Seconds $RestoreSettlePollSec
    }
}
function Get-LiveRoles {
    param([string]$Cli)
    $out = (Invoke-CysProbe $Cli @('list')) -join "`n"
    $live = @()
    foreach ($ln in ($out -split "`n")) {
        if (-not $ln) { continue }
        $mid = [regex]::Match($ln, 'surface:\d+')
        # 자리 번호가 없는 줄(경고·오류 글 — 목록 조회는 오류 출력도 섞어 받는다)은 자리가 아니다 ⇒ 역할 글자를 찾지 않는다(2026-09-15 검토 지적 채택).
        if (-not $mid.Success) { continue }
        # 기준선에 있던 자리는 **이번 설치의 것이 아니다** — 세지 않는다.
        if ($script:BaselineSurfaces -contains $mid.Value) { continue }
        foreach ($r in $FleetRoles) {
            if ($live -contains $r) { continue }
            # 목록의 role 칸은 role=master · role=worker-2 처럼 나온다. 앞부분이 맞으면 그 역할로 센다.
            # 칸 경계(줄 머리·탭·공백) 뒤의 role= 만 센다 — 낱말 속에 붙은 「role=」 글자는 세지 않는다.
            if ($ln -match ("(^|\s)role=" + [regex]::Escape($r) + "(\s|-|$)")) { $live += $r }
        }
    }
    return $live
}
# 🔴🔴**「선언됐다」의 근거를 바꾼다**(1차 검토 BLOCK ③ 확정 2026-09-10).
#   앞 판은 「목록에 role=master 가 있으면 사람이 선언한 것」으로 봤다. **그 축은 처음부터 거짓이었다** —
#   ★master 좌석을 만든 것은 사람이 아니라 **우리 자신**이다(바로 위에서 role=master 자리를 연다).
#   그래서 사람이 아무것도 치지 않아도 화면은 「부르는 중 · 사람이 하실 일 없습니다」라고 말하고,
#   끝에는 「그 한마디는 들어갔습니다」라고 단정했다 ⇒ **선언이 영영 안 일어나고 6분을 버린다.**
#   앞 판이 고치려던 사고(이미 친 사람에게 또 치라고 함)를 **정반대 방향으로 되풀이**한 셈이다.
#   ⇒ 근거 = **자식 좌석의 출현**. cso·worker 는 자비스가 선언을 듣고 나서야 부른다 —
#     우리는 그것들을 만들지 않는다. 하나라도 서면 그 한마디는 확실히 들어간 것이다.
#   ⚠뒤집어 말하면: 자식이 하나도 없으면 **선언 여부를 우리는 모른다.** 모를 때는 단정하지 않고
#     「아직 치지 않으셨다면」이라는 조건문으로 말한다(그것이 원래 문구가 맞았던 이유다).
function Test-DeclarationSeen($live) {
    foreach ($r in @($live)) { if ($r -ne 'master') { return $true } }
    return $false
}
# 기다리는 동안 설치 창에 친 글자는 콘솔 입력 버퍼에 쌓였다가, 설치가 끝나면 PowerShell 이 명령으로 읽는다
#   (예: 카드를 보고 이 창에 「너는 마스터다」+Enter) ⇒ [10/10] 을 떠나기 전에 비우고 개수만 적는다(2026-09-15 검토 지적 채택 · [3/10] 성공 때와 같은 함수).
# 끝났다고 적는다 — 적지 않으면 끝맺음(Write-ClosingNote)이 「예상 못 한 끝」으로 읽고 「다시 실행」 안내를 인쇄한다
#   (2026-09-15 윈 실기: 「함대가 섰습니다」 바로 뒤에 「다음에 할 일: 다시 실행」이 나왔다). 성공 두 자리(자동 · 카드 뒤)에서 부른다.
function Set-FleetFinished {
    $script:NextStep = '없습니다 — 설치가 끝났습니다. 이 창을 닫으셔도 됩니다.'
    $script:ShowRerun = $false
    Write-InstallDoneMark
}
# 🔴(C1 · 실전 2건: 09-17 PhsTjiL0 · 09-18 UHHFFFZJ) 설치가 10/10 까지 끝난 **2초 뒤** 같은 창에서 설치 도우미가
#   처음부터 다시 돌았고, 두 번째 실행이 [1/10] 에서 죽어 「다시 하시는 법」 카드(J-UNK-00)를 사람에게 보였다 — 설치는 멀쩡했는데.
#   다시 돈 까닭은 아직 확정하지 못했다(윈 실기 필요 · 인계 기록 참조). ⇒ 까닭과 무관하게 듣도록, 끝까지 선 설치는 표지를 남기고
#   **방금(10분 안) 끝난 설치 위의 재실행**은 아무것도 하지 않고 「이미 끝나 있습니다」로 끝낸다(Test-RecentInstallDone).
#   ⚠fail-open — 표지를 못 쓰면 한 줄만 적고 넘어간다(설치는 이미 끝났다 · 다음 재실행이 정상 진행할 뿐이다).
function Write-InstallDoneMark {
    try {
        $line = 'done ' + (Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz') + ' installer ' + $InstallerVersion + ' cys ' + $CysVersion
        Write-TextNoBom $InstallDoneFile ($line + "`r`n")
        Write-Log ('install done mark: ' + (Redact $InstallDoneFile))
    } catch { try { Write-Log ('install done mark not written (fail-open): ' + $_.Exception.Message) } catch { } }
}
# 방금 끝난 설치인가 — 돌려주는 것 = 판정 근거 한 줄(맞으면) · '' (아니면)
#   ⑴표지 파일이 있고 그 파일이 쓰인 지 $RerunDoneWindowSec 안이다 ⑵(표지가 없는 옛 판 완료) 지난 기록의 마지막 실행이
#   「다음에 할 일: 없습니다 — 설치가 끝났습니다」로 끝났고 그 줄의 시각이 창 안이다. 시각이 미래(시계가 되돌려짐)면 맞지 않는 것으로 본다.
#   ★시각을 인자로 받는다 — 흉내 시험이 「지금」을 주입해 창 안·밖 갈래를 강제로 태울 수 있게(Test-Ps32OnWin64 와 같은 까닭).
function Test-RecentInstallDone([datetimeoffset]$Now) {
    try {
        if (Test-Path -LiteralPath $InstallDoneFile -PathType Leaf) {
            $w = [datetimeoffset](Get-Item -LiteralPath $InstallDoneFile -ErrorAction Stop).LastWriteTime
            $age = ($Now - $w).TotalSeconds
            if (($age -ge 0) -and ($age -le $RerunDoneWindowSec)) { return ('mark ' + [int]$age + 's') }
            return ''
        }
        if ($null -ne $script:PrevDoneAt) {
            $age = ($Now - $script:PrevDoneAt).TotalSeconds
            if (($age -ge 0) -and ($age -le $RerunDoneWindowSec)) { return ('log ' + [int]$age + 's') }
        }
    } catch { }
    return ''
}
function Clear-FleetStrayKeys {
    $n = Get-LoginStrayKeyCount
    Write-Log ('fleet stray keys in installer window cleared=' + $n)
}
# ── 자식 자리 각성 검증(2026-09-15 → installer-awaken-jsonl · 2026-09-16) ─────────
# 🔴자리가 선 것 ≠ 자리가 깨어난 것(샌드박스 실기 3회/3회 재현). 팩이 자식 자리를 처음 띄울 때 각성 지시를
#   붙여넣기로 보내는데, 막 뜬 클로드가 뒤따르는 Return 을 삼켜 입력줄에 「[Pasted text #1 +529 lines]」 가 실린 채 멈춘다.
# 🔴화면을 읽어 판정하던 첫 판(09dcab0)은 거짓 양성을 냈다(2026-09-16 샌드박스 5차: 「cso·worker 자리 깨움 확인」을 찍었는데
#   두 자리 모두 입력줄에 붙여넣기가 그대로 = 미제출). ⇒ 화면 파싱을 버리고 **그 자리 클로드의 세션 기록(jsonl)** 으로 잰다.
#   실측(맥 2026-09-16): 세션 기록 파일은 첫 지시가 제출되는 순간에 생긴다 — 제출 전에는 파일 자체가 없다.
#   깸(제출 확인) = 이 설치의 기준선 뒤에 생긴 그 자리 폴더의 세션 기록에 사용자 레코드 ≥1. 답 레코드는 요구하지 않는다.
#   🔴installer-awaken-verify-r2(2026-09-16 샌드박스 7차): 답 레코드까지 요구하던 판(9c49720)은 worker 를 child-fail 로 찍었는데
#     같은 시각 그 자리는 이미 답을 쓰는 중이었다 — 느린 기계에서 답 레코드는 제출 뒤 30초+ 늦게 생긴다(거짓 실패).
#   ⇒ 사용자 레코드가 0(파일 없음 포함)이면 Return 을 넣고 5·10·20초 뒤 다시 잰다(최대 3회) · 마지막 뒤에도 0 이면 10초 유예 뒤 한 번 더 잰다.
#   ⛔사용자 레코드가 이미 있으면 Return 을 넣지 않는다 — 그 자리에서 확인으로 끝난다(비워진 입력줄의 Return 은 제안 글을 제출하는 경로다).
#   ★재시작(phoenix) 경로는 이미 깬다 — 이 확인은 첫 설치 [10/10] 에서만 돈다(재설치·재부팅 경로 무접촉).
# ⚠여기서 안 재는 것: ⑴기준선 뒤 같은 폴더에서 다른 클로드 세션이 제출된 경우(그 기록도 깸으로 센다)
#   ⑵세션 기록이 %USERPROFILE%\.cys\claude\projects 밖에 있는 경우(끝까지 0 → 정직 문구로 끝난다 · 거짓 양성 쪽이 아니다)
#   ⑶폴더 이름 규칙이 안 맞고 파일 안 cwd 글자도 cys 목록의 폴더와 글자 그대로 다른 경우(같은 ⑵의 결말)
$ChildAwakeRoles    = @('cso', 'worker')   # 자비스가 선언을 듣고 부르는 자리(우리가 만들지 않는다)
$ChildAwakeCapSec   = 90         # 자리당 상한(5+10+20+유예 10 = 45초 + cys 부르기 3회 상한 여유)
$ChildAwakeGaps     = @(5, 10, 20) # Return 뒤 다시 재기 전 기다림(시험이 줄여 쓴다)
$ChildAwakeGraceSec = 10         # 마지막 Return 뒤에도 기록이 없을 때 한 번 더 재기 전 유예(시험이 줄여 쓴다)
$ChildAwakeMaxRetry = 3          # Return 을 넣는 최대 횟수
$ChildReadCapMs     = 10000      # cys 한 번 부르기의 상한 — 상한 있는 고리 안에 상한 없는 호출을 두지 않는다
$script:ChildAwakeSince = [datetime]::UtcNow   # 이 시각 뒤에 생긴 세션 기록만 센다(지난 설치의 기록 제외) · 기준선을 찍을 때 다시 잡는다
function Invoke-CysCapped([string]$Cli, [string]$ArgLine, [int]$CapMs) {
    # 돌려주는 것 = 표준 출력 글자 · 상한에 닿았거나 실패면 $null(콘솔 입력을 건드리지 않는다)
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $Cli
        $psi.Arguments = $ArgLine
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = New-Object System.Text.UTF8Encoding($false)
        $psi.CreateNoWindow = $true
        $psi.EnvironmentVariables['CYS_NO_AUTOSTART'] = '1'
        $p = [System.Diagnostics.Process]::Start($psi)
        $so = $p.StandardOutput.ReadToEndAsync()
        [void]$p.StandardError.ReadToEndAsync()
        if (-not $p.WaitForExit($CapMs)) { try { $p.Kill() } catch { }; return $null }
        if (-not $so.Wait(2000)) { return $null }
        if ($p.ExitCode -ne 0) { return $null }
        return $so.Result
    } catch { return $null }
}
function ConvertTo-ClaudeProjectSlug([string]$Cwd) {
    # 클로드가 세션 기록 폴더 이름을 짓는 규칙 = 경로의 영숫자 아닌 글자를 하나씩 - 로(맥 실측 · C:\Users\… → C--Users-…)
    return ($Cwd -replace '[^A-Za-z0-9]', '-')
}
function Read-SessionLines([string]$Path) {
    # 클로드가 쓰는 중인 파일도 읽는다(공유 모드 ReadWrite·Delete) · UTF-8
    $lines = New-Object System.Collections.Generic.List[string]
    $fs = $null
    try {
        $fs = New-Object System.IO.FileStream($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]'ReadWrite, Delete')
        $sr = New-Object System.IO.StreamReader($fs, (New-Object System.Text.UTF8Encoding($false)))
        while ($null -ne ($ln = $sr.ReadLine())) { $lines.Add($ln) }
        $sr.Dispose()
    } catch { } finally { if ($fs) { $fs.Dispose() } }
    return ,$lines
}
function Get-NewSessionFiles([string]$Dir) {
    # 그 폴더의 세션 기록 중 기준선 뒤에 생긴 것만 · 새것부터
    if (-not (Test-Path -LiteralPath $Dir)) { return @() }
    return @(Get-ChildItem -LiteralPath $Dir -Filter '*.jsonl' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.CreationTimeUtc -ge $script:ChildAwakeSince } | Sort-Object CreationTimeUtc -Descending)
}
function Get-SeatSessionFile([string]$Cwd) {
    # 돌려주는 것 = 그 자리의 세션 기록 경로 · 없으면 $null
    #   ①폴더 이름 규칙으로 찾는다 ②없으면 projects 아래 전체에서 파일 안 "cwd" 글자가 그 자리 폴더인 것을 찾는다(규칙 추정에 기대지 않는다)
    try {
        $root = Join-Path (Join-Path (Join-Path $env:USERPROFILE '.cys') 'claude') 'projects'
        if (-not (Test-Path -LiteralPath $root)) { return $null }
        $hit = @(Get-NewSessionFiles (Join-Path $root (ConvertTo-ClaudeProjectSlug $Cwd)))
        if ($hit.Count -gt 0) { return $hit[0].FullName }
        $needle = '"cwd":"' + $Cwd.Replace('\', '\\').Replace('"', '\"') + '"'
        $cands = @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | ForEach-Object { Get-NewSessionFiles $_.FullName } |
            Sort-Object CreationTimeUtc -Descending)
        foreach ($f in $cands) {
            foreach ($ln in (Read-SessionLines $f.FullName)) { if ($ln.Contains($needle)) { return $f.FullName } }
        }
    } catch { }
    return $null
}
function Get-SeatSessionCounts([string]$Path) {
    # 사용자 레코드 수 u · 답 레코드 수 a(파일이 없으면 둘 다 0)
    $u = 0; $a = 0
    if ($Path) {
        foreach ($ln in (Read-SessionLines $Path)) {
            if ($ln.Contains('"type":"user"')) { $u++ }
            if ($ln.Contains('"type":"assistant"')) { $a++ }
        }
    }
    return @{ u = $u; a = $a }
}
function Get-ChildSeatRefs([string]$Cli) {
    # 돌려주는 것 = 역할 → @{ ref = 자리 번호; cwd = 자리 폴더(목록 한 줄의 마지막 칸) }
    $out = (Invoke-CysProbe $Cli @('list')) -join "`n"
    $seats = [ordered]@{}
    foreach ($ln in ($out -split "`n")) {
        $mid = [regex]::Match($ln, 'surface:\d+')
        if (-not $mid.Success) { continue }   # 자리 번호 없는 줄(경고 글)은 자리가 아니다
        if ($script:BaselineSurfaces -contains $mid.Value) { continue }   # 지난 설치의 자리는 이번 확인 대상이 아니다
        foreach ($r in $ChildAwakeRoles) {
            if ($seats.Contains($r)) { continue }
            if ($ln -match ("(^|\s)role=" + [regex]::Escape($r) + "(\s|-|$)")) {
                $cols = @($ln.TrimEnd("`r") -split "`t")
                $cwd = if ($cols.Count -ge 6) { $cols[-1].Trim() } else { '' }
                $seats[$r] = @{ ref = $mid.Value; cwd = $cwd }
            }
        }
    }
    return $seats
}
function Confirm-ChildSeat([string]$Cli, [string]$Role, [string]$Ref, [string]$Cwd) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $retry = 0; $graced = $false; $c = @{ u = 0; a = 0 }
    if (-not $Cwd) { return @{ ok = $false; retry = 0; u = 0; a = 0; why = 'no-cwd' } }   # 폴더를 모르면 잴 수 없다 — Return 도 넣지 않는다
    while ($sw.Elapsed.TotalSeconds -lt $ChildAwakeCapSec) {
        $c = Get-SeatSessionCounts (Get-SeatSessionFile $Cwd)
        if ($c.u -ge 1) { return @{ ok = $true; retry = $retry; u = $c.u; a = $c.a; why = 'jsonl' } }   # 제출 확인 — 답 레코드는 늦게 생긴다
        if ($retry -lt $ChildAwakeMaxRetry) {
            $retry++
            [void](Invoke-CysCapped $Cli ('send-key --surface ' + $Ref + ' Return') $ChildReadCapMs)
            Write-Log ('awaken child: role=' + $Role + ' seat=' + $Ref + ' marker=awaken:child-retry ' + $retry)
            Send-Progress '10/10' 'info' $null ('awaken:child-retry ' + $retry) $null
            Send-CaptureEvidence 'retry' ('awaken:child-retry role=' + $Role + ' seat=' + $Ref + ' n=' + $retry)   # ⓕ② v0.3.20
            $gap = $ChildAwakeGaps[[math]::Min($retry, $ChildAwakeGaps.Count) - 1]
            if ($gap -gt 0) { Start-Sleep -Seconds $gap }
        } elseif (-not $graced) {
            $graced = $true   # 마지막 Return 뒤 기록이 늦게 생기는 기계 — 유예 한 번 뒤 다시 잰다(Return 은 더 넣지 않는다)
            if ($ChildAwakeGraceSec -gt 0) { Start-Sleep -Seconds $ChildAwakeGraceSec }
        } else {
            break
        }
    }
    return @{ ok = $false; retry = $retry; u = $c.u; a = $c.a; why = 'no-submit' }
}
function Send-ChildStallEvidence([string]$Role, [string]$Screen) {
    # fail-open · 자리마다 한 번 · 자식 자리 화면 끝부분을 이 기계에서 마스킹한 뒤 보낸다(reason=stall).
    try {
        $key = 'stall-child-' + $Role + '|10/10'
        if ($script:EvidenceSent.ContainsKey($key)) { return }
        $script:EvidenceSent[$key] = $true
        $lines = @(([string]$Screen).TrimEnd() -split "`r?`n")
        $from = [math]::Max(0, $lines.Count - 40)
        $tail = 'seat=' + $Role + "`n" + (($lines[$from..($lines.Count - 1)]) -join "`n")
        $t = Get-RemoteHelpTailBytes (Protect-EvidenceText $tail) $EvidenceTextBytes
        [void](Send-EvidenceEvent 'stall' $t)
        Write-Log ('evidence sent: ' + $key + ' ' + [System.Text.Encoding]::UTF8.GetByteCount($t) + 'B')
    } catch { Write-Log ('evidence error (fail-open): ' + $_.Exception.Message) }
}
function Confirm-ChildSeats([string]$Cli) {
    # 돌려주는 것 = 답이 없는 자리 수(설치는 막지 않는다 — 자비스가 이어서 깨운다)
    $seats = Get-ChildSeatRefs $Cli
    $failed = 0
    foreach ($r in @($seats.Keys)) {
        $ref = $seats[$r].ref
        $res = Confirm-ChildSeat $Cli $r $ref $seats[$r].cwd
        $counts = ' u=' + $res.u + ' a=' + $res.a
        if ($res.ok) {
            # ★이 판정이 재는 것은 **제출**이다(사용자 레코드 ≥1) — 「받아들였다」가 아니다. 문구를 재는 것에 맞춘다
            #   (앞 판 「깨움 확인」은 순종까지 잰 것처럼 읽혔다).
            Say ('     ' + $r + ' 자리 지시 제출 확인')
            Write-Log ('awaken child: role=' + $r + ' seat=' + $ref + ' marker=awaken:child-verified retries=' + $res.retry + ' evidence=jsonl' + $counts)
            Send-Progress '10/10' 'info' $null 'awaken:child-verified' $null
        } else {
            $failed++
            Say ('     ' + $r + ' 자리는 열렸으나 아직 답이 없습니다 — 자비스가 이어서 깨웁니다(사람 손 0)')
            Write-Log ('awaken child: role=' + $r + ' seat=' + $ref + ' marker=awaken:child-fail retries=' + $res.retry + ' why=' + $res.why + $counts)
            Send-Progress '10/10' 'info' $null 'awaken:child-fail' $null
            $scr = Invoke-CysCapped $Cli ('read-screen --surface ' + $ref) $ChildReadCapMs
            Send-ChildStallEvidence $r ([string]$scr)
        }
    }
    return $failed
}
function Get-MasterMarkPath { return (Join-Path $JarvisHome $MasterMarkName) }
# ── 지난 라운드 잔재를 옮긴다(v0.3.29 · ⑤ · 운영자 판정 = B · 맥 archive_old_round 짝) ──
#   재설치는 install-jarvis 를 다시 쓴다 — 그 안의 _round 가 남으면 새 자비스가 옛 라운드를 이어받는다(윈 노트북 실재).
#   ⛔지우지 않는다 — _round\archive\<시각>\ 로 **옮기기만** 한다. 승인 Feed 의 옛 작업은 데몬 쪽(feed.jsonl) 몫이다(판정 C).
function Move-OldRound {
    $r = Join-Path $JarvisHome '_round'
    try {
        if (-not (Test-Path -LiteralPath $r -PathType Container)) { Write-Log 'round archive: _round 없음'; return }
        $ts = Get-Date -Format 'yyyyMMdd-HHmmss'
        $dst = Join-Path (Join-Path $r 'archive') $ts
        $moved = @()
        foreach ($e in @(Get-ChildItem -LiteralPath $r -Force -ErrorAction Stop)) {
            if ($e.Name -eq 'archive') { continue }
            try {
                if (-not (Test-Path -LiteralPath $dst)) { [void](New-Item -ItemType Directory -Path $dst -Force -ErrorAction Stop) }
                Move-Item -LiteralPath $e.FullName -Destination $dst -Force -ErrorAction Stop
                $moved += $e.Name
            } catch { Write-Log ('round archive: 못 옮겼다 ' + $e.Name + ' (이어 간다) ' + $_.Exception.Message) }
        }
        if ($moved.Count -gt 0) { Write-Log ('round archive: _round\archive\' + $ts + ' 로 옮김 — ' + ($moved -join ' ')) }
        else { Write-Log 'round archive: _round 에 옮길 것 없음' }
    } catch { Write-Log ('round archive: 실패 (이어 간다) ' + $_.Exception.Message) }
}
function Clear-MasterMark {
    # 지운다 — 단 **우리 자비스 폴더 안의 그 이름 하나**만. 경로를 짐작하지 않는다.
    $f = Get-MasterMarkPath
    try {
        if (Test-Path -LiteralPath $f) {
            Remove-Item -LiteralPath $f -Force -ErrorAction Stop
            Write-Log ('master mark: cleared stale ' + $f)
        }
    } catch { Write-Log ('master mark: clear failed (이어 간다) ' + $_.Exception.Message) }
}
function Test-MasterMark {
    # 참 = 표지가 있고 **이번 설치의 기준선 뒤에** 쓰였다. 지난 설치의 표지를 이번 각성으로 세지 않는다.
    $f = Get-MasterMarkPath
    try {
        if (-not (Test-Path -LiteralPath $f)) { return $false }
        $t = (Get-Item -LiteralPath $f).LastWriteTimeUtc
        # 5초 여유 = 파일 시각 알갱이·기준선을 찍는 순간의 어긋남만 흡수한다(지난 설치를 흡수할 크기가 아니다).
        return ($t -ge $script:ChildAwakeSince.AddSeconds(-5))
    } catch { return $false }
}
function Get-MasterAssistantCount {
    # 마스터 자리 세션 기록의 **답 레코드** 수. 자식 판정과 같은 읽기 코드를 쓴다(자리 폴더 = 자비스 폴더).
    try { return (Get-SeatSessionCounts (Get-SeatSessionFile $JarvisHome)).a } catch { return 0 }
}
function Wait-MasterSigns([int]$CapSec) {
    # 상한 안에서 두 축을 함께 본다. 둘 다 서면 곧바로 끝낸다(좋은 길에서는 기다리지 않는다).
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $mark = $false; $a = 0
    while ($true) {
        if (-not $mark) { $mark = Test-MasterMark }
        if ($a -lt 1) { $a = Get-MasterAssistantCount }
        if ($mark) { break }   # 표지가 곧 판정이다 — 답 기록을 더 기다리지 않는다(위 Get-MasterStateName 주석)
        if ($sw.Elapsed.TotalSeconds -ge $CapSec) { break }
        Start-Sleep -Seconds $MasterAwakePollSec
    }
    return @{ mark = $mark; a = $a }
}
function Send-MasterRetry([string]$Cli, [string]$Ref) {
    # 같은 문구를 되풀이하지 않는다 — 앞 요청이 무슨 뜻이었는지 한 줄 보태고 다시 청한다.
    #   ⛔선언(「너는 마스터다」)을 다시 보내지 않는다: 그 줄은 이미 첫 프롬프트로 갔고,
    #     창에 밀어 넣은 글은 팩 판정기가 기계 배달로 보아 선언으로 세지 않는다(2026-09-05 실측).
    if (-not $Ref) { return $false }
    $msg = $MasterRetryMsg
    [void](Invoke-CysCapped $Cli ('send --surface ' + $Ref + ' "' + $msg + '"') $ChildReadCapMs)
    Start-Sleep -Seconds 2
    [void](Invoke-CysCapped $Cli ('send-key --surface ' + $Ref + ' Return') $ChildReadCapMs)
    Write-Log ('awaken master: marker=awaken:master-retry seat=' + $Ref)
    Send-Progress '10/10' 'info' $null 'awaken:master-retry' $null
    Send-CaptureEvidence 'retry' ('awaken:master-retry seat=' + $Ref)
    return $true
}
function Get-MasterStateName($r) {
    # ★셋으로 가르는 자리는 **하나**다 — 두 벌이면 한쪽만 고쳐져 판정이 조용히 갈린다.
    # 🔴**표지 하나가 곧 「일을 시작했다」의 증거다** — 답 레코드를 함께 요구하지 않는다(외부 검토 1차 지적 채택 2026-09-16).
    #   까닭 = 같은 병의 두 번째 자리다: 자식 판정도 답 레코드를 요구하던 판(9c49720)이 느린 기계에서
    #   **거짓 실패**를 냈다(installer-awaken-verify-r2 — 답 레코드는 제출 뒤 30초+ 늦게 생긴다).
    #   표지는 쓰였는데 답 기록이 아직 디스크에 안 내려간 찰나를 「판정 못 함」으로 떨어뜨리면 그 병을 여기서 되풀이한다.
    #   그리고 두 축의 증거 힘이 다르다 — 표지는 **일을 시작했다**를, 답 레코드는 **말을 했다**를 말할 뿐이다.
    if ($r.mark) { return 'verified' }                     # 일을 시작했다(이 표지는 마스터만 쓴다 · 우리는 깨우기 전에 지운다)
    if ($r.a -ge 1) { return 'no-start' }                  # 말은 했는데 시작하지 않았다(거절 또는 표지 못 씀)
    return 'unknown'                                       # 우리 관측이 닿지 않았다 — 「거절」이라고 말하지 않는다
}
function Confirm-MasterAwake([string]$Cli, [string]$Ref) {
    # 돌려주는 것 = @{ state; mark; a; retry }  · state 는 셋 중 하나이고 **서로 다른 문구·표지**를 갖는다.
    #   verified  = 답 레코드 ≥1 ∧ 표지 있음      → 「각성 확인」   (여기서만 「깨어났습니다」를 말한다)
    #   no-start  = 답 레코드 ≥1 ∧ 표지 없음      → 「받았으나 시작 안 함」(거절했거나 표지를 못 썼다 — 단정하지 않는다)
    #   unknown   = 답 레코드 0  ∧ 표지 없음      → 「판정 못 함」(우리 관측이 닿지 않았을 수도 있다)
    $r = Wait-MasterSigns $MasterAwakeCapSec
    $retry = 0
    if ((-not $r.mark) -and ($r.a -ge 1) -and ($MasterRetryMax -ge 1)) {
        if (Send-MasterRetry $Cli $Ref) {
            $retry = 1
            $r = Wait-MasterSigns $MasterRetryCapSec
        }
    }
    $state = Get-MasterStateName $r
    Write-Log ('awaken master: marker=awaken:master-' + $state + ' mark=' + $r.mark + ' a=' + $r.a + ' retry=' + $retry)
    Send-Progress '10/10' 'info' $null ('awaken:master-' + $state) $null
    return @{ state = $state; mark = $r.mark; a = $r.a; retry = $retry }
}
function Write-MasterSay($res) {
    # 셋을 **서로 다른 문구**로 찍는다 — 한 문구로 뭉치면 화면이 다시 거짓말을 시작한다.
    switch ($res.state) {
        'verified' { Say '     자비스(master) 각성 확인 — 지시를 받고 준비 작업을 시작했습니다.' }
        'no-start' { Say '     자비스(master)는 지시를 받았으나 준비 작업을 시작하지 않았습니다.'
                     Say '     (요청을 판단해 보고 거절했거나, 표지 파일을 쓰지 못했을 수 있습니다 — 무엇인지 여기서는 단정하지 않습니다.)' }
        default    { Say '     자비스(master)가 깼는지 판정하지 못했습니다 — 세션 기록도 표지 파일도 찾지 못했습니다.' }
    }
}
function Write-MasterRequestCard {
    # 마스터 자리가 지시는 받았는데 시작하지 않은 끝에서만 인쇄한다.
    #   ⛔여기에 「너는 마스터다」를 적지 않는다 — 그 한마디는 이미 들어갔고, 다시 쳐도 같은 자리에 선다.
    #   ★적는 문구는 **2026-09-16 13:25 에 같은 기계에서 실제로 받아들여진 그 문장**이다.
    Human '자비스' '자비스가 아직 준비 작업을 시작하지 않아 한 줄만 부탁드립니다 — cysr 창에서 입력해 주십시오'
    Say ''
    Say '   ┌───────────────────────────────────────────────────────────────┐'
    Say '   │   cysr 창의 master 자리에 이렇게 입력해 주십시오:              │'
    Say '   │                                                               │'
    Say '   │     install-jarvis 폴더의 install-directive.md 를 읽고,       │'
    Say '   │     거기 적힌 준비 작업을 해 주세요.                          │'
    Say '   │                                                               │'
    Say '   └───────────────────────────────────────────────────────────────┘'
    Say ''
    Say '   자비스가 그 파일을 읽고 판단한 뒤 준비 작업을 시작합니다. 거절하면 그 까닭을 사람 말로 알려 줍니다.'
}
function Get-MasterStateNow {
    # 기다리지 않고 **지금 한 번**만 본다(재시도 없음) — 카드 뒤에 다시 잴 때 쓴다.
    $r = Wait-MasterSigns 0
    $state = Get-MasterStateName $r
    Write-Log ('awaken master: marker=awaken:master-' + $state + ' mark=' + $r.mark + ' a=' + $r.a + ' retry=0 (recheck)')
    Send-Progress '10/10' 'info' $null ('awaken:master-' + $state) $null
    return @{ state = $state; mark = $r.mark; a = $r.a; retry = 0 }
}
function Write-MasterUnknownCard {
    # 「판정 못 함」은 「거절했다」가 아니다 — 우리 관측이 닿지 않았을 수도 있다. 그래서 문구가 다르다.
    Say ''
    Say '   cysr 창의 master 자리를 열어 자비스가 무엇을 하고 있는지 보아 주십시오.'
    Say '   아무 말도 하지 않고 있으면 이렇게 입력해 주시면 됩니다: install-jarvis 폴더의 install-directive.md 를 읽고, 거기 적힌 준비 작업을 해 주세요.'
}
function Set-FleetNeedsMaster {
    # 끝맺음이 「예상 못 한 끝」으로 읽지 않게 하되, 「끝났습니다」라고도 하지 않는다 — 남은 일을 그대로 적는다.
    $script:NextStep = 'cysr 창의 master 자리에 있는 자비스에게 위 한 줄을 전해 주십시오. 그것으로 설치가 끝납니다.'
    $script:ShowRerun = $false
}
# 🔴[10/10] 의 시작·끝 전송을 여기 한 곳에 모은다(설치기 0.3.28 · 2026-09-21).
#   까닭: Step-Fleet 는 되돌아가는 길이 일곱이라 그 각각에 끝 전송을 붙이면 반드시 하나를 빠뜨린다.
#   ⚠앞 판에는 [9/10]·[10/10] 의 start 가 **아예 없었다** — 실기 기록에서 「깨우기까지 갔는가」를 가를 수 없었다
#   (09-21 07:30 실기에서 9/10·10/10 이 통째로 비어 「설치 창에서 멈췄다」와 구별되지 않았다).
function Invoke-StepFleet([string]$SurfaceRef) {
    Send-Progress '10/10' 'start' $null $null $null
    $fleetSwAll = [System.Diagnostics.Stopwatch]::StartNew()
    # ★user-reports-fix-1119(맥 fleet_on_interrupt 짝): [10/10] 대기 중 사람이 Ctrl+C 로 멈춘 끝을 운영이 가를 수 있게 info 표식을 남긴다.
    #   실측(pwsh 7 · 가상 터미널): Ctrl+C 는 catch 를 거치지 않고 finally 만 돈다 ⇒ 「정상으로 돌아오지도, 오류로 나가지도 않은」 끝 = 사람 중단.
    #   J-UNK-00 은 원래 안 나간다(끝맺음 채우기 조건 = ReachedWake 전만) · 화면·끝맺음 문구는 바꾸지 않는다.
    #   ⚠창 닫기는 이 프로세스와 함께 끝나 finally 도 못 돈다(아래 [9/10] 뒤 주석과 같음) — 윈은 Ctrl+C 갈래만 잡힌다.
    $fleetReturned = $false; $fleetThrew = $false
    try {
        $rc = @(Step-Fleet $SurfaceRef)[-1]
        $fleetReturned = $true
    } catch {
        $fleetThrew = $true
        throw
    } finally {
        if ((-not $fleetReturned) -and (-not $fleetThrew)) {
            Write-Log 'fleet: interrupted by owner (Ctrl-C) - seats left running'
            Send-Progress '10/10' 'info' ([int]$fleetSwAll.Elapsed.TotalSeconds) 'awaken:owner-interrupt' $null
        }
    }
    Send-Progress '10/10' 'end' ([int]$fleetSwAll.Elapsed.TotalSeconds) ('rc=' + $rc) $null
    return $rc
}
function Step-Fleet {
    param([string]$SurfaceRef)
    if ($Mode -eq 'dry') { Say '[10/10] (dry-run) 함대를 부르지 않았습니다.'; return 0 }
    $cli = if ($script:CysCli) { $script:CysCli } else { 'cys' }
    if (-not $SurfaceRef) {
        Say '[10/10] 자비스 창을 못 열어 동료들을 부르지 못했습니다.'
        Say "     cysr 창에서 자비스에게 이렇게 말해 주십시오: $FleetTrigger"
        return 10
    }
    # 🔴2026-09-10 실기에서 고친 것(5차 검토) — 이 자리의 옛 문구는 「강제」였다. 그런데 같은 4분 동안 자비스는
    #   화면에 「사람이 할 일 없음」이라고 적고 있었다 ⇒ 사용자에게 두 화면이 **정면으로 모순**이다.
    #   ★안전장치 설명은 남기고 「강제」의 어감만 뺀다 — 사람이 치는 것은 이 한마디 하나다.
    # ★기준선을 못 찍었으면 **여기서 멈춘다** — 세어 봐야 그 수가 무엇을 뜻하는지 모른다.
    if (-not $script:BaselineOk) {
        Say '[10/10] 지금 열려 있는 자리 목록을 읽지 못해, 동료들이 섰는지 판정하지 않습니다.'
        Say "     cysr 창에서 자비스에게 이렇게 말해 주십시오: $FleetTrigger"
        Say '     그 뒤 자비스에게 「동료들 다 섰어?」라고 물어보시면 자비스가 직접 확인해 알려 드립니다.'
        return 10
    }
    # ── ① 마스터 자리가 **실제로** 깼는지 먼저 잰다 ──
    #   왜 먼저인가: 동료 자리는 마스터의 순종과 무관한 경로로도 선다(편성 자동 복구). 마스터를 뒤에 재면
    #   그 사이에 이미 「함대가 섰습니다」가 찍혀, 우리가 고치려는 거짓 초록이 그대로 남는다.
    Say '[10/10] 자비스(master)가 지시를 받고 준비 작업을 시작하는지 봅니다 (최대 2분 · 사람이 하실 일은 없습니다).'
    $mres = Confirm-MasterAwake $cli $SurfaceRef
    Write-MasterSay $mres
    # ── ② 자동 각성 확인(사람 손 0) — 선언은 [9/10] 이 첫 프롬프트로 이미 넘겼다 ──
    Say '[10/10] 자비스가 깨어나 동료들을 부르는지 지켜봅니다 (최대 7분 · 사람이 하실 일은 없습니다).'
    Write-Log "fleet: auto awaken - watching child seats in $SurfaceRef (cap $($FleetAwakeTries * $FleetPollSec)s)"
    $fleetSw = [System.Diagnostics.Stopwatch]::StartNew()   # [10/10] 소요(초)를 진행 전송에 싣는다(installer-speed-pin-0320)
    $live = @()
    for ($i = 0; $i -lt $FleetAwakeTries; $i++) {
        $live = @(Get-LiveRoles $cli)
        if ($live.Count -ge $FleetRoles.Count) { break }
        Start-Sleep -Seconds $FleetPollSec   # 먼저 보고 나서 기다린다 — 이미 섰으면 한 번도 기다리지 않는다
        # 0.3.50: 이 7분 고리도 1분마다(2초 × 30) 한 줄 — 말없이 멈춘 화면이 사람의 Ctrl-C·창 닫기를 불렀다(맥 짝 · 뒤 6분 고리와 같은 꼴 · 마지막 바퀴에는 찍지 않는다).
        if (((($i + 1) % 30) -eq 0) -and (($i + 1) -lt $FleetAwakeTries)) {
            Say ("   동료 자리를 기다리는 중입니다 ($([int]((($i + 1) * $FleetPollSec) / 60))분 지남 · 최대 $([int](($FleetAwakeTries * $FleetPollSec) / 60))분 · 사람이 하실 일은 없습니다).")
        }
    }
    # ★성공의 근거 = 자식 좌석. 우리가 연 master 자리는 근거가 못 된다(아래 Test-DeclarationSeen 머리 주석).
    if (Test-DeclarationSeen $live) {
        Write-Log ('fleet awaken: auto - seats=' + ($live -join ','))
        Send-Progress '10/10' 'end' ([int]$fleetSw.Elapsed.TotalSeconds) 'awaken:auto' $null   # 자동 각성 성공(master 병합 연결 2026-09-15)
        $missing = @($FleetRoles | Where-Object { $live -notcontains $_ })
        if ($missing.Count -eq 0) {
            Say ("[10/10] 함대가 섰습니다: " + ($live -join ' · '))
        } else {
            Say ("[10/10] 선 자리 = " + ($live -join ' · ') + ' · 남은 자리(' + ($missing -join ' · ') + ')는 아래에서 계속 지켜봅니다.')
            Write-Log ("fleet missing at awaken: " + ($missing -join ','))
        }
        # ★자리가 선 것만으로 끝내지 않는다 — 선 자식 자리가 실제로 깼는지 화면으로 확인하고, 멈췄으면 깨운다.
        [void](Confirm-ChildSeats $cli)
        Send-PostInstallEvidence $cli $SurfaceRef   # ⓑ v0.3.20 — 끝난 그 화면을 한 번 보낸다(훅 오류 줄 수 + 앱 창 그림)
        Say ''
        # 🔴「깨어났습니다」는 **마스터 판정이 verified 일 때만** 말한다.
        #   동료 자리가 선 것은 마스터 자리가 일을 시작했다는 증거가 못 된다 — 2026-09-16 샌드박스가 그 둘이 갈리는 것을 실제로 보여 줬다.
        if ($mres.state -eq 'verified') {
            Say '   자비스가 깨어났습니다 — 이제 설치 창을 닫으셔도 됩니다.'
            Set-FleetFinished
            Clear-FleetStrayKeys
            return 0
        }
        Say '   동료 자리는 섰지만, 자비스(master)가 준비 작업을 시작한 것은 확인하지 못했습니다.'
        if ($mres.state -eq 'no-start') { Write-MasterRequestCard } else { Write-MasterUnknownCard }
        Set-FleetNeedsMaster
        Clear-FleetStrayKeys
        return 10
    }
    # 상한 안에 동료 자리가 하나도 안 섰다 = 자동 각성이 닿지 않았다(기술적 실패) ⇒ **그때만** 사람에게 부탁한다.
    #   ⚠원인을 단정하지 않는다 — 우리가 아는 것은 「상한 안에 안 섰다」뿐이다(카드 뒤에 저절로 서는 일도 실기에서 있었다).
    Write-Log "fleet awaken: no child seat within $($FleetAwakeTries * $FleetPollSec)s -> manual fallback card"
    Send-Progress '10/10' 'info' ([int]$fleetSw.Elapsed.TotalSeconds) 'awaken:manual-fallback' $null   # 자동 각성 미도달 → 사람 카드(master 병합 연결 2026-09-15)
    Human '자비스' '자비스가 저절로 깨어나지 않아 한마디만 부탁드립니다 — cysr 창에서 입력해 주십시오'
    Say ''
    Say '   ┌──────────────────────────────────────────────────┐'
    Say ("   │   cysr 창의 master 자리에 이렇게 입력해 주십시오: │")
    Say ("   │                                                  │")
    Say ("   │        " + $FleetTrigger + "                             │")
    Say ("   │                                                  │")
    Say '   └──────────────────────────────────────────────────┘'
    Say ''
    Say ('   ' + (Get-CysWindowOpenHint))
    Say '   그 한마디를 들으면 자비스가 동료들을 부릅니다. 여기서 기다리다가 다 서면 알려 드립니다.'
    Write-Log "fleet: waiting for owner declaration in $SurfaceRef"
    $live = @()
    $waited = 0
    for ($i = 0; $i -lt $FleetWaitTries; $i++) {
        $live = @(Get-LiveRoles $cli)
        if ($live.Count -ge $FleetRoles.Count) { break }
        Start-Sleep -Seconds $FleetPollSec   # 먼저 보고 나서 기다린다(installer-speed-pin-0320)
        $waited += $FleetPollSec
        # 오래 걸리면 얼마나 더 기다리는지 알려 준다 — 말없이 멈춰 있는 것처럼 보이지 않게.
        # 🔴2026-09-10 실기에서 고친 것(5차 검토) — 앞 판은 **판정 없이** 「아직 치지 않으셨다면 지금 쳐 주십시오」를
        #   되풀이했다. 쓰시는 분은 이미 치셨고 자비스는 그 4분 동안 환경 보고를 쓰고 동료를 부르고 있었다.
        #   ⇒ 사용자에게는 「다 됐다」와 「아직 안 쳤다」가 동시에 떠 있었다.
        #   ★판정 축은 이미 손에 있었다 — master 자리가 목록에 서 있으면 **그 한마디는 이미 들어간 것**이다
        #     (선언이 role 등록을 낳는다). 그 뒤로는 사람에게 시킬 일이 없다.
        #   ⚠새 프로브를 만들지 않는다 — 이미 2초마다 부르는 `cys list` 의 답을 그대로 읽는다.
        #   알림은 1분마다(2초 × 30) — 간격을 줄이며 알림이 잦아지지 않게 함께 고쳤다(installer-speed-pin-0320).
        if (($i -gt 0) -and (($i % 30) -eq 0)) {
            $mins = "$([int]($waited / 60))분 지남 · 최대 $([int](($FleetWaitTries * $FleetPollSec) / 60))분"
            if (Test-DeclarationSeen $live) {
                Say ("   자비스가 동료들을 부르는 중입니다. 그대로 기다려 주십시오 ($mins).")
                Say ("     선 자리 = " + ($live -join ' · ') + '  (사람이 하실 일은 없습니다)')
            } else {
                Say ("   기다리는 중입니다 ($mins). 아직 입력하지 않으셨다면 지금 입력해 주십시오.")
            }
        }
    }
    $missing = @($FleetRoles | Where-Object { $live -notcontains $_ })
    if ($missing.Count -eq 0) {
        Say ("[10/10] 함대가 섰습니다: " + ($live -join ' · '))
        # 카드 뒤에 선 함대도 성공이다 — 기록 줄이 없으면 로그만 보는 사람은 폴백에서 끝난 줄로 읽는다(2026-09-15 실기 로그).
        Write-Log ('fleet awaken: success after fallback card - seats=' + ($live -join ','))
        [void](Confirm-ChildSeats $cli)
        Send-PostInstallEvidence $cli $SurfaceRef   # ⓑ v0.3.20 — 카드 뒤에 선 끝도 같은 증거를 보낸다
        # 카드 뒤 6분 사이에 마스터 자리가 시작했을 수 있다 ⇒ **한 번만 다시 본다**(재시도는 하지 않는다 · 이미 1회 썼다).
        $mres = Get-MasterStateNow
        Write-MasterSay $mres
        if ($mres.state -ne 'verified') {
            Say '   동료 자리는 섰지만, 자비스(master)가 준비 작업을 시작한 것은 확인하지 못했습니다.'
            if ($mres.state -eq 'no-start') { Write-MasterRequestCard } else { Write-MasterUnknownCard }
            Set-FleetNeedsMaster
            Clear-FleetStrayKeys
            return 10
        }
        Set-FleetFinished
        Clear-FleetStrayKeys
        return 0
    }
    # 성공보다 이 문구가 중요하다 — 무엇이 없어서 못 섰는지를 그대로 말한다.
    Say ("[10/10] 아직 서지 않은 자리가 있습니다: " + ($missing -join ' · '))
    Say ("     선 자리 = " + $(if ($live.Count) { $live -join ' · ' } else { '없음' }))
    # ★여기서도 「아직 안 쳤다」를 단정하지 않는다 — 다만 근거는 **자식 좌석**이다(아래 함수).
    if (Test-DeclarationSeen $live) {
        Say '     자비스는 이미 깨어 있습니다(master 자리가 섰습니다) — 그 한마디는 들어갔습니다.'
        Say '     남은 자리를 다시 세우려면 cysr 창의 master 자리에 『너는 마스터다.』 한 줄을 다시 쳐 주십시오(이 설치 창이 아닙니다).'
    } else {
        Say '     아직 그 한마디를 입력하지 않으셨다면, cysr 창에서 지금 입력해 주시면 됩니다.'
        Say '     치셨는데도 서지 않았다면 cysr 창의 자비스에게 물어보십시오 — 무엇이 걸렸는지 사람 말로 알려 줍니다.'
    }
    Write-Log ("fleet missing: " + ($missing -join ','))
    Clear-FleetStrayKeys
    return 10
}

# ── 원격 해결 (help-s2) — 막히면 진단이 서버로 가고, 운영팀 명령을 이 창이 실행한다 ────────
# 맥판(bootstrap.sh)과 같은 계약·같은 순서다. 계약 정본 = ai-jarvis `web-install/docs/HELP-API.md` 4·5·7·9-4절.
# ★사람이 누르는 것은 없다 — [1/10] 에서 고지 1줄을 보여 드리고, 막혀 멈추면 묻지 않고 보낸다.
# ★서버 응답을 믿지 않는다 — 이 파일에 넣어 둔 표로 다시 재고 · 작업 폴더 밖 경로를 막고 ·
#   실행한 번호를 실행 **전에** 남기고 · 명령 글을 PowerShell 에 해석시키지 않고 실행한다.
# ★자비스를 깨운 뒤에는 돌지 않는다 · 끝맺음(finally)이 부른다 — 창을 닫으면 이 프로세스와 함께 멈춘다.
# ⚠.NET 정규식의 `$` 는 끝 줄바꿈 **앞**에서도 맞는다 ⇒ 표의 글자 규칙을 그대로 쓰면 줄바꿈 붙은 명령이 통과한다.
#   글자 칸은 `\z` 로 끝을 못박아 다시 만든다. 이름·글자·판본 비교는 대소문자를 가르는 -ceq·-cmatch·-ccontains 만 쓴다.
# ⚠PowerShell 은 `'true' -eq $true` 를 참으로 본다 ⇒ 칸마다 **형(type)을 먼저** 본다.
# ⚠이 절은 맥에서 PowerShell 없이 **정적 검사 + 맥판과의 대조**로만 증명했다 — 윈도우 실기가 필요한 축은 내부 문서.
$InstallerVersion       = '0.3.54'   # 보고의 installer_version · $BootstrapVersion 은 화면 머리글 용도 그대로(보내지 않는다)
# 0.3.36: JARVIS_HELP_API_URL = CI·흉내가 도움 보고를 로컬로 돌리는 손잡이(맥 짝 · 사람이 쓰는 길이 아니다 · 없으면 종전 주소 — tests/help-url-lever.sh).
$HelpApiUrl             = if ($env:JARVIS_HELP_API_URL) { [string]$env:JARVIS_HELP_API_URL } else { 'https://jarvis-install.godmeyou.kr' }
# 🔴0.3.36(이종 검토): 시험용 함수 묶음은 도움 보고(/api/help)·닫기도 라이브로 못 보낸다(맥 HELP_API_URL 짝) — 가짜 서버는 읽은 뒤 덮어쓴다.
if ($script:JarvisLibOnly -and -not $env:JARVIS_HELP_API_URL) { $HelpApiUrl = 'http://127.0.0.1:9/lib-only-no-live' }
$RemoteHelpNoticeUrl    = 'jarvis-install.godmeyou.kr/help/notice'
# [1/10] 고지 1줄 = /help/notice 정본이 인용하는 문장 그대로 + 끝에 자세한 안내 자리. ⛔문안 변경 금지(맥판과 글자가 같아야 한다).
$RemoteHelpNotice       = '막히면 진단이 서버로 가고 운영 자비스가 원격으로 해결합니다 · 창을 닫으면 멈춥니다 · 자세히: ' + $RemoteHelpNoticeUrl
# 「막혔을 때」 절 = page.ts REMOTE_LINES 3줄에서 태그만 뗀 것. ⛔문안 변경 금지(시험이 맥판과 글자를 대조한다).
$RemoteHelpLines = @(
    '무엇을 보내는가 — 설치가 막히면 설치 창이 진단(진단 코드·멈춘 단계·운영체제 판본·환경 보고·기록 끝부분)을 이 서버로 보냅니다. 집 폴더 경로·이메일·토큰, 그리고 환경 보고와 기록에 표시된 로그인 이름(같은 보고의 다른 곳에 나와도)은 보내기 전에 지우고, 서버가 한 번 더 지웁니다. 표시 없이 글 속에 홀로 적힌 이름은 알아보지 못해 남을 수 있습니다.',
    '누가 명령하는가 — 운영팀만 명령을 보낼 수 있습니다. 명령은 설치 창에 글자 그대로 표시된 뒤 실행되고, 이 화면에도 같은 글자로 남습니다. 서버는 명령을 실행하지 않습니다.',
    '어떻게 멈추는가 — 설치 창을 닫으면 곧바로 멈춥니다. 보고 화면의 「원격 해결 멈추기」로도 멈출 수 있고, 명령이 30분 동안 없거나 시작한 지 2시간이 지나면 저절로 닫힙니다.'
)
$RemoteHelpPollSec      = 20
$RemoteHelpMaxSec       = 7200   # 2시간 — 서버의 절대 상한과 같다(서버에 못 닿아도 이 창이 따로 멈춘다)
$RemoteHelpCmdTimeout   = 60     # 명령 하나의 시간 상한(초)
$RemoteHelpReportMaxBytes = 240000   # 보고 본문(직렬화한 JSON) 상한 — 서버 262,144 바이트 안쪽
$RemoteHelpNoteEverySec = 300    # 기다리는 동안 몇 초마다 한 줄 말하는가
$RemoteHelpSeqFile      = Join-Path $JarvisHome 'remote-help-executed.json'   # 실행한 명령 번호 · 재부팅 내성 · 깨지면 실행 0
$RemoteHelpTokenFile    = Join-Path $JarvisHome 'remote-help-client-token'    # 보고 응답의 client_token(본인만 읽게) · ack·close 출처 헤더
$script:NoticeShown     = $false
$script:ReachedWake     = $false
$script:RhId            = ''
$script:RhClientToken   = ''
$script:RhNames         = @{ names = [string[]]@(); overflow = $false }   # 보고를 열 때 수확한 이름 묶음(가림 v3 · 넘침을 같이 들고 다닌다)
$script:RhLastAnswer    = ''

# 허용 명령 표 — ai-jarvis `web-install/docs/command-table.json` 과 바이트 동일(here-string 이라 끝 줄바꿈 하나만 빠진다 · 시험이 잰다).
#   판본 글자는 이 표의 "version" 하나뿐이다(코드에 따로 적지 않는다).
$RemoteHelpTableJson = @'
{
  "version": "v1-2026-09-11",
  "token_pattern": "^[A-Za-z0-9_.:/\\\\-]+$",
  "max_command_bytes": 512,
  "max_tokens": 12,
  "max_token_chars": 200,
  "max_path_segments": 8,
  "proc_names": [
    "cys",
    "cysd",
    "claude",
    "node"
  ],
  "entries": [
    {
      "id": "dir.root",
      "shell": "ps1",
      "usage": "Get-ChildItem",
      "exec": "cmdlet",
      "risk": 0,
      "title": "작업 폴더 맨 위의 목록을 본다"
    },
    {
      "id": "dir.list",
      "shell": "ps1",
      "usage": "Get-ChildItem -LiteralPath <path>",
      "exec": "cmdlet",
      "risk": 0,
      "title": "작업 폴더 안 한 폴더의 목록을 본다"
    },
    {
      "id": "file.tail",
      "shell": "ps1",
      "usage": "Get-Content -LiteralPath <path> -Tail <n:1-200>",
      "exec": "cmdlet",
      "risk": 0,
      "title": "작업 폴더 안 파일의 끝 N줄을 본다"
    },
    {
      "id": "file.hash",
      "shell": "ps1",
      "usage": "Get-FileHash -LiteralPath <path> -Algorithm SHA256",
      "exec": "cmdlet",
      "risk": 0,
      "title": "작업 폴더 안 파일의 SHA256 을 본다"
    },
    {
      "id": "file.exists",
      "shell": "ps1",
      "usage": "Test-Path -LiteralPath <path>",
      "exec": "cmdlet",
      "risk": 0,
      "title": "작업 폴더 안에 그 파일(예: 표식 .jarvis-owned)이 있는지 본다"
    },
    {
      "id": "disk.free",
      "shell": "ps1",
      "usage": "Get-PSDrive -Name C",
      "exec": "cmdlet",
      "risk": 0,
      "title": "C 드라이브의 남은 공간을 본다"
    },
    {
      "id": "net.check",
      "shell": "ps1",
      "usage": "Test-NetConnection -ComputerName jarvis-install.godmeyou.kr -Port 443 -InformationLevel Quiet",
      "exec": "cmdlet",
      "risk": 0,
      "title": "우리 서버(443)에 닿는지 본다"
    },
    {
      "id": "shell.version",
      "shell": "ps1",
      "usage": "Get-Host",
      "exec": "cmdlet",
      "risk": 0,
      "title": "PowerShell 판본을 본다"
    },
    {
      "id": "av.status",
      "shell": "ps1",
      "usage": "Get-MpComputerStatus",
      "exec": "cmdlet",
      "risk": 0,
      "title": "백신 상태를 본다(끄지 않는다)"
    },
    {
      "id": "proc.find",
      "shell": "ps1",
      "usage": "Get-Process -Name <proc>",
      "exec": "cmdlet",
      "risk": 0,
      "title": "우리 프로그램(cys·cysd·claude·node)이 떠 있는지 본다"
    },
    {
      "id": "cys.status",
      "shell": "ps1",
      "usage": "cys status",
      "exec": "cys",
      "risk": 0,
      "title": "cys 노드 상태를 본다"
    },
    {
      "id": "cys.doctor",
      "shell": "ps1",
      "usage": "cys doctor",
      "exec": "cys",
      "risk": 0,
      "title": "cys 자기진단을 본다(고치지 않는다)"
    },
    {
      "id": "cys.daemon",
      "shell": "ps1",
      "usage": "cys daemon status",
      "exec": "cys",
      "risk": 0,
      "title": "cys 상시 가동 등록 상태를 본다"
    },
    {
      "id": "dir.root",
      "shell": "sh",
      "usage": "ls -lan",
      "exec": "/bin/ls",
      "risk": 0,
      "title": "작업 폴더 맨 위의 목록을 본다(소유자는 번호로)"
    },
    {
      "id": "dir.list",
      "shell": "sh",
      "usage": "ls -lan <path>",
      "exec": "/bin/ls",
      "risk": 0,
      "title": "작업 폴더 안 한 폴더의 목록을 본다(소유자는 번호로)"
    },
    {
      "id": "file.tail",
      "shell": "sh",
      "usage": "tail -n <n:1-200> <path>",
      "exec": "/usr/bin/tail",
      "risk": 0,
      "title": "작업 폴더 안 파일의 끝 N줄을 본다"
    },
    {
      "id": "file.hash",
      "shell": "sh",
      "usage": "shasum -a 256 <path>",
      "exec": "/usr/bin/shasum",
      "risk": 0,
      "title": "작업 폴더 안 파일의 SHA256 을 본다"
    },
    {
      "id": "file.exists",
      "shell": "sh",
      "usage": "test -e <path>",
      "exec": "/bin/test",
      "risk": 0,
      "title": "작업 폴더 안에 그 파일(예: 표식 .jarvis-owned)이 있는지 본다(종료 코드)"
    },
    {
      "id": "disk.free",
      "shell": "sh",
      "usage": "df -h .",
      "exec": "/bin/df",
      "risk": 0,
      "title": "작업 폴더가 있는 디스크의 남은 공간을 본다"
    },
    {
      "id": "net.check",
      "shell": "sh",
      "usage": "nc -z -G 5 jarvis-install.godmeyou.kr 443",
      "exec": "/usr/bin/nc",
      "risk": 0,
      "title": "우리 서버(443)에 닿는지 본다"
    },
    {
      "id": "shell.version",
      "shell": "sh",
      "usage": "sw_vers",
      "exec": "/usr/bin/sw_vers",
      "risk": 0,
      "title": "macOS 판본을 본다"
    },
    {
      "id": "av.status",
      "shell": "sh",
      "usage": "spctl --status",
      "exec": "/usr/sbin/spctl",
      "risk": 0,
      "title": "Gatekeeper 상태를 본다(끄지 않는다)"
    },
    {
      "id": "proc.find",
      "shell": "sh",
      "usage": "pgrep -l <proc>",
      "exec": "/usr/bin/pgrep",
      "risk": 0,
      "title": "우리 프로그램(cys·cysd·claude·node)이 떠 있는지 본다"
    },
    {
      "id": "cys.status",
      "shell": "sh",
      "usage": "cys status",
      "exec": "cys",
      "risk": 0,
      "title": "cys 노드 상태를 본다"
    },
    {
      "id": "cys.doctor",
      "shell": "sh",
      "usage": "cys doctor",
      "exec": "cys",
      "risk": 0,
      "title": "cys 자기진단을 본다(고치지 않는다)"
    },
    {
      "id": "cys.daemon",
      "shell": "sh",
      "usage": "cys daemon status",
      "exec": "cys",
      "risk": 0,
      "title": "cys 상시 가동 등록 상태를 본다"
    }
  ]
}
'@

function Read-RemoteHelpStream($stream) {
    if ($null -eq $stream) { return '' }
    if ($stream.CanSeek) { $stream.Position = 0 }
    $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8)
    try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
}

function Invoke-RemoteHelpHttp($Method, $Path, $Body) {
    # 돌려주는 것 = @{ Code = <응답 코드 · 0 = 닿지 못함>; Text = <응답 본문(UTF-8)> }
    #   ⚠5.1 은 응답에 글자셋이 없으면 본문을 라틴 글자로 읽는다 ⇒ 날 바이트를 UTF-8 로 직접 읽는다.
    $ProgressPreference = 'SilentlyContinue'
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
    $headers = @{}
    if ($script:RhClientToken -and ($Path -like '*/ack' -or $Path -like '*/close')) { $headers['x-help-client'] = $script:RhClientToken }
    # 첨부도 같은 출처 헤더가 필요하다 — 보고를 연 설치기만 그 보고에 자료를 더할 수 있다(계약 1절).
    if ($script:RhClientToken -and ($Path -like '*/attach')) { $headers['x-help-client'] = $script:RhClientToken }
    # 폴링(GET /api/help/<번호>)도 같은 헤더 — 서버는 이 헤더가 맞는 폴링에만 운영팀 촬영 요청을 싣는다(계약 5절 ② ·
    #   review-fix-jarvis-1115 c1-input-2 의 윈판 형제: 앞 판은 붙이지 않아 원격 해결 대기 중 촬영 요청이 30분 뒤 사라졌다).
    if ($script:RhClientToken -and $Method -ceq 'GET' -and $script:RhId -and $Path -ceq ('/api/help/' + $script:RhId)) { $headers['x-help-client'] = $script:RhClientToken }
    $request = @{ Uri = ($HelpApiUrl + $Path); Method = $Method; UseBasicParsing = $true; TimeoutSec = 20; Headers = $headers; ErrorAction = 'Stop' }
    if ($null -ne $Body) {
        $request['Body'] = [System.Text.Encoding]::UTF8.GetBytes([string]$Body)
        $request['ContentType'] = 'application/json; charset=utf-8'
    }
    try {
        $response = Invoke-WebRequest @request
        return @{ Code = [int]$response.StatusCode; Text = (Read-RemoteHelpStream $response.RawContentStream) }
    } catch {
        $failed = $null
        try { $failed = $_.Exception.Response } catch { }
        if ($null -ne $failed) {
            $text = ''
            try { $text = Read-RemoteHelpStream $failed.GetResponseStream() } catch { }
            return @{ Code = [int]$failed.StatusCode; Text = $text }
        }
        return @{ Code = 0; Text = '' }
    }
}

# ── 가림 v3 · 「둘로 가름」 — 정본 = 참조 모델 split/model(scrub-v3.js · harvest.js · pipeline.js · attach-strict.js) ──
#   서버 src/scrub.ts · 맥 JXA 와 같은 입력에 코드 단위까지 같은 출력(공용 벡터 = tests/scrub-v3/model/vectors-v3.json · vectors-split.json · 시험 = tests/scrub-v3-win.mjs).
#   한 문장: 「가릴 자리」를 원문(정리한 글)의 위치 목록으로 계산한다 — 이름은 원문에서 한 번(모든 자리 · 겹침 포함 · Aho–Corasick 선형) ·
#   결과 글에서 이름을 다시 찾지 않는다 · 구조 규칙은 결과에 다시 걸리는 것이 없을 때까지 넓히기만(재확인 8회) · 한도 밖이면 칸 통째 가림(<전부 지움>).
#   ⚠포팅 주의(설계 부록 E): 이름 구간 = 모델의 스택 합치기 · 합치기·자리 옮김은 정렬 없이 · 변수 이름은 대소문자만 다른 것 금지(PowerShell 은 같은 변수) ·
#     문자열 비교·찾기는 전부 서수(Ordinal) — PowerShell -eq/-ceq·String.IndexOf(string)·StartsWith(string) 은 문화권 비교라 NUL·U+FEFF 를 무시한다(pwsh 7.6 실측).
#   ⚠제한 언어 모드(형식 생성 불가)·시계 고장 = 던지지 않고 닫힌 실패(<전부 지움>) — 원문을 보내지 않는다(설계 물음 5 ⓑ).
$script:RhScrubMarks = @('<이메일 지움>', 'Bearer <토큰 지움>', '<키 지움>', '~', '~', '~user', '<전부 지움>')   # 순위 0..6 = 이메일 · Bearer · 키 · 윈 집 · 유닉스 집 · 이름 · 통째
$script:RhScrubFull = '<전부 지움>'
$script:RhScrubNameRank = 5
$script:RhScrubFullRank = 6
$script:RhScrubNamesMax = 256          # 서로 다른 이름 수(가림 함수 한도)
$script:RhScrubNameUnitsMax = 262144   # 이름 글자 합(코드 단위)
$script:RhScrubRescansMax = 8          # 구조 재확인에서 「바뀐」 횟수 상한
$script:RhHarvestMax = 64              # 수확 한도 — 넘으면 넘침(그 묶음으로 가리는 칸은 통째 가림)
$script:RhFieldUnitsMax = 4194304      # 칸 하나의 크기 문지기(코드 단위 · 파일은 읽기 전에 바이트 수로) — 실행 시간·메모리의 진짜 뚜껑
$script:RhScrubBudgetMs = 20000        # 칸마다 벽시계 예산(신호 · 뚜껑 아님 — 단계 경계에서만 확인)
# 구조 규칙 원문 = 모델 RULE_SOURCES 그대로(엔진 중립 · i 플래그·\b·\s·\w 없음 · 낱말 경계 = (?<![A-Za-z0-9_]) — .NET 에 뒤보기가 있다)
$script:RhScrubRuleSources = @(
    '[A-Za-z0-9._%+-]{1,64}@[A-Za-z0-9-]{1,63}(?:\.[A-Za-z0-9-]{1,63})*\.[A-Za-z]{2,63}',
    '(?<![A-Za-z0-9_])[Bb][Ee][Aa][Rr][Ee][Rr][\t\n\v\f\r \u0085\u00a0\u1680\u180e\u2000-\u200a\u2028\u2029\u202f\u205f\u3000\ufeff]+[A-Za-z0-9._~+/=-]+',
    '(?<![A-Za-z0-9_])sk-[A-Za-z0-9_-]{8,}',
    '(?<![A-Za-z0-9_])[A-Za-z]:(?:\\{1,2}|/)[Uu][Ss][Ee][Rr][Ss](?:\\{1,2}|/)[^\\/\r\n"''<>|:*?]+',
    '(?<!/Users/)(?:/Users/)+[^/\t\n\v\f\r "''<>]+'
)
# 수확 문법 = 모델 harvest.js NAME_LINES 그대로 · 셋째 가지의 줄 끝 = 앞보기(먹지 않는다 · 3R 발견 4) — 모델의 `$`(JS 비-여러줄 = 글 끝)를 \z 로 적었다
#   (.NET 의 `$` 는 마지막 줄바꿈 앞에도 맞는데, 그 자리는 \r?\n 가지가 이미 덮어 뜻은 같다 · 읽는 이가 헷갈리지 않게 \z)
$script:RhHarvestSource = '(?<![A-Za-z0-9_])(?:[Uu][Ss][Ee][Rr][Nn][Aa][Mm][Ee]|[Uu][Ss][Ee][Rr][Pp][Rr][Oo][Ff][Ii][Ll][Ee]|[Ll][Oo][Gg][Nn][Aa][Mm][Ee]|[Uu][Ss][Ee][Rr]|[Hh][Oo][Mm][Ee])[ \t]*[=:][ \t]*([^\r\n]+)|(?<![A-Za-z0-9_])[Ww][Hh][Oo][Aa][Mm][Ii][ \t]*[:=>][ \t]*([^\r\n]+)|(?:^|\n)[ \t]*([A-Za-z][A-Za-z0-9.-]{1,63}\\[A-Za-z0-9._-]{2,63})[ \t]*(?=\r?\n|\z)'
# 넓은 빈칸(모델 harvest.js WS_SET) — 앞뒤 빈칸 떼기와 「빈칸뿐인 이름」 판정에 쓴다
$script:RhWideBlank = [char[]]@(9, 10, 11, 12, 13, 32, 0x85, 0xA0, 0x1680, 0x180E, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF)
$script:RhScrubRules = $null
$script:RhHarvestRe = $null
$script:RhLoneSurrogateRe = $null

function Initialize-RemoteHelpScrub {
    # 규칙 객체는 한 번만 만든다(실패하면 던진다 — 부르는 쪽이 닫힌 실패로 받는다)
    if ($null -ne $script:RhScrubRules) { return }
    $rules = New-Object 'System.Collections.Generic.List[System.Text.RegularExpressions.Regex]'
    foreach ($source in $script:RhScrubRuleSources) { $rules.Add((New-Object System.Text.RegularExpressions.Regex $source)) }
    $script:RhHarvestRe = New-Object System.Text.RegularExpressions.Regex $script:RhHarvestSource
    $script:RhLoneSurrogateRe = New-Object System.Text.RegularExpressions.Regex '[\uD800-\uDBFF](?![\uDC00-\uDFFF])|(?<![\uD800-\uDBFF])[\uDC00-\uDFFF]'
    $script:RhScrubRules = $rules
}

function Get-RemoteHelpScrubStopReason($ErrorRecord) {
    # 확인 자리(예산·시계)가 던진 까닭(RhScrubStop:<까닭>) — 그 밖의 예외는 'error'
    $e = $ErrorRecord.Exception
    while ($null -ne $e) {
        $m = [string]$e.Message
        if ($m.StartsWith('RhScrubStop:', [System.StringComparison]::Ordinal)) { return $m.Substring(12) }
        $e = $e.InnerException
    }
    return 'error'
}

function Get-RemoteHelpTidy([string]$Value) {
    # 0단계 정리 — 순서가 명세다: ① NUL 제거 → ② **그 결과에** 짝 잃은 서러게이트를 U+FFFD 로(한 번의 훑기로 합치지 않는다 · 설계 검토 2회차 발견 1)
    $clean = $Value.Replace(([string][char]0), '')
    return $script:RhLoneSurrogateRe.Replace($clean, ([string][char]0xFFFD))
}

function Get-RemoteHelpStructStreams([string]$Text, $Tick) {
    # 규칙마다의 일치 목록(왼쪽부터 · 겹치지 않게) — 목록 하나 = @{ S; E; R } · 규칙 하나가 끝날 때마다 확인 자리
    $streams = New-Object System.Collections.ArrayList
    for ($ruleAt = 0; $ruleAt -lt $script:RhScrubRules.Count; $ruleAt++) {
        $hitS = New-Object 'System.Collections.Generic.List[int]'
        $hitE = New-Object 'System.Collections.Generic.List[int]'
        foreach ($m in $script:RhScrubRules[$ruleAt].Matches($Text)) { $hitS.Add($m.Index); $hitE.Add($m.Index + $m.Length) }
        [void]$streams.Add(@{ S = $hitS; E = $hitE; R = $ruleAt })
        if ($null -ne $Tick) { & $Tick }
    }
    return ,$streams
}

function Get-RemoteHelpNameStream([string]$Text, $Names, $Tick) {
    # 이름이 덮는 원문 구간(겹친 것·맞닿은 것은 한 구간 · 왼쪽부터) — Aho–Corasick + 모델 nameSpans 의 스택 합치기(부록 E · 뮤턴트 M21 이 지킨다)
    $spanS = New-Object 'System.Collections.Generic.List[int]'
    $spanE = New-Object 'System.Collections.Generic.List[int]'
    $stream = @{ S = $spanS; E = $spanE; R = $script:RhScrubNameRank }
    if ($Names.Count -eq 0) { return $stream }
    $goto = New-Object 'System.Collections.Generic.Dictionary[long,int]'
    $fail = New-Object 'System.Collections.Generic.List[int]'
    $longest = New-Object 'System.Collections.Generic.List[int]'
    $kids = New-Object 'System.Collections.Generic.List[System.Collections.Generic.List[int]]'
    $fail.Add(0); $longest.Add(0); $kids.Add((New-Object 'System.Collections.Generic.List[int]'))
    $to = 0
    foreach ($name in $Names) {
        $state = 0
        for ($c = 0; $c -lt $name.Length; $c++) {
            $unit = [int]$name[$c]
            $key = ([long]$state * 65536) + $unit
            if (-not $goto.TryGetValue($key, [ref]$to)) {
                $to = $fail.Count
                $fail.Add(0); $longest.Add(0); $kids.Add((New-Object 'System.Collections.Generic.List[int]'))
                $goto[$key] = $to
                $kids[$state].Add($unit)
            }
            $state = $to
        }
        if ($name.Length -gt $longest[$state]) { $longest[$state] = $name.Length }
    }
    $queue = New-Object 'System.Collections.Generic.List[int]'
    foreach ($unit in $kids[0]) { $queue.Add($goto[[long]$unit]) }
    $via = 0
    for ($head = 0; $head -lt $queue.Count; $head++) {
        $state = $queue[$head]
        foreach ($unit in $kids[$state]) {
            $to = $goto[([long]$state * 65536) + $unit]
            $f = $fail[$state]
            while ($f -ne 0 -and -not $goto.ContainsKey(([long]$f * 65536) + $unit)) { $f = $fail[$f] }
            if ($goto.TryGetValue(([long]$f * 65536) + $unit, [ref]$via) -and $via -ne $to) { $fail[$to] = $via } else { $fail[$to] = 0 }
            if ($longest[$fail[$to]] -gt $longest[$to]) { $longest[$to] = $longest[$fail[$to]] }
            $queue.Add($to)
        }
    }
    $failA = $fail.ToArray()
    $longA = $longest.ToArray()
    $chars = $Text.ToCharArray()
    $n = $chars.Length
    # 뿌리 상태에서는 어느 이름의 첫 글자가 나올 때까지 .NET 이 건너뛴다(뿌리에서 갈 곳 없는 글자는 상태를 바꾸지 않는다 = 뜻 같음 · 보통 글의 반복이 준다)
    $rootChars = New-Object char[] ($kids[0].Count)
    for ($c = 0; $c -lt $kids[0].Count; $c++) { $rootChars[$c] = [char]$kids[0][$c] }
    $state = 0
    $nextTick = 65535
    for ($i = 0; $i -lt $n; $i++) {
        if ($state -eq 0) {
            $i = $Text.IndexOfAny($rootChars, $i)
            if ($i -lt 0) { break }
        }
        if ($null -ne $Tick -and $i -ge $nextTick) { & $Tick; $nextTick = $i + 65536 }   # 확인 자리 — 65,536 글자마다
        $unit = [int]$chars[$i]
        while ($state -ne 0 -and -not $goto.ContainsKey(([long]$state * 65536) + $unit)) { $state = $failA[$state] }
        if ($goto.TryGetValue(([long]$state * 65536) + $unit, [ref]$to)) { $state = $to } else { $state = 0 }
        $len = $longA[$state]
        if ($len -eq 0) { continue }
        $start = $i + 1 - $len   # 여기서 끝나는 가장 긴 이름 하나면 충분 — 같은 끝의 더 짧은 이름은 그 안에 든다
        $top = $spanS.Count - 1
        while ($top -ge 0 -and $spanE[$top] -ge $start) {
            if ($spanS[$top] -lt $start) { $start = $spanS[$top] }
            $spanS.RemoveAt($top); $spanE.RemoveAt($top)
            $top--
        }
        $spanS.Add($start); $spanE.Add($i + 1)
    }
    return $stream
}

function Merge-RemoteHelpStreams($Streams, $Work) {
    # 시작 자리 순 목록 여러 개를 한 번 훑어 덩이로(정렬 없음 · 선형) — 겹치거나 맞닿으면 한 덩이 · 순위 = 가장 작은 것.
    #   목록 = @{ S; E; R }(R = 그 목록 전체의 순위) 또는 @{ S; E; RL }(RL = 구간마다의 순위). $Work[0] = 걸음 수.
    $runS = New-Object 'System.Collections.Generic.List[int]'
    $runE = New-Object 'System.Collections.Generic.List[int]'
    $runR = New-Object 'System.Collections.Generic.List[int]'
    $count = $Streams.Count
    $heads = New-Object int[] $count
    $cs = -1; $ce = -1; $cr = 0
    while ($true) {
        $pick = -1
        $pickStart = 0
        for ($k = 0; $k -lt $count; $k++) {
            $h = $heads[$k]
            if ($h -lt $Streams[$k].S.Count) {
                $st = $Streams[$k].S[$h]
                if ($pick -lt 0 -or $st -lt $pickStart) { $pick = $k; $pickStart = $st }
            }
        }
        if ($pick -lt 0) { break }
        $h = $heads[$pick]
        $s = $pickStart
        $e = $Streams[$pick].E[$h]
        if ($Streams[$pick].ContainsKey('RL')) { $r = $Streams[$pick].RL[$h] } else { $r = $Streams[$pick].R }
        $heads[$pick] = $h + 1
        $Work[0]++
        if ($cs -ge 0 -and $s -le $ce) {
            if ($e -gt $ce) { $ce = $e }
            if ($r -lt $cr) { $cr = $r }
        } else {
            if ($cs -ge 0) { $runS.Add($cs); $runE.Add($ce); $runR.Add($cr) }
            $cs = $s; $ce = $e; $cr = $r
        }
    }
    if ($cs -ge 0) { $runS.Add($cs); $runE.Add($ce); $runR.Add($cr) }
    return @{ S = $runS; E = $runE; RL = $runR }
}

function Get-RemoteHelpRendered([string]$Text, $Runs) {
    # 덩이마다 표식 하나로 바꾼 글 + 표식 자리(가린 글 좌표) — 글은 Substring 조각으로만 넘긴다(pwsh 7 의 메서드 인자 검사 비용 · 부록 E)
    $count = $Runs.S.Count
    $markS = New-Object int[] $count
    $markE = New-Object int[] $count
    $sb = New-Object System.Text.StringBuilder
    $cursor = 0
    for ($k = 0; $k -lt $count; $k++) {
        [void]$sb.Append($Text.Substring($cursor, $Runs.S[$k] - $cursor))
        $markS[$k] = $sb.Length
        [void]$sb.Append($script:RhScrubMarks[$Runs.RL[$k]])
        $markE[$k] = $sb.Length
        $cursor = $Runs.E[$k]
    }
    [void]$sb.Append($Text.Substring($cursor))
    return @{ Text = $sb.ToString(); MS = $markS; ME = $markE }
}

function Get-RemoteHelpOriginalStream($Found, $Runs, $Rendered, $Work) {
    # 가린 글의 구간(한 규칙 = 왼쪽부터)을 원문 구간으로 — 표식에 닿은 쪽은 그 덩이 끝까지 · 손가락 둘은 앞으로만(선형 · 이분 탐색 없음)
    $outS = New-Object 'System.Collections.Generic.List[int]'
    $outE = New-Object 'System.Collections.Generic.List[int]'
    $markS = $Rendered.MS
    $markE = $Rendered.ME
    $markCount = $markS.Length
    $ptrA = -1
    $ptrB = -1
    for ($j = 0; $j -lt $Found.S.Count; $j++) {
        $from = $Found.S[$j]
        $last = $Found.E[$j] - 1
        $Work[0]++
        while ($ptrA + 1 -lt $markCount -and $markS[$ptrA + 1] -le $from) { $ptrA++; $Work[0]++ }
        if ($ptrB -lt $ptrA) { $ptrB = $ptrA }
        while ($ptrB + 1 -lt $markCount -and $markS[$ptrB + 1] -le $last) { $ptrB++; $Work[0]++ }
        if ($ptrA -lt 0) { $start = $from } elseif ($from -lt $markE[$ptrA]) { $start = $Runs.S[$ptrA] } else { $start = $Runs.E[$ptrA] + ($from - $markE[$ptrA]) }
        if ($ptrB -lt 0) { $end = $last + 1 } elseif ($last -lt $markE[$ptrB]) { $end = $Runs.E[$ptrB] } else { $end = $Runs.E[$ptrB] + ($last - $markE[$ptrB]) + 1 }
        $outS.Add($start); $outE.Add($end)
    }
    return @{ S = $outS; E = $outE; R = $Found.R }
}

function New-RemoteHelpScrubFull([string]$Text, [string]$Reason, [int]$Rescans, [long]$Work) {
    if ($Text.Length -eq 0) { return @{ Text = ''; Full = $false; Reason = $null; RunS = @(); RunE = @(); RunR = @(); MarkS = @(); MarkE = @(); MarkR = @(); Rescans = 0; Work = 0 } }
    return @{ Text = $script:RhScrubFull; Full = $true; Reason = $Reason; RunS = @(0); RunE = @($Text.Length); RunR = @($script:RhScrubFullRank); MarkS = @(0); MarkE = @($script:RhScrubFull.Length); MarkR = @($script:RhScrubFullRank); Rescans = $Rescans; Work = $Work }
}

function Invoke-RemoteHelpScrub($Text, $Names, $Tick = $null) {
    # 가림 v3(모델 scrubV3) — 던지지 않는다. 돌려주는 것 = @{ Text; Full; Reason; RunS·RunE·RunR(원문 좌표 장부); MarkS·MarkE·MarkR(가린 글 좌표); Rescans; Work }
    #   $Names = 이름 글자열 목록(부르는 쪽은 늘 수확 묶음의 Names 를 넘긴다 — 빈칸뿐인 이름을 거르는 것은 수확이다 · LIMITS L16)
    #   $Tick  = 확인 자리(예산·시계) — 넘겼으면 RhScrubStop:<까닭> 으로 던진다 · 결과 글과 무관
    $source = ''
    if ($null -ne $Text) { $source = [string]$Text }
    $tidy = $source
    $rescans = 0
    $work = New-Object long[] 1
    try {
        Initialize-RemoteHelpScrub
        $tidy = Get-RemoteHelpTidy $source
        if ($null -ne $Tick) { & $Tick }   # 확인 자리 — 정리 뒤
        $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $list = New-Object 'System.Collections.Generic.List[string]'
        $units = 0
        foreach ($raw in @($Names)) {
            if ($null -eq $raw) { continue }
            $name = Get-RemoteHelpTidy ([string]$raw)
            if ($name.Length -gt 0 -and $seen.Add($name)) { $list.Add($name); $units += $name.Length }
        }
        if ($tidy.Length -eq 0) { return (New-RemoteHelpScrubFull '' $null 0 0) }
        if ($list.Count -gt $script:RhScrubNamesMax -or $units -gt $script:RhScrubNameUnitsMax) { return (New-RemoteHelpScrubFull $tidy 'names' 0 0) }
        $streams = New-Object System.Collections.ArrayList
        [void]$streams.Add((Get-RemoteHelpNameStream $tidy $list $Tick))
        foreach ($st in (Get-RemoteHelpStructStreams $tidy $Tick)) { [void]$streams.Add($st) }
        $runs = Merge-RemoteHelpStreams $streams $work
        for (; ; $rescans++) {
            $rendered = Get-RemoteHelpRendered $tidy $runs
            if ($null -ne $Tick) { & $Tick }   # 확인 자리 — 재확인 한 바퀴마다
            $found = Get-RemoteHelpStructStreams $rendered.Text $Tick
            $any = $false
            foreach ($st in $found) { if ($st.S.Count -gt 0) { $any = $true; break } }
            if (-not $any) {
                $markR = New-Object int[] $runs.RL.Count
                for ($k = 0; $k -lt $runs.RL.Count; $k++) { $markR[$k] = $runs.RL[$k] }
                return @{ Text = $rendered.Text; Full = $false; Reason = $null; RunS = $runs.S.ToArray(); RunE = $runs.E.ToArray(); RunR = $runs.RL.ToArray(); MarkS = $rendered.MS; MarkE = $rendered.ME; MarkR = $markR; Rescans = $rescans; Work = $work[0] }
            }
            if ($rescans -eq $script:RhScrubRescansMax) { return (New-RemoteHelpScrubFull $tidy 'rescans' $rescans $work[0]) }
            $widen = New-Object System.Collections.ArrayList
            [void]$widen.Add($runs)
            foreach ($st in $found) { [void]$widen.Add((Get-RemoteHelpOriginalStream $st $runs $rendered $work)) }
            $runs = Merge-RemoteHelpStreams $widen $work
        }
    } catch {
        return (New-RemoteHelpScrubFull $tidy (Get-RemoteHelpScrubStopReason $_) $rescans $work[0])
    }
}

function Get-RemoteHelpTrimWide([string]$Value) {
    $a = 0
    $b = $Value.Length
    while ($a -lt $b -and [Array]::IndexOf($script:RhWideBlank, $Value[$a]) -ge 0) { $a++ }
    while ($b -gt $a -and [Array]::IndexOf($script:RhWideBlank, $Value[$b - 1]) -ge 0) { $b-- }
    return $Value.Substring($a, $b - $a)
}

function ConvertTo-RemoteHelpNameSet($Known) {
    # 받은 이름 = 배열(넘침 아님) 또는 묶음 @{ names; overflow }(ConvertFrom-Json 의 객체도) — 던지지 않는다.
    #   모델과 같은 해석: 배열 → 넘침 아님 · 배열이 아닌 객체 → overflow 가 참(bool)일 때만 넘침 · names 가 목록이 아니면 이름 없음(NamesOk = $false)
    $out = @{ Names = @(); Overflow = $false; IsSet = $false; NamesOk = $false }
    if ($null -eq $Known -or $Known -is [string]) { return $out }
    if ($Known -is [System.Collections.IList]) { $out.Names = @($Known); $out.NamesOk = $true; return $out }
    $names = $null; $over = $null
    if ($Known -is [System.Collections.IDictionary]) { $names = $Known['names']; $over = $Known['overflow'] }
    elseif ($Known -is [System.Management.Automation.PSCustomObject]) { $names = $Known.names; $over = $Known.overflow }
    else { return $out }
    $out.IsSet = $true
    $out.Overflow = (($over -is [bool]) -and $over)
    if ($names -is [System.Collections.IList]) { $out.Names = @($names); $out.NamesOk = $true }
    return $out
}

function Get-RemoteHelpNames($Text, $Known) {
    # 이름 수확(모델 harvest) → @{ Names = <긴 것 먼저>; Overflow }
    #   ★알려진 이름($Known)은 **원본 그대로** 합친다(설계 검토 발견 1 — 앞 판은 Trim·따옴표 제거·2자 이상을 $Known 에도 적용해
    #     한 글자 계정 `q` 와 `O'Brien` 꼴 계정을 잃었다). 버리는 것 = 정리 뒤 빈 글자열 · 넓은 빈칸뿐인 글자열 · 글자열이 아닌 것뿐.
    #   손질(앞뒤 빈칸 · 따옴표 제거 · 마지막 경로 조각 · 2자 이상)은 「더 얻는 이름」 만 만든다 · 표시 값은 따옴표를 떼기 전의 꼴도 이름.
    #   합친 뒤에 한도 64 — 65번째 새 이름에서 넘침(받은 묶음이 이미 넘쳤으면 넘침) · 상한에 닿아도 표시 줄 훑기를 멈추지 않는다(3R 발견 3).
    Initialize-RemoteHelpScrub
    $given = ConvertTo-RemoteHelpNameSet $Known
    $list = New-Object 'System.Collections.Generic.List[string]'
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    $state = @{ Overflow = ($given.IsSet -and $given.Overflow) }
    $put = {
        param([string]$value)
        if ($seen.Contains($value)) { return }
        if ($list.Count -ge $script:RhHarvestMax) { $state.Overflow = $true; return }
        [void]$seen.Add($value)
        $list.Add($value)
    }
    $add = {
        param([string]$raw)
        $whole = Get-RemoteHelpTrimWide (Get-RemoteHelpTidy $raw)
        $value = $whole.Replace('"', '').Replace("'", '')
        if ($whole.Length -ge 2) { & $put $whole }
        $cutWhole = [Math]::Max($whole.LastIndexOf([char]'\'), $whole.LastIndexOf([char]'/'))
        $piece = Get-RemoteHelpTrimWide ($whole.Substring($cutWhole + 1))
        if ($piece.Length -ge 2) { & $put $piece }
        if ($value.Length -ge 2) { & $put $value }
        $cut = [Math]::Max($value.LastIndexOf([char]'\'), $value.LastIndexOf([char]'/'))
        $piece = Get-RemoteHelpTrimWide ($value.Substring($cut + 1))
        if ($piece.Length -ge 2) { & $put $piece }
    }
    # ① 알려진 이름 원본 — 손질하지 않는다
    foreach ($name in $given.Names) {
        if (-not ($name -is [string])) { continue }
        $raw = Get-RemoteHelpTidy $name
        if ($raw.Length -gt 0 -and (Get-RemoteHelpTrimWide $raw).Length -gt 0) { & $put $raw }
    }
    # ② 알려진 이름에서 손질로 더 얻는 것
    foreach ($name in $given.Names) { if (($name -is [string]) -and $name.Length -gt 0) { & $add $name } }
    # ③ 글의 표시 줄(입력 전체를 정리한 뒤)
    $source = ''
    if ($null -ne $Text) { $source = Get-RemoteHelpTidy ([string]$Text) }
    foreach ($m in $script:RhHarvestRe.Matches($source)) {
        if ($state.Overflow) { break }
        if ($m.Groups[1].Success) { & $add $m.Groups[1].Value } elseif ($m.Groups[2].Success) { & $add $m.Groups[2].Value } else { & $add $m.Groups[3].Value }
    }
    # 긴 것 먼저(같은 길이는 넣은 차례 — 모델의 안정 정렬과 같다 · 가림 결과는 순서와 무관)
    $byLength = New-Object 'System.Collections.Generic.SortedDictionary[int,System.Collections.Generic.List[string]]'
    foreach ($name in $list) {
        $bucket = $null
        if (-not $byLength.TryGetValue(-$name.Length, [ref]$bucket)) { $bucket = New-Object 'System.Collections.Generic.List[string]'; $byLength[-$name.Length] = $bucket }
        $bucket.Add($name)
    }
    $sorted = New-Object 'System.Collections.Generic.List[string]'
    foreach ($bucket in $byLength.Values) { $sorted.AddRange($bucket) }
    return @{ Names = [string[]]$sorted.ToArray(); Overflow = [bool]$state.Overflow }
}

function Get-RemoteHelpCutTail([string]$Text, $MaxBytes) {
    # 끝에서부터 MaxBytes(UTF-8) 이하 — 서러게이트 짝을 가르지 않는다 · 선형(모델 cutTail)
    $size = 0
    $at = $Text.Length
    while ($at -gt 0) {
        $low = [int]$Text[$at - 1]
        $pair = ($low -ge 0xDC00 -and $low -le 0xDFFF -and $at -ge 2 -and [int]$Text[$at - 2] -ge 0xD800 -and [int]$Text[$at - 2] -le 0xDBFF)
        if ($pair) { $bytes = 4; $step = 2 }
        else {
            $step = 1
            if ($low -lt 0x80) { $bytes = 1 } elseif ($low -lt 0x800) { $bytes = 2 } else { $bytes = 3 }
        }
        if ($size + $bytes -gt $MaxBytes) { break }
        $size += $bytes
        $at -= $step
    }
    return $Text.Substring($at)
}

function Get-RemoteHelpCutHead([string]$Text, $MaxBytes) {
    $size = 0
    $at = 0
    $n = $Text.Length
    while ($at -lt $n) {
        $unit = [int]$Text[$at]
        $pair = ($unit -ge 0xD800 -and $unit -le 0xDBFF -and $at + 1 -lt $n -and [int]$Text[$at + 1] -ge 0xDC00 -and [int]$Text[$at + 1] -le 0xDFFF)
        if ($pair) { $bytes = 4; $step = 2 }
        else {
            $step = 1
            if ($unit -lt 0x80) { $bytes = 1 } elseif ($unit -lt 0x800) { $bytes = 2 } else { $bytes = 3 }
        }
        if ($size + $bytes -gt $MaxBytes) { break }
        $size += $bytes
        $at += $step
    }
    return $Text.Substring(0, $at)
}

function Get-RemoteHelpScrubClock {
    # 기본 시계(ms) — 제한 언어 모드에서는 Stopwatch 를 못 불러 던진다 → 까닭 clock(닫힌 실패)
    return ([System.Diagnostics.Stopwatch]::GetTimestamp() * 1000.0 / [System.Diagnostics.Stopwatch]::Frequency)
}

function Test-RemoteHelpScrubNumber($Value) {
    if (-not ($Value -is [double] -or $Value -is [int] -or $Value -is [long] -or $Value -is [single] -or $Value -is [decimal])) { return $false }
    $d = [double]$Value
    return (-not ([double]::IsNaN($d) -or [double]::IsInfinity($d)))
}

function Invoke-RemoteHelpScrubField($Text, $Names, $MaxBytes = $null, [string]$Keep = 'tail', $BudgetMs = $null, $Clock = $null, $UnitsMax = $null) {
    # 칸 하나의 처리(모델 pipeline.scrubField) — 순서가 명세다(까닭도 이 차례 · 둘 이상 걸리면 앞의 것):
    #   빈 글 = 빈 글(문지기·시계를 보지 않는 유일한 예외) → ⓪ 문지기 ㉠ 넘친 수확의 묶음이면 통째(harvest) ㉡ 크기 상한을 넘으면 통째(size)
    #   → 시계를 처음 읽음(고장이면 clock) → ① 받은 글 **전체**를 가림(도중에 예산 확인) → ② 그 뒤에 자름(UTF-8 바이트 · 글자를 가르지 않음) → 마지막 예산 확인
    #   통째 표식(15바이트)은 자르지 않는다. 돌려주는 것 = @{ Text; Full; Reason; Truncated; Result(가림 장부 · 통째면 $null) }
    $source = ''
    $full = { param($why) if ($source.Length -eq 0) { return @{ Text = ''; Full = $false; Reason = $null; Truncated = $false; Result = $null } }; return @{ Text = $script:RhScrubFull; Full = $true; Reason = $why; Truncated = $false; Result = $null } }
    try {
        if ($null -ne $Text) { $source = [string]$Text }
        if ($source.Length -eq 0) { return (& $full $null) }
        $set = ConvertTo-RemoteHelpNameSet $Names
        if ($set.IsSet -and $set.Overflow) { return (& $full 'harvest') }
        $limit = $script:RhFieldUnitsMax
        if ($null -ne $UnitsMax) { $limit = [int]$UnitsMax }
        if ($source.Length -gt $limit) { return (& $full 'size') }
        $tick = $null
        if ($null -ne $BudgetMs) {
            if (-not (Test-RemoteHelpScrubNumber $BudgetMs) -or [double]$BudgetMs -lt 0) { return (& $full 'clock') }
            $read = $Clock
            if ($null -eq $read) { $read = { Get-RemoteHelpScrubClock } }
            $budget = @{ Read = $read; Last = $null; Started = $null; Limit = [double]$BudgetMs }
            $readClock = {
                $now = $null
                try { $now = & $budget.Read } catch { throw 'RhScrubStop:clock' }
                if (-not (Test-RemoteHelpScrubNumber $now)) { throw 'RhScrubStop:clock' }
                $now = [double]$now
                if ($null -ne $budget.Last -and $now -lt $budget.Last) { throw 'RhScrubStop:clock' }
                $budget.Last = $now
                return $now
            }
            $budget.Started = & $readClock   # 시계를 처음 읽는다 — 고장이면 여기서 clock
            $tick = { if ((& $readClock) - $budget.Started -gt $budget.Limit) { throw 'RhScrubStop:budget' } }
        }
        $result = Invoke-RemoteHelpScrub $source $set.Names $tick
        if ($result.Full) { return (& $full $result.Reason) }
        if ($null -eq $MaxBytes) {
            if ($null -ne $tick) { & $tick }
            return @{ Text = $result.Text; Full = $false; Reason = $null; Truncated = $false; Result = $result }
        }
        if ($Keep -ceq 'head') { $kept = Get-RemoteHelpCutHead $result.Text ([int]$MaxBytes) } else { $kept = Get-RemoteHelpCutTail $result.Text ([int]$MaxBytes) }
        if ($null -ne $tick) { & $tick }   # 자르기까지가 예산 안이다
        return @{ Text = $kept; Full = $false; Reason = $null; Truncated = ($kept.Length -lt $result.Text.Length); Result = $result }
    } catch {
        return (& $full (Get-RemoteHelpScrubStopReason $_))
    }
}

function ConvertTo-RemoteHelpAttachment($Bytes, $Known, $MaxBytes = 921600, $BudgetMs = $null, $Clock = $null, $UnitsMax = $null) {
    # 글 첨부(모델 installerAttachment · 추정 없음) — 종류와 무관하게 전부 이 길(기록 · 설치 창 글자 · 환경 보고 · 프로세스 목록):
    #   빈 바이트 = $null(보내지 않음) → 크기 상한을 넘으면 읽지 않고 통째(size) → **엄격한 UTF-8 하나**로 읽음(UTF8Encoding($false,$true) ·
    #   UTF-16 은 머리표가 있어도 읽지 않는다 = 닫힌 실패 decode · master 결정 11-16) → NUL 글자가 있으면 통째(nul) → 맨 앞 U+FEFF 를 전부 뗌
    #   (뗀 뒤 비면 $null) → 이름 묶음 = 수확(그 글, $Known) → 칸 처리(전체 가림 → 끝에서 $MaxBytes 로 자름).
    #   돌려주는 것 = @{ Bytes(보낼 UTF-8 · 머리표 없음); Text; Full; Reason; Names; Overflow; Result } — 닫힌 실패면 <전부 지움> 한 낱말을 보낸다.
    $given = ConvertTo-RemoteHelpNameSet $Known
    if ($given.IsSet -and -not $given.NamesOk) { $given = @{ Names = @(); Overflow = $false; IsSet = $true; NamesOk = $true } }   # 모델 openNames — names 가 목록이 아닌 묶음 = 빈 묶음
    $send = {
        param([string]$out, $why, $set, $result)
        $names = $given.Names; $over = $given.Overflow
        if ($null -ne $set) { $names = $set.Names; $over = $set.Overflow }
        return @{ Bytes = [System.Text.Encoding]::UTF8.GetBytes($out); Text = $out; Full = ($null -ne $why); Reason = $why; Names = $names; Overflow = $over; Result = $result }
    }
    try {
        if ($null -eq $Bytes -or $Bytes.Length -eq 0) { return $null }
        $limit = $script:RhFieldUnitsMax
        if ($null -ne $UnitsMax) { $limit = [int]$UnitsMax }
        if ($Bytes.Length -gt $limit) { return (& $send $script:RhScrubFull 'size' $null $null) }
        $strict = New-Object System.Text.UTF8Encoding($false, $true)
        $text = $null
        try { $text = $strict.GetString([byte[]]$Bytes) } catch { return (& $send $script:RhScrubFull 'decode' $null $null) }
        if ($text.IndexOf([char]0) -ge 0) { return (& $send $script:RhScrubFull 'nul' $null $null) }
        $lead = 0
        while ($lead -lt $text.Length -and [int]$text[$lead] -eq 0xFEFF) { $lead++ }
        if ($lead -gt 0) { $text = $text.Substring($lead) }
        if ($text.Length -eq 0) { return $null }   # 머리표뿐인 파일 = 빈 파일과 같다
        $found = Get-RemoteHelpNames $text @{ names = $given.Names; overflow = $given.Overflow }
        $field = Invoke-RemoteHelpScrubField $text @{ names = $found.Names; overflow = $found.Overflow } $MaxBytes 'tail' $BudgetMs $Clock $UnitsMax
        $why = $null
        if ($field.Full) { $why = $field.Reason }
        return (& $send $field.Text $why $found $field.Result)
    } catch {
        return (& $send $script:RhScrubFull 'error' $null $null)
    }
}

function Get-RemoteHelpTailBytes([string]$Text, [int]$Max) {
    # 끝에서부터 Max 바이트(UTF-8) 이하 — 글자를 반으로 자르지 않는다
    $enc = [System.Text.Encoding]::UTF8
    if ($enc.GetByteCount($Text) -le $Max) { return $Text }
    $lo = 0; $hi = $Text.Length
    while ($lo -lt $hi) {
        $mid = [int][math]::Floor(($lo + $hi) / 2)
        if ($enc.GetByteCount($Text.Substring($mid)) -le $Max) { $hi = $mid } else { $lo = $mid + 1 }
    }
    if ($lo -lt $Text.Length -and [char]::IsLowSurrogate($Text[$lo])) { $lo++ }
    return $Text.Substring($lo)
}

function Get-RemoteHelpHeadBytes([string]$Text, [int]$Max) {
    $enc = [System.Text.Encoding]::UTF8
    if ($enc.GetByteCount($Text) -le $Max) { return $Text }
    $lo = 0; $hi = $Text.Length
    while ($lo -lt $hi) {
        $mid = [int][math]::Ceiling(($lo + $hi) / 2)
        if ($enc.GetByteCount($Text.Substring(0, $mid)) -le $Max) { $lo = $mid } else { $hi = $mid - 1 }
    }
    if ($lo -gt 0 -and [char]::IsHighSurrogate($Text[$lo - 1])) { $lo-- }
    return $Text.Substring(0, $lo)
}

# ── 재검사 — 번들 표·같은 문법(서버 코드를 가져오지 않은 독립 구현 · 맥판 JavaScript 와 한 줄씩 대응) ──
function Test-RemoteHelpSeq($Value) {
    # 양의 안전 정수만(1.5·"6"·2^53 은 아니다) — 형을 먼저 본다
    if (-not ($Value -is [int] -or $Value -is [long])) { return $false }
    return ($Value -gt 0 -and $Value -le 9007199254740991)
}

function Test-RemoteHelpPath($Table, [string]$Shell, [string]$Value) {
    if ($Value -cmatch '\A[\\/]' -or $Value.Contains(':')) { return $false }
    if ($Shell -ceq 'sh' -and $Value.Contains('\')) { return $false }
    $segments = $Value -split '[\\/]'
    if ($segments.Count -gt [int]$Table.max_path_segments) { return $false }
    foreach ($s in $segments) {
        if (-not ($s -cmatch '\A\.?[A-Za-z0-9_][A-Za-z0-9_.-]{0,62}\z')) { return $false }
        if ($s.EndsWith('.')) { return $false }
        # 장치 이름은 대소문자를 가리지 않는다(CON·con 둘 다 장치다)
        if ($s -imatch '\A(con|prn|aux|nul|com[0-9]|lpt[0-9])(\.|\z)') { return $false }
    }
    return $true
}

function Test-RemoteHelpSlot($Table, [string]$Shell, [string]$Slot, [string]$Value) {
    if ($Slot -ceq '<path>') { return (Test-RemoteHelpPath $Table $Shell $Value) }
    if ($Slot -ceq '<proc>') { return (@($Table.proc_names) -ccontains $Value) }
    if ($Slot -cmatch '\A<n:([0-9]+)-([0-9]+)>\z') {
        $lo = [int]$Matches[1]; $hi = [int]$Matches[2]
        if (-not ($Value -cmatch '\A(0|[1-9][0-9]{0,3})\z')) { return $false }
        return ([int]$Value -ge $lo -and [int]$Value -le $hi)
    }
    return ($Slot -ceq $Value)
}

function Test-RemoteHelpArgv($Table, [string]$Shell, $Argv) {
    # 돌려주는 것 = @{ Ok = $true; Entry = <표 줄>; Argv = <string[]> } 또는 @{ Ok = $false; Rule = '<규칙>' }
    if ($null -eq $Argv -or -not ($Argv -is [array]) -or $Argv.Count -eq 0) { return @{ Ok = $false; Rule = 'empty' } }
    if ($Argv.Count -gt [int]$Table.max_tokens) { return @{ Ok = $false; Rule = 'too_many_tokens' } }
    $tokenPattern = '\A(?:' + ([string]$Table.token_pattern).TrimStart('^').TrimEnd('$') + ')\z'
    foreach ($v in $Argv) {
        if (-not ($v -is [string]) -or $v.Length -eq 0) { return @{ Ok = $false; Rule = 'empty' } }
        if ($v.Length -gt [int]$Table.max_token_chars -or -not ($v -cmatch $tokenPattern)) { return @{ Ok = $false; Rule = 'char' } }
    }
    $tokens = [string[]]$Argv
    if ([System.Text.Encoding]::UTF8.GetByteCount(($tokens -join ' ')) -gt [int]$Table.max_command_bytes) { return @{ Ok = $false; Rule = 'too_long' } }
    $named = @($Table.entries | Where-Object { $_.shell -ceq $Shell -and ($_.usage -split ' ')[0] -ceq $tokens[0] })
    if ($named.Count -eq 0) { return @{ Ok = $false; Rule = 'unknown_command' } }
    foreach ($entry in $named) {
        $slots = $entry.usage -split ' '
        if ($slots.Count -ne $tokens.Count) { continue }
        $all = $true
        for ($i = 1; $i -lt $slots.Count; $i++) {
            if (-not (Test-RemoteHelpSlot $Table $Shell $slots[$i] $tokens[$i])) { $all = $false; break }
        }
        if ($all) { return @{ Ok = $true; Entry = $entry; Argv = $tokens } }
    }
    return @{ Ok = $false; Rule = 'usage_mismatch' }
}

# ── 실행 번호 기록 — 없으면 빈 목록 · 있는데 못 읽거나 깨졌으면 $null(아무것도 실행하지 않는다) ──
function Read-RemoteHelpExecuted {
    if (-not (Test-Path -LiteralPath $RemoteHelpSeqFile)) { return ,([long[]]@()) }
    $raw = $null
    try { $raw = [System.IO.File]::ReadAllText($RemoteHelpSeqFile, [System.Text.Encoding]::UTF8) } catch { return $null }
    $parsed = $null
    try { $parsed = ConvertFrom-Json -InputObject $raw -ErrorAction Stop } catch { return $null }
    if (-not ($parsed -is [array])) { return $null }
    foreach ($s in $parsed) { if (-not (Test-RemoteHelpSeq $s)) { return $null } }
    return ,([long[]]@($parsed))
}

function Save-RemoteHelpExecuted([long]$Seq) {
    # 돌려주는 것 = 'OK' · 'ALREADY' · 'LOCKED' · 'FAIL' — 임시 파일에 쓴 뒤 바꿔 끼운다(반쯤 쓴 기록을 남기지 않는다)
    #   두 창이 같은 번호를 동시에 남기지 못하게 이름 있는 잠금(Mutex)을 잡는다(검토 지적 — 잠금 없이 둘이 함께 읽으면 둘 다 OK 였다).
    #   2초 안에 못 잡으면 LOCKED(실행하지 않는다) · 앞 주인이 잠근 채 죽었으면(AbandonedMutexException) 넘겨받는다.
    #   쓴 바이트는 Flush($true) 로 디스크까지 내린 뒤 바꿔 끼운다(전원 단절 내구성).
    $mutex = New-Object System.Threading.Mutex($false, 'Local\JarvisRemoteHelpSeq')
    $held = $false
    try {
        try { $held = $mutex.WaitOne(2000) } catch [System.Threading.AbandonedMutexException] { $held = $true }
        if (-not $held) { return 'LOCKED' }
        $executed = Read-RemoteHelpExecuted
        if ($null -eq $executed) { return 'FAIL' }
        if ($executed -contains $Seq) { return 'ALREADY' }
        $json = '[' + ((@($executed) + $Seq | ForEach-Object { [string]$_ }) -join ',') + ']'
        $tmp = $RemoteHelpSeqFile + '.tmp'
        try {
            $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($json)
            $fs = New-Object System.IO.FileStream($tmp, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
            try { $fs.Write($bytes, 0, $bytes.Length); $fs.Flush($true) } finally { $fs.Dispose() }
            # ⚠백업 이름 자리에 $null 을 넘기면 PowerShell 이 빈 글("")로 바꿔 넘긴다 → Replace 가 「올바르지 않은 경로」로 던진다(첫 번호만 남고 그 뒤 명령은 FAIL 로 실행되지 않는다) — 진짜 null 은 [NullString]::Value
            if (Test-Path -LiteralPath $RemoteHelpSeqFile) { [System.IO.File]::Replace($tmp, $RemoteHelpSeqFile, [NullString]::Value) } else { [System.IO.File]::Move($tmp, $RemoteHelpSeqFile) }
        } catch { return 'FAIL' }
        $back = Read-RemoteHelpExecuted
        if ($null -eq $back -or -not ($back -contains $Seq)) { return 'FAIL' }
        return 'OK'
    } finally {
        if ($held) { try { $mutex.ReleaseMutex() } catch { } }
        $mutex.Dispose()
    }
}

# ── 경로 봉쇄 — 성분마다 재분석점(정션·심볼릭 링크)을 풀어 실제 경로로 · 끊어진 링크·고리 = $null ──
function Get-RemoteHelpCanonical([string]$Path, [int]$Depth = 0) {
    if ($Depth -gt 40) { return $null }
    $full = $null
    try { $full = [System.IO.Path]::GetFullPath($Path) } catch { return $null }
    $drive = [System.IO.Path]::GetPathRoot($full)
    if (-not $drive) { return $null }
    $current = $drive
    foreach ($seg in $full.Substring($drive.Length).Split([char[]]@('\', '/'), [System.StringSplitOptions]::RemoveEmptyEntries)) {
        $next = Join-Path $current $seg
        $item = Get-Item -LiteralPath $next -Force -ErrorAction SilentlyContinue
        if ($null -eq $item) { return $null }
        if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            $target = @($item.Target)[0]
            if (-not $target) { return $null }
            if (-not [System.IO.Path]::IsPathRooted($target)) { $target = Join-Path $current $target }
            $current = Get-RemoteHelpCanonical $target ($Depth + 1)
            if (-not $current) { return $null }
        } else {
            $current = $next
        }
    }
    return $current
}

function Resolve-RemoteHelpPath([string]$Rel) {
    # 작업 폴더에 한 성분씩 붙이며, 있는 성분마다 실제 경로가 작업 폴더의 실제 경로 안(성분 경계)인지 본다.
    #   돌려주는 것 = @{ Real = <실제 경로>; Rule = '' } · 밖 = Rule 'path_outside' · 없는 폴더 안의 이름 = Rule 'path_missing'
    #   아직 없는 성분은 링크일 수 없어 그대로 붙인다 — 단 **마지막 성분일 때만**(그 뒤에 성분이 더 있으면 열 실제 부모가 없다).
    $root = Get-RemoteHelpCanonical $JarvisHome
    if (-not $root) { return @{ Real = ''; Rule = 'path_outside' } }
    $current = $root
    $segments = $Rel.Split([char[]]@('\', '/'))
    for ($i = 0; $i -lt $segments.Count; $i++) {
        $next = Join-Path $current $segments[$i]
        $item = Get-Item -LiteralPath $next -Force -ErrorAction SilentlyContinue
        if ($null -eq $item) {
            if ($i -lt $segments.Count - 1) { return @{ Real = ''; Rule = 'path_missing' } }
            return @{ Real = $next; Rule = '' }
        }
        $real = Get-RemoteHelpCanonical $next
        if (-not $real) { return @{ Real = ''; Rule = 'path_outside' } }
        # 성분 경계 — install-jarvis-evil 은 install-jarvis 안이 아니다 · 대소문자는 가리지 않는다(윈도우 경로)
        if (-not ($real -ieq $root) -and -not $real.StartsWith($root.TrimEnd('\') + '\', [System.StringComparison]::OrdinalIgnoreCase)) { return @{ Real = ''; Rule = 'path_outside' } }
        $current = $real
    }
    return @{ Real = $current; Rule = '' }
}

function Get-RemoteHelpCysPath {
    # 설치기가 이미 쓰는 cys 찾기 규칙(Test-CysBody) · 절대 경로의 cys.exe 만 · PATH 조회 없음
    #   [6/10] 이 이번 실행에서 확정한 본체 폴더가 먼저 — 설치 목록이 가리키는 옛 폴더의 cys.exe 를 먼저 부르지 않는다
    if ($script:CysBodyDir) {
        $c = Join-Path $script:CysBodyDir 'cys.exe'
        if ([System.IO.Path]::IsPathRooted($c) -and (Test-Path -LiteralPath $c -PathType Leaf)) { return $c }
    }
    $b = Test-CysBody
    if ($b.Cli -and [System.IO.Path]::IsPathRooted($b.Cli) -and ((Split-Path -Leaf $b.Cli) -ieq 'cys.exe') -and (Test-Path -LiteralPath $b.Cli -PathType Leaf)) { return $b.Cli }
    return ''
}

# ── 핸들로 읽기 — 파일·폴더를 읽는 줄은 **연 핸들로만** 읽는다(검토 지적 BLOCKER) ──
#   이름을 확인한 뒤 cmdlet(또는 다시 여는 호출)이 그 이름을 열면, 그 사이 **조상 폴더**를 정션으로 바꿔 끼운 것을 따라간다 —
#   글자 경로(FullName)도 마지막 성분의 속성도 그대로라 이름만 보는 검사로는 못 막는다(검토 재현).
#   ⇒ ①작업 폴더를 핸들로 연다 ②<path> 를 **이음줄을 따라가지 않고** 연다 ③**연 핸들의 최종 경로**(운영체제가 지금 푼 실제 자리)가
#     작업 폴더 핸들의 최종 경로 아래이고 연 것 자체가 재분석점이 아닐 때만 ④읽기·목록은 그 핸들로 한다(이름을 다시 열지 않는다).
#   공유 방식에 「지우기」가 없다 = 핸들이 열려 있는 동안 그 파일·폴더의 이름을 바꾸거나 지울 수 없다.
#   .NET Framework 에는 「핸들의 최종 경로」와 「핸들로 폴더 목록 읽기」가 없다 ⇒ 운영체제 함수를 직접 부른다(Add-Type).
#   ⚠Add-Type 을 못 쓰는 기계(제한 언어 모드·코드 실행 정책)는 이 줄들을 실행하지 않는다(path_outside · 닫힌 쪽 · 기록 한 줄).
#   잔여(정직): 작업 폴더 안 **밖 파일의 하드 링크**는 같은 파일이라 통과한다 — 그것을 만들 계정은 명령 없이도 그 파일을 읽는다.
$RemoteHelpFsSource = @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.Win32.SafeHandles;

public static class JarvisRemoteHelpFs
{
    const uint GENERIC_READ = 0x80000000;
    const uint FILE_SHARE_READ = 0x00000001;
    const uint FILE_SHARE_WRITE = 0x00000002;
    const uint OPEN_EXISTING = 3;
    const uint FILE_FLAG_BACKUP_SEMANTICS = 0x02000000;
    const uint FILE_FLAG_OPEN_REPARSE_POINT = 0x00200000;
    const int FILE_BASIC_INFO_CLASS = 0;
    const int FILE_ID_BOTH_DIR_INFO_CLASS = 10;
    const int FILE_ID_BOTH_DIR_RESTART_INFO_CLASS = 11;
    const int ERROR_NO_MORE_FILES = 18;
    const int ATTR_DIRECTORY = 0x10;
    const int ATTR_REPARSE_POINT = 0x400;

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern SafeFileHandle CreateFileW(string name, uint access, uint share, IntPtr security, uint disposition, uint flags, IntPtr template);

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern uint GetFinalPathNameByHandleW(SafeFileHandle handle, StringBuilder path, uint size, uint flags);

    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GetFileInformationByHandleEx(SafeFileHandle handle, int infoClass, IntPtr buffer, uint size);

    // 이음줄을 따라가지 않는다(FILE_FLAG_OPEN_REPARSE_POINT) · 폴더도 연다(FILE_FLAG_BACKUP_SEMANTICS) · 공유에 지우기 없음
    public static SafeFileHandle Open(string path)
    {
        SafeFileHandle h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, IntPtr.Zero, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS | FILE_FLAG_OPEN_REPARSE_POINT, IntPtr.Zero);
        if (h.IsInvalid) { int e = Marshal.GetLastWin32Error(); h.Dispose(); throw new Win32Exception(e); }
        return h;
    }

    public static string FinalPath(SafeFileHandle h)
    {
        StringBuilder sb = new StringBuilder(1024);
        uint n = GetFinalPathNameByHandleW(h, sb, (uint)sb.Capacity, 0);
        if (n >= sb.Capacity) { sb = new StringBuilder((int)n + 1); n = GetFinalPathNameByHandleW(h, sb, (uint)sb.Capacity, 0); }
        if (n == 0 || n >= sb.Capacity) throw new Win32Exception(Marshal.GetLastWin32Error());
        string p = sb.ToString();
        if (p.StartsWith(@"\\?\UNC\", StringComparison.Ordinal)) return @"\\" + p.Substring(8);
        if (p.StartsWith(@"\\?\", StringComparison.Ordinal)) return p.Substring(4);
        return p;
    }

    static int Attributes(SafeFileHandle h)
    {
        IntPtr buf = Marshal.AllocHGlobal(40);
        try
        {
            if (!GetFileInformationByHandleEx(h, FILE_BASIC_INFO_CLASS, buf, 40)) throw new Win32Exception(Marshal.GetLastWin32Error());
            return Marshal.ReadInt32(buf, 32);
        }
        finally { Marshal.FreeHGlobal(buf); }
    }

    public static bool IsReparse(SafeFileHandle h) { return (Attributes(h) & ATTR_REPARSE_POINT) != 0; }

    public static bool IsDirectory(SafeFileHandle h) { return (Attributes(h) & ATTR_DIRECTORY) != 0; }

    // 경로 성분 경계 — install-jarvis-evil 은 install-jarvis 아래가 아니다 · 대소문자는 가리지 않는다
    public static bool Under(string path, string root)
    {
        string r = root.TrimEnd('\\');
        return path.Equals(r, StringComparison.OrdinalIgnoreCase) || path.StartsWith(r + "\\", StringComparison.OrdinalIgnoreCase);
    }

    // 폴더 목록을 **그 핸들로** 읽는다(FILE_ID_BOTH_DIR_INFO · 이름 칸 = 104바이트 자리)
    public static string[] List(SafeFileHandle h)
    {
        List<string> lines = new List<string>();
        const int size = 65536;
        IntPtr buf = Marshal.AllocHGlobal(size);
        try
        {
            int infoClass = FILE_ID_BOTH_DIR_RESTART_INFO_CLASS;
            while (true)
            {
                if (!GetFileInformationByHandleEx(h, infoClass, buf, size))
                {
                    int e = Marshal.GetLastWin32Error();
                    if (e == ERROR_NO_MORE_FILES) break;
                    throw new Win32Exception(e);
                }
                infoClass = FILE_ID_BOTH_DIR_INFO_CLASS;
                int offset = 0;
                while (true)
                {
                    IntPtr p = new IntPtr(buf.ToInt64() + offset);
                    int next = Marshal.ReadInt32(p, 0);
                    long written = Marshal.ReadInt64(p, 24);
                    long length = Marshal.ReadInt64(p, 40);
                    int attrs = Marshal.ReadInt32(p, 56);
                    int nameBytes = Marshal.ReadInt32(p, 60);
                    string name = Marshal.PtrToStringUni(new IntPtr(p.ToInt64() + 104), nameBytes / 2);
                    if (name != "." && name != "..")
                    {
                        string mode = ((attrs & ATTR_DIRECTORY) != 0 ? "d" : "-") + ((attrs & ATTR_REPARSE_POINT) != 0 ? "l" : "-");
                        lines.Add(mode + "  " + DateTime.FromFileTimeUtc(written).ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture) + "Z  " + length.ToString(CultureInfo.InvariantCulture).PadLeft(12) + "  " + name);
                    }
                    if (next == 0) break;
                    offset += next;
                }
            }
        }
        finally { Marshal.FreeHGlobal(buf); }
        return lines.ToArray();
    }
}
'@

function Initialize-RemoteHelpFs {
    if (-not ('JarvisRemoteHelpFs' -as [type])) { Add-Type -TypeDefinition $RemoteHelpFsSource -Language CSharp -ErrorAction Stop }
}

function Open-RemoteHelpLeaf([string]$Path) {
    # 이음줄을 따라가지 않고 연다(시험 tests/remote-help-ps1-escape.ps1 이 이 자리를 바꿔 끼워 「여는 순간의 교체」를 재현한다)
    return [JarvisRemoteHelpFs]::Open($Path)
}

function Invoke-RemoteHelpHandleRead([string]$Name, $Handle, [int]$Tail, [string]$Label) {
    # 연 핸들로 읽는다 — 이름을 다시 열지 않는다. 돌려주는 것 = Invoke-RemoteHelpLaunch 와 같다 · 핸들은 부르는 쪽이 닫는다.
    #   60초 상한 = 같은 프로세스 안의 따로 도는 러너(핸들은 프로세스를 못 건넌다 — Start-Job 은 새 프로세스라 쓸 수 없다).
    #   시간을 넘기면 핸들을 먼저 닫아 읽기를 끊고 러너를 멈춘다(운영체제 호출 한가운데서는 즉시 안 멈출 수 있다 · 윈도우 실기 필요).
    if ($null -eq $Handle) {
        # 없는 이름(열지 않았다) · 못 열었다 — Test-Path 의 답은 「없다」 · 읽기 명령은 실패를 말한다
        if ($Name -ceq 'Test-Path') { return @{ Refused = ''; Rc = 0; TimedOut = $false; Output = "False`r`n" } }
        return @{ Refused = ''; Rc = 1; TimedOut = $false; Output = "cannot open`r`n" }
    }
    if ($Name -ceq 'Test-Path') { return @{ Refused = ''; Rc = 0; TimedOut = $false; Output = "True`r`n" } }
    $runner = [System.Management.Automation.PowerShell]::Create()
    try {
        [void]$runner.AddScript({
            param($name, $handle, $tail, $label)
            $folder = [JarvisRemoteHelpFs]::IsDirectory($handle)
            if ($name -ceq 'Get-ChildItem') {
                if ($folder) { return (@([JarvisRemoteHelpFs]::List($handle)) -join "`r`n") }
                $fs = New-Object System.IO.FileStream($handle, [System.IO.FileAccess]::Read)
                return ('--  ' + $fs.Length + '  ' + $label)
            }
            if ($folder) { throw ($label + ' is a directory') }
            $stream = New-Object System.IO.FileStream($handle, [System.IO.FileAccess]::Read)
            if ($name -ceq 'Get-FileHash') { return (Get-FileHash -InputStream $stream -Algorithm SHA256 | Format-List Algorithm, Hash | Out-String -Width 160) }
            # 끝 N줄 — 5.1 기본 인코딩으로 읽고(BOM 이 있으면 그것) 끝 N줄만 남긴다
            $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::Default, $true)
            $keep = New-Object System.Collections.Generic.Queue[string]
            while ($null -ne ($line = $reader.ReadLine())) {
                $keep.Enqueue($line)
                if ($keep.Count -gt $tail) { [void]$keep.Dequeue() }
            }
            return (@($keep) -join "`r`n")
        }).AddArgument($Name).AddArgument($Handle).AddArgument($Tail).AddArgument($Label)
        $async = $runner.BeginInvoke()
        if (-not $async.AsyncWaitHandle.WaitOne($RemoteHelpCmdTimeout * 1000)) {
            $Handle.Dispose()
            try { [void]$runner.BeginStop($null, $null) } catch { }
            return @{ Refused = ''; Rc = $null; TimedOut = $true; Output = '' }
        }
        $out = @()
        try { $out = @($runner.EndInvoke($async)) } catch { }
        $errors = ($runner.Streams.Error | Out-String -Width 160)
        return @{ Refused = ''; Rc = $(if ($runner.HadErrors) { 1 } else { 0 }); TimedOut = $false; Output = (($out | Out-String -Width 160) + $errors) }
    } finally {
        $runner.Dispose()
    }
}

function Invoke-RemoteHelpFsCommand([string]$Name, $Values, [string]$RealPath, [int]$PathIndex, [string]$Root) {
    # 작업 폴더 목록(<path> 없음) · 폴더 목록 · 끝 N줄 · 지문 · 있음 — 돌려주는 것 = Invoke-RemoteHelpLaunch 와 같다
    $rootHandle = $null
    $handle = $null
    try {
        try {
            Initialize-RemoteHelpFs
            $rootHandle = [JarvisRemoteHelpFs]::Open($Root)
        } catch {
            Write-Log ('remote help: handle open unavailable - ' + $_.Exception.Message)
            return @{ Refused = 'path_outside' }
        }
        if ([JarvisRemoteHelpFs]::IsReparse($rootHandle)) { return @{ Refused = 'path_outside' } }
        $label = '.'
        if ($PathIndex -lt 1) {
            $handle = $rootHandle
        } else {
            $label = Split-Path -Leaf $RealPath
            $leaf = Get-Item -LiteralPath $RealPath -Force -ErrorAction SilentlyContinue
            if ($null -ne $leaf -and ($leaf.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { return @{ Refused = 'path_changed' } }
            if ($null -ne $leaf) {
                try { $handle = Open-RemoteHelpLeaf $RealPath } catch { $handle = $null }
                if ($null -ne $handle) {
                    # 연 뒤의 불일치 = path_outside(계약 9-4 ④ — 연 것이 작업 폴더 안의 그 이름이라고 말할 수 없다)
                    $inside = $false
                    try { $inside = (-not [JarvisRemoteHelpFs]::IsReparse($handle)) -and [JarvisRemoteHelpFs]::Under([JarvisRemoteHelpFs]::FinalPath($handle), [JarvisRemoteHelpFs]::FinalPath($rootHandle)) } catch { $inside = $false }
                    if (-not $inside) { return @{ Refused = 'path_outside' } }
                }
            }
        }
        $tail = 0
        for ($i = 0; $i + 1 -lt $Values.Count; $i += 2) { if ($Values[$i] -ceq '-Tail') { $tail = [int]$Values[$i + 1] } }
        return (Invoke-RemoteHelpHandleRead $Name $handle $tail $label)
    } finally {
        if ($null -ne $handle -and -not [object]::ReferenceEquals($handle, $rootHandle)) { $handle.Dispose() }
        if ($null -ne $rootHandle) { $rootHandle.Dispose() }
    }
}

function Invoke-RemoteHelpLaunch($Entry, [string[]]$Argv, [string]$RealPath, [int]$PathIndex) {
    # 돌려주는 것 = @{ Refused = '<규칙>' 또는 ''; Rc; TimedOut; Output }
    # 두 모양뿐이다 — cmdlet + 이름-값 해시테이블 · cys 절대 경로 + 인자 배열. 명령줄 글을 만들지 않는다.
    $cwd = Get-RemoteHelpCanonical $JarvisHome
    if (-not $cwd) { return @{ Refused = 'path_outside' } }
    $values = New-Object System.Collections.Generic.List[string]
    for ($i = 1; $i -lt $Argv.Count; $i++) { $values.Add($Argv[$i]) }
    # 파일·폴더를 읽는 줄(<path> 가 있는 줄 · 작업 폴더 맨 위 목록)은 작업(Start-Job)으로 보내지 않고 **핸들로만** 읽는다
    if ($Entry.exec -ceq 'cmdlet' -and ($PathIndex -ge 1 -or $Argv[0] -ceq 'Get-ChildItem')) {
        return (Invoke-RemoteHelpFsCommand $Argv[0] $values $RealPath $PathIndex $cwd)
    }
    if ($Entry.exec -ceq 'cmdlet') {
        $params = @{}
        for ($i = 0; $i + 1 -lt $values.Count; $i += 2) { $params[$values[$i].Substring(1)] = $values[$i + 1] }
        $job = Start-Job -ScriptBlock {
            param($name, $params, $cwd)
            Set-Location -LiteralPath $cwd
            $state = @{ Ok = $true }
            # 표의 cmdlet 줄 가운데 net.check(Test-NetConnection · NetTCPIP)·av.status(Get-MpComputerStatus · Defender/ConfigDefender)는
            #   윈도우에서 **함수**(스크립트·CDXML)다 — Cmdlet 으로만 찾으면 늘 던져 한 번도 돌지 못했다(review-fix-jarvis-1115 · c0-ops-2).
            #   함수는 그 이름을 내놓기로 정해진 운영체제 모듈에서 온 것만 받는다(같은 이름의 다른 함수는 실행하지 않는다).
            $fnModules = @{ 'Test-NetConnection' = @('NetTCPIP'); 'Get-MpComputerStatus' = @('Defender', 'ConfigDefender') }
            $command = Get-Command -Name $name -CommandType Cmdlet -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($null -eq $command -and $fnModules.ContainsKey($name)) {
                $command = Get-Command -Name $name -CommandType Function -ErrorAction SilentlyContinue |
                    Where-Object { $fnModules[$name] -contains [string]$_.ModuleName } | Select-Object -First 1
            }
            if ($null -eq $command) { throw ('명령을 찾지 못했습니다: ' + $name) }
            $text = & $command @params 2>&1 | ForEach-Object { if ($_ -is [System.Management.Automation.ErrorRecord]) { $state.Ok = $false }; $_ } | Out-String -Width 160
            [pscustomobject]@{ Output = $text; Rc = $(if ($state.Ok) { 0 } else { 1 }) }
        } -ArgumentList $Argv[0], $params, $cwd
    } elseif ($Entry.exec -ceq 'cys') {
        $cysPath = Get-RemoteHelpCysPath
        if (-not $cysPath) { return @{ Refused = 'cys_not_found' } }
        $cysArgs = $values.ToArray()
        $job = Start-Job -ScriptBlock {
            param($cysPath, $cysArgs, $cwd)
            Set-Location -LiteralPath $cwd
            # 표의 읽기 명령이 cys 데몬을 깨우지 않게 한다(설치기가 자기 조회에 거는 것과 같은 안전장치 · 검토 지적)
            $prev = $env:CYS_NO_AUTOSTART
            $env:CYS_NO_AUTOSTART = '1'
            try {
                $text = & $cysPath @cysArgs 2>&1 | Out-String -Width 160
                $rc = $LASTEXITCODE
            } finally { $env:CYS_NO_AUTOSTART = $prev }
            [pscustomobject]@{ Output = $text; Rc = $rc }
        } -ArgumentList $cysPath, $cysArgs, $cwd
    } else {
        return @{ Refused = 'exec' }
    }
    $done = Wait-Job -Job $job -Timeout $RemoteHelpCmdTimeout
    if ($null -eq $done) {
        Stop-Job -Job $job -ErrorAction SilentlyContinue
        Remove-Job -Job $job -Force -ErrorAction SilentlyContinue
        return @{ Refused = ''; Rc = $null; TimedOut = $true; Output = '' }
    }
    $result = @(Receive-Job -Job $job -ErrorAction SilentlyContinue 2>&1)
    Remove-Job -Job $job -Force -ErrorAction SilentlyContinue
    $last = $result | Where-Object { $null -ne $_ -and $null -ne $_.PSObject.Properties['Output'] } | Select-Object -Last 1
    if ($null -eq $last) { return @{ Refused = ''; Rc = 1; TimedOut = $false; Output = ($result | Out-String -Width 160) } }
    return @{ Refused = ''; Rc = $last.Rc; TimedOut = $false; Output = [string]$last.Output }
}

function Send-RemoteHelpAck([long]$Seq, [string]$Status, $Rc, [string]$Tail) {
    $body = [ordered]@{ seq = $Seq; status = $Status; rc = $Rc; output_tail = $Tail } | ConvertTo-Json -Compress
    return (Invoke-RemoteHelpHttp 'POST' ('/api/help/' + $script:RhId + '/ack') $body).Code
}

function Send-RemoteHelpDecline([long]$Seq, [string]$Rule) {
    # 돌려주는 것 = 0 계속 · 3 서버가 닫았다(410)
    if ((Send-RemoteHelpAck $Seq 'declined' $null ('policy:' + $Rule)) -eq 410) { return 3 }
    return 0
}


function Invoke-RemoteHelpCommand([long]$Seq, $Entry, [string[]]$Argv) {
    # 계약 9-4절 3~7 — 표·문법을 통과한 명령 하나. 돌려주는 것 = Invoke-RemoteHelpTick 과 같다.
    $slots = $Entry.usage -split ' '
    $pathIndex = -1; $rel = ''; $first = $null
    for ($i = 1; $i -lt $slots.Count; $i++) {
        if ($slots[$i] -ceq '<path>') {
            if ($pathIndex -ge 0) { return (Send-RemoteHelpDecline $Seq 'path_count') }
            $pathIndex = $i; $rel = $Argv[$i]
            # 밖(path_outside) · 없는 폴더 안의 이름(path_missing) — 표시·번호 기록 **전에** 거절한다
            $first = Resolve-RemoteHelpPath $rel
            if ($first.Rule) { return (Send-RemoteHelpDecline $Seq $first.Rule) }
        }
    }
    if (-not ($Entry.exec -ceq 'cmdlet' -or $Entry.exec -ceq 'cys')) { return (Send-RemoteHelpDecline $Seq 'exec') }
    if ($Entry.exec -ceq 'cys' -and -not (Get-RemoteHelpCysPath)) { return (Send-RemoteHelpDecline $Seq 'cys_not_found') }
    # 4 명령 글 = argv 를 공백 한 칸으로 이은 것 · 확인 대기 없이 창에 찍는다
    Say ('     운영팀 명령: ' + ($Argv -join ' '))
    # 5 번호를 실행 **전에** 남긴다 — 이미 있으면 다시 돌리지 않는다 · 못 남기면 실행 0 · 다른 창이 기록 중이면 거절(policy:seq_lock)
    $saved = Save-RemoteHelpExecuted $Seq
    if ($saved -ceq 'ALREADY') { return 0 }
    if ($saved -ceq 'LOCKED') { return (Send-RemoteHelpDecline $Seq 'seq_lock') }
    if ($saved -cne 'OK') { Say '     실행 기록을 남기지 못해 이 명령을 실행하지 않고 멈춥니다.'; return 2 }
    # 6 경로를 실행 직전에 한 번 더 푼다 — 처음과 다르면(그 사이 링크가 생겼다 · 폴더가 사라졌다) 실행하지 않는다
    $real = @{ Real = ''; Rule = '' }
    if ($pathIndex -ge 1) {
        $real = Resolve-RemoteHelpPath $rel
        if ($real.Rule -or -not ($real.Real -ieq $first.Real)) { return (Send-RemoteHelpDecline $Seq 'path_changed') }
    }
    $run = Invoke-RemoteHelpLaunch $Entry $Argv $real.Real $pathIndex
    if ($run.Refused) { return (Send-RemoteHelpDecline $Seq $run.Refused) }
    # 7 결과 — 끝 4KB · 보고 때 모은 이름으로 스크럽
    $output = [string]$run.Output
    $rc = $run.Rc
    if ($run.TimedOut) { $output = $output + "`ntimeout:" + $RemoteHelpCmdTimeout + 's'; $rc = $null }
    #   칸 처리(가림 v3) — 이름 묶음 = 보고 때 묶음(넘침 보존) + 이 결과 글에서 다시 수확(맥 modeAck · 서버 ackCommand 와 같은 꼴 · 검증 H2) ·
    #   전체를 가린 뒤 끝 4KB · 수확이 던지면(제한 언어 모드) 넘친 묶음 = 통째 가림
    try { $cmdFound = Get-RemoteHelpNames $output $script:RhNames; $cmdNames = @{ names = $cmdFound.Names; overflow = $cmdFound.Overflow } }
    catch { $cmdNames = @{ names = [string[]]@(); overflow = $true } }
    $tail = (Invoke-RemoteHelpScrubField $output $cmdNames 4096 'tail' $script:RhScrubBudgetMs).Text
    if ((Send-RemoteHelpAck $Seq 'ran' $rc $tail) -eq 410) { return 3 }
    return 0
}

function Show-RemoteHelpAnswer($Poll) {
    # 처방 표시 — 운영팀 글이라도 화면 제어 글자(색·커서·방향 바꿈)는 지우고, 바뀌었을 때만 한 번 찍는다
    $answer = $Poll.answer
    if ($null -eq $answer -or -not ($answer.text -is [string])) { return }
    $number = ''
    if ($answer.action_no -is [int] -or $answer.action_no -is [long]) { $number = '(조치 ' + $answer.action_no + ')' }
    $class = (@(@(0x00, 0x09), @(0x0B, 0x1F), @(0x7F, 0x9F), @(0x200E, 0x200F), @(0x202A, 0x202E), @(0x2066, 0x2069)) | ForEach-Object {
        [regex]::Escape([string][char]$_[0]) + '-' + [regex]::Escape([string][char]$_[1])
    }) -join ''
    $text = [regex]::Replace($answer.text, '[' + $class + ']', '')
    $shown = '     처방' + $number + ': ' + (($text -split "`r?`n") -join ("`n" + '       '))
    if ($shown -cne $script:RhLastAnswer) {
        $script:RhLastAnswer = $shown
        Say $shown
    }
}

# 계약 7-8절 과 같은 뜻 — ⚠이 파일은 사람에게 「줄」을 말하지 않는다 · 다시 하는 방법은 끝맺음이 명령 전체로 인쇄한다
function Show-RemoteHelpEnded {
    Say '     원격 해결이 끝났습니다 · 아래 「다시 하시는 법」대로 다시 실행하시면 새 보고로 이어집니다.'
    $script:ShowRerun = $true
}

function Invoke-RemoteHelpTick([string]$Text) {
    # 돌려주는 것 = 0 계속 · 1 대화 닫힘 · 2 실행 기록을 못 믿어 멈춤 · 3 서버가 닫았다(410)
    $poll = $null
    try { $poll = ConvertFrom-Json -InputObject $Text -ErrorAction Stop } catch { return 0 }
    if ($null -eq $poll) { return 0 }
    Receive-CaptureRequest $poll.capture   # v0.3.20 — 촬영 요청은 이 답에도 실려 온다(계약 5절 ②)
    Invoke-CaptureRequested
    Show-RemoteHelpAnswer $poll
    $session = $poll.session
    if ($null -eq $session -or -not ($session.open -is [bool]) -or -not $session.open) { return 1 }
    $executed = Read-RemoteHelpExecuted
    if ($null -eq $executed) { Say '     실행 기록 파일을 읽을 수 없어 명령을 실행하지 않고 멈춥니다.'; return 2 }
    $table = ConvertFrom-Json -InputObject $RemoteHelpTableJson
    foreach ($m in @($session.messages)) {
        if (-not ($m -is [System.Management.Automation.PSCustomObject])) { continue }
        if (-not ($m.kind -is [string]) -or -not ($m.kind -ceq 'command')) { continue }
        if (-not (Test-RemoteHelpSeq $m.seq)) { continue }
        $seq = [long]$m.seq
        if (-not ($m.ack -is [System.Management.Automation.PSCustomObject]) -or -not ($m.ack.status -is [string]) -or -not ($m.ack.status -ceq 'pending')) { continue }
        if (-not ($m.sig -is [string]) -or -not ($m.sig -cmatch '\A[0-9a-f]{64}\z')) { continue }
        if ($executed -contains $seq) { continue }
        if (-not ($m.shell -is [string]) -or -not ($m.shell -ceq 'ps1')) {
            if ((Send-RemoteHelpDecline $seq 'shell') -eq 3) { return 3 }
            continue
        }
        if (-not ($m.table_version -is [string]) -or -not ($m.table_version -ceq $table.version)) {
            if ((Send-RemoteHelpDecline $seq 'table_version') -eq 3) { return 3 }
            continue
        }
        # 명령의 글 칸은 읽지 않는다 — 실행에 닿는 입력은 argv 하나뿐이다
        $verdict = Test-RemoteHelpArgv $table 'ps1' $m.argv
        if (-not $verdict.Ok) {
            if ((Send-RemoteHelpDecline $seq $verdict.Rule) -eq 3) { return 3 }
            continue
        }
        $state = @(Invoke-RemoteHelpCommand $seq $verdict.Entry $verdict.Argv)[-1]
        if ($state -ne 0) { return $state }
    }
    return 0
}

function Save-RemoteHelpToken([string]$Token) {
    # 출처 토큰은 이 기계에만 두고 본인만 읽게 한다(상속 권한을 끊고 지금 사용자 하나만).
    #   돌려주는 것 = $true 두었다 · $false 못 두었다(파일을 지웠다 — 부르는 쪽이 토큰을 메모리에서도 버린다).
    #   ★권한을 **먼저** 건 빈 파일을 만든 뒤 쓴다(검토 지적) — 앞 판은 토큰을 쓴 뒤 권한을 걸어, 권한이 실패하면 상속 권한 파일에 토큰이 남았다.
    try {
        $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($RemoteHelpTokenFile)
        [System.IO.File]::WriteAllBytes($full, [byte[]]@())
        $acl = New-Object System.Security.AccessControl.FileSecurity
        $acl.SetAccessRuleProtection($true, $false)
        $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
        $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($me, 'FullControl', 'Allow')))
        Set-Acl -LiteralPath $full -AclObject $acl -ErrorAction Stop
        # 있는 파일에 쓰면 권한은 그대로 남는다(내용만 바뀐다)
        [System.IO.File]::WriteAllText($full, ($Token + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
        return $true
    } catch {
        Remove-Item -LiteralPath $RemoteHelpTokenFile -Force -ErrorAction SilentlyContinue
        Write-Log 'remote help: client token file not restricted - token discarded'
        return $false
    }
}

function Get-RemoteHelpLogTail([string]$LogText, [bool]$Over) {
    # 보고 log_tail — 기록 전체를 보고 묶음($script:RhNames)으로 가린 뒤 끝 200줄 → 끝 128,000 바이트(가림 앞에서 줄이지 않는다 · 검증 H1)
    if ($Over) { return $script:RhScrubFull }
    $field = Invoke-RemoteHelpScrubField $LogText $script:RhNames $null 'tail' $script:RhScrubBudgetMs
    if ($field.Full) { return $field.Text }
    $lines = $field.Text.Split([char]10)
    $kept = $field.Text
    if ($lines.Count -gt 200) { $kept = [string]::Join("`n", $lines, $lines.Count - 200, 200) }
    return (Get-RemoteHelpCutTail $kept 128000)
}

function Send-RemoteHelpReport {
    # 돌려주는 것 = $true 보고 번호를 받았다
    $envText = ''
    $logText = ''
    try { if (Test-Path -LiteralPath $ReportFile) { $envText = [System.IO.File]::ReadAllText($ReportFile, [System.Text.Encoding]::UTF8) } } catch { }
    # 기록 파일은 UTF-8 로 쓰였다(Write-Log · v0.3.18) — 같은 글자표로 읽는다
    #   가림 v3(검증 H1): 기록 **전체**로 수확·가린 뒤에 끝 200줄로 자른다(맥 modeReport · 서버 help-core 와 같은 순서) — 앞 판은 200줄로 먼저 잘라
    #   창 밖 표시 줄에서만 알 수 있는 이름이 남았다. 크기 문지기 = 파일 바이트 수가 칸 상한을 넘으면 읽지 않고 log_tail 통째 가림(size).
    $logOver = $false
    try {
        if (Test-Path -LiteralPath $LogFile) {
            if ((New-Object System.IO.FileInfo($LogFile)).Length -gt $script:RhFieldUnitsMax) { $logOver = $true }
            else { $logText = (@(Get-Content -LiteralPath $LogFile -Encoding UTF8 -ErrorAction Stop) -join "`n") }
        }
    } catch { }
    # 멈춘 단계 = 이 실행이 마지막으로 찍은 [n/10]
    $step = '0/10'
    for ($i = $script:StepLog.Count - 1; $i -ge 0; $i--) {
        if ([string]$script:StepLog[$i] -cmatch '\A\[([0-9]{1,2}/[0-9]{1,2})\]') { $step = $Matches[1]; break }
    }
    # 이 컴퓨터가 아는 로그인 이름 — 표시 없이 나와도 지운다(서버는 표시된 이름만 안다)
    $known = @($env:USERNAME, (Split-Path -Leaf $env:USERPROFILE))
    try { $known += [System.Security.Principal.WindowsIdentity]::GetCurrent().Name } catch { }
    # 이름 묶음(가림 v3) — 알려진 이름은 원본 그대로 · 넘치면 두 칸 모두 통째 가림 · 수확이 던지면(제한 언어 모드 = 형식 생성 불가) 넘친 묶음 = 두 칸 통째 가림(원문을 보내지 않는다)
    try { $found = Get-RemoteHelpNames ($envText + "`n" + $logText) $known; $script:RhNames = @{ names = $found.Names; overflow = $found.Overflow } }
    catch { Write-Log ('remote help: name harvest failed (두 칸 통째 가림): ' + $_.Exception.GetType().Name); $script:RhNames = @{ names = [string[]]@(); overflow = $true } }
    $fields = [ordered]@{
        code              = $script:JCode
        step              = $step
        os                = 'win'
        installer_version = $InstallerVersion
        env_report        = (Invoke-RemoteHelpScrubField $envText $script:RhNames 96000 'head' $script:RhScrubBudgetMs).Text
        log_tail          = (Get-RemoteHelpLogTail $logText $logOver)
        notice_shown      = $true
    }
    $body = $fields | ConvertTo-Json -Compress
    # 직렬화한 본문을 잰다(검토 지적 — 잘라 낸 글 기준이면 백슬래시 폭탄이 448KB 로 불어 413) · 넘으면 기록 끝 → 환경 보고 순으로
    #   남길 수 있는 가장 긴 길이를 찾아 줄인다(끝을 남기는 칸 · 앞을 남기는 칸)
    foreach ($fit in @(@{ Name = 'log_tail'; Tail = $true }, @{ Name = 'env_report'; Tail = $false })) {
        if ([System.Text.Encoding]::UTF8.GetByteCount($body) -le $RemoteHelpReportMaxBytes) { break }
        $full = [string]$fields[$fit.Name]
        if ([string]::Equals($full, $script:RhScrubFull, [System.StringComparison]::Ordinal)) { continue }   # 통째 표식(15바이트)은 자르지 않는다(가림 v3 명시 예외)
        $lo = 0; $hi = [System.Text.Encoding]::UTF8.GetByteCount($full)
        while ($lo -lt $hi) {
            $mid = [int][math]::Ceiling(($lo + $hi) / 2)
            $fields[$fit.Name] = $(if ($fit.Tail) { Get-RemoteHelpTailBytes $full $mid } else { Get-RemoteHelpHeadBytes $full $mid })
            if ([System.Text.Encoding]::UTF8.GetByteCount(($fields | ConvertTo-Json -Compress)) -le $RemoteHelpReportMaxBytes) { $lo = $mid } else { $hi = $mid - 1 }
        }
        $fields[$fit.Name] = $(if ($fit.Tail) { Get-RemoteHelpTailBytes $full $lo } else { Get-RemoteHelpHeadBytes $full $lo })
        $body = $fields | ConvertTo-Json -Compress
    }
    $tries = 0
    while ($true) {
        $r = Invoke-RemoteHelpHttp 'POST' '/api/help' $body
        if ($r.Code -eq 201) { break }
        if (($r.Code -eq 0 -or $r.Code -eq 429 -or $r.Code -ge 500) -and $tries -lt 2) { $tries++; Start-Sleep -Seconds $RemoteHelpPollSec; continue }
        break
    }
    $id = ''
    $token = ''
    if ($r.Code -eq 201) {
        try {
            $resp = ConvertFrom-Json -InputObject $r.Text -ErrorAction Stop
            if ($resp.id -is [string] -and $resp.id -cmatch '\A[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}\z') { $id = $resp.id }
            # 출처 증명 — 64자 16진만 받는다. 없거나 모양이 틀리면 빈 칸(옛 서버 = 헤더 없이 보낸다)
            if ($resp.client_token -is [string] -and $resp.client_token -cmatch '\A[0-9a-f]{64}\z') { $token = $resp.client_token }
        } catch { }
    }
    if (-not $id) {
        Say ('     진단을 보내지 못했습니다(서버 답 ' + $r.Code + '). 위 진단 코드로 안내를 찾아보실 수 있습니다.')
        return $false
    }
    $script:RhId = $id
    Write-Log ('remote help: report ' + $id)
    Remove-Item -LiteralPath $RemoteHelpTokenFile -Force -ErrorAction SilentlyContinue
    if ($token) {
        # 본인만 읽는 파일에 둔 뒤에만 헤더로 쓴다 — 못 두었으면 토큰을 버리고 헤더 없이 보낸다(닫힌 쪽)
        if (Save-RemoteHelpToken $token) {
            $script:RhClientToken = $token
        } else {
            $script:RhClientToken = ''
            Write-Log 'remote help: 출처 헤더 없음(출처 토큰을 본인만 읽는 파일로 두지 못해 버렸다)'
        }
    } else {
        Write-Log 'remote help: 출처 헤더 없음(보고 응답에 client_token 이 없다)'
    }
    Say ('     보고 번호 ' + $id + ' — 운영팀이 곧 봅니다.')
    Say ('     폰에서 보기: ' + $HelpApiUrl + '/help/' + $id)
    Say '     이 창을 열어 두시면 처방과 운영팀 명령이 여기에 나타납니다. 창을 닫으면 멈춥니다.'
    return $true
}

function Watch-RemoteHelp {
    $started = Get-Date
    $lastNote = Get-Date
    while ($true) {
        if (((Get-Date) - $started).TotalSeconds -ge $RemoteHelpMaxSec) {
            Say ('     원격 해결 시간(' + [int]($RemoteHelpMaxSec / 60) + '분)이 끝나 멈춥니다.')
            [void](Invoke-RemoteHelpHttp 'POST' ('/api/help/' + $script:RhId + '/close') $null)
            return
        }
        $r = Invoke-RemoteHelpHttp 'GET' ('/api/help/' + $script:RhId) $null
        if ($r.Code -eq 200) {
            $state = @(Invoke-RemoteHelpTick $r.Text)[-1]
            if ($state -eq 2) { [void](Invoke-RemoteHelpHttp 'POST' ('/api/help/' + $script:RhId + '/close') $null); return }
            if ($state -ne 0) { Show-RemoteHelpEnded; return }
        } elseif ($r.Code -eq 404) {
            Say '     보고가 지워져 원격 해결을 멈춥니다.'
            return
        } elseif ($r.Code -eq 410) {
            Show-RemoteHelpEnded
            return
        }
        if (((Get-Date) - $lastNote).TotalSeconds -ge $RemoteHelpNoteEverySec) {
            $lastNote = Get-Date
            Say ('     원격 해결을 기다리는 중입니다 (' + [int][math]::Floor(((Get-Date) - $started).TotalMinutes) + '분 지남 · 최대 ' + [int]($RemoteHelpMaxSec / 60) + '분 · 창을 닫으면 멈춥니다).')
        }
        Start-Sleep -Seconds $RemoteHelpPollSec
    }
}

# 끝맺음(Write-ClosingNote)이 부른다 — [1/10] 고지를 보여 드린 실행에서만.
function Invoke-RemoteHelp {
    if (-not $script:JCode) { return }
    if ($script:ReachedWake) { return }
    # 1.1.8 U5: 자동 갱신이 쥐고 있음·마무리 중(J-UPD-01·02)은 막힘이 아니라 기다림이다 — 5분 뒤 다시 하면 되는 일에 원격 해결을 열지 않는다
    #   (3판: J-UPD-03 「잠금 자리 이상」 은 기다려도 안 풀린다 — 원격 해결을 연다)
    if ($script:JCode -in @('J-UPD-01', 'J-UPD-02')) { return }
    if ($Mode -ne 'full') {
        if ($Mode -eq 'dry') { Say '  (dry-run) 원격 해결 진단을 보내지 않았습니다.' }
        return
    }
    Say ''
    Say '  == 막혔을 때 — 원격 해결 =='
    foreach ($line in $RemoteHelpLines) { Say ('   ' + $line) }
    Say ('   자세히: ' + $RemoteHelpNoticeUrl)
    $script:RhOpen = $false
    $exitHook = $null
    try {
        if (Send-RemoteHelpReport) {
            if ($script:HelpStage3) { Say $HelpSentOkLine; $script:HelpSentSaid = $true }
            $script:RhOpen = $true
            # 다음 실행이 「이전 보고」를 말할 수 있게 보고 번호를 남긴다(열린 원격 해결을 닫는 표시 뒤 — 여기서 넘어져도 닫힌다)
            Save-HelpLastReport
            Send-EvidenceOnce 'ask'   # v0.3.18 — 도움 요청 증거(보고가 열린 순간의 설치 창 끝부분 · 마스킹 뒤)
            Send-FailAttachments   # 보고가 열린 직후 진단 자료를 붙인다(계약 3절 · 각각 fail-open)
            # 엔진이 정상으로 끝날 때도 닫기를 한 번 보낸다(계약 7-7) — 아래 finally 가 먼저 닫으면 등록을 풀어 두 번 보내지 않는다.
            #   이 동작은 따로 도는 자리라 이 파일의 함수를 못 본다 ⇒ 주소·토큰을 넘겨 직접 부른다.
            try {
                $exitHook = Register-EngineEvent -SourceIdentifier PowerShell.Exiting -MessageData @{ Uri = ($HelpApiUrl + '/api/help/' + $script:RhId + '/close'); Token = $script:RhClientToken } -Action {
                    $h = @{}
                    if ($Event.MessageData.Token) { $h['x-help-client'] = $Event.MessageData.Token }
                    try { [void](Invoke-WebRequest -Uri $Event.MessageData.Uri -Method POST -Headers $h -UseBasicParsing -TimeoutSec 5) } catch { }
                }
            } catch { }
            Watch-RemoteHelp
            # 폴링이 스스로 끝났다(410·닫힘·지움은 서버가 이미 닫았고 · 2시간·기록 오류는 Watch 가 닫기를 보냈다)
            $script:RhOpen = $false
        }
    } catch {
        # 원격 해결이 끝맺음을 깨뜨리지 않게 — 「다시 하시는 법」은 그래도 뒤에 나온다
        Write-Log ('remote help: stopped - ' + $_.Exception.Message)
        Say '     원격 해결이 예상하지 못한 자리에서 멈췄습니다.'
    } finally {
        # 어느 길로 끝나도(예외·Ctrl+C 중단) 열린 원격 해결을 닫는다(검토 지적 · 계약 7-7).
        #   ⚠창 X·작업 관리자로 프로세스가 죽으면 이 블록도 돌지 않는다 — 서버가 30분 무명령으로 닫는다(한계 · 윈도우 실기 필요).
        if ($script:RhOpen) {
            $script:RhOpen = $false
            try { [void](Invoke-RemoteHelpHttp 'POST' ('/api/help/' + $script:RhId + '/close') $null) } catch { }
        }
        if ($null -ne $exitHook) {
            Unregister-Event -SourceIdentifier PowerShell.Exiting -ErrorAction SilentlyContinue
            Remove-Job -Job $exitHook -Force -ErrorAction SilentlyContinue
        }
    }
}

# ══ 진행 자동 전송·진단 자료 자동 수집 (계약 v1 2026-09-15 · 이미 있는 흐름에 더하기만 한다) ══════════
#   원칙(계약 1절) = fail-open: 전송 실패·서버 장애·시간 초과(각 요청 3초)는 설치 진행을 절대 막지 않는다(경고 한 줄만).
#   두 갈래를 한 서버(web-install)와 나눠 쓴다:
#     · 진행 전송  POST /api/progress   — 토큰 없음(보고 전 [1/10]부터 나가므로) · 본문 8KB · 단계 시작/끝/대기/실패/살핌
#     · 자료 첨부  POST /api/help/<id>/attach — 보고가 열린 뒤에만(x-help-client 헤더) · 항목 900KB · 보고당 10건까지
$ProgressUrl        = $HelpApiUrl + '/api/progress'
$ProgressTimeoutSec = 3                                   # 요청 하나의 상한(계약 1절)
$InstallIdFile      = Join-Path $JarvisHome 'install-id'  # 첫 실행에 만든 무작위 번호 · 기기·재시도 사슬을 잇는다(계약 1절)
$TranscriptFile     = Join-Path $JarvisHome 'transcript.txt'
$AttachMaxBytes     = 900 * 1024                          # 항목 하나의 상한(계약 2절)
# 첫 화면 고지 = 서버 정본 문안(web-install 의 NOTICE_TEXT)과 글자까지 같다(계약 2절 「정본 1곳」 · 서버 응답의 notice 필드와도 같은 문장).
# v0.3.18 — 고지 정본 1줄 교체(master 릴레이 2026-09-15 20:18 · 서버 NOTICE_TEXT 도 같은 글로 바꾼다 = 732 몫)
$ProgressNotice = '설치가 잘 되는지 보려고 진행 단계와 기기 정보(모델, 메모리, 남은 공간)를 자동으로 보냅니다. 로그인이 시간 안에 끝나지 않으면, 기다리시는 동안 키보드·마우스를 쓰셨는지 안 쓰셨는지만 함께 보냅니다(무엇을 누르셨는지는 보내지 않습니다). 설치가 막히거나 이상이 보이거나 끝났을 때, 그리고 운영팀이 청할 때 설치 창·로그인 창·자비스 창·첫 자리 화면의 글자와 그림이 함께 보내집니다(다른 창은 찍지 않습니다). 글자에서는 로그인 코드·이메일·계정 이름을 가리지만, 그림은 가릴 수 없어 운영팀만 봅니다. 보관 30일 뒤 자동 삭제됩니다.'
$script:InstallId      = ''
$script:ProgressWarned = $false     # 전송 실패 경고는 실행당 한 번만 기록한다(fail-open)
$script:ProgressFailRun = 0         # 0.3.38: 실제로 보냈다가 실패한 진행 전송이 연달아 몇 번인가(닿으면 0 · 조기 return 은 세지 않는다)
$script:ProgressEverOk  = $false    # 0.3.38: 이 실행에서 진행 전송이 한 번이라도 닿았는가(처음부터 막힌 망은 백신 보류로 보지 않는다)
$script:UserPathDenied  = $false     # 0.3.39: 사용자 PATH 쓰기가 막힌 기기(관리 PC) — [2/10] 이 전체 경로로 이어 가고 보고에 1줄
$script:CysBodyDir      = ''        # 0.3.38: [6/10] 이 이번 실행에서 확정한 본체 폴더 — [8/10] 자동 시작 기대 경로가 같은 값을 쓴다
$script:ProgressLastOk  = $false    # 0.3.38: 마지막 진행 전송이 닿았는가(Send-Progress 가 매번 다시 쓴다 · 한 번도 안 불렸을 때의 값)
$script:AvRetriggered   = $false    # 0.3.38: 백신 보류 재유발은 한 실행에 한 번(공식 설치기·직접 받기 갈래가 함께 센다)
$script:TranscriptOn   = $false
$script:LoginCapCount  = 0          # 로그인 대기 중 창 캡처 수(최대 4 · 계약 3절)
$script:LoginCapFiles  = @()        # 찍어 둔 로그인 창 캡처 파일 — 보고가 열리면 첨부한다

function Get-InstallId {
    # 첫 실행에 무작위 번호를 만들어 두고 이후 재사용한다(영숫자·_·- 8~36자 · 서버 허용 범위).
    if ($script:InstallId) { return $script:InstallId }
    $id = ''
    try {
        if (Test-Path -LiteralPath $InstallIdFile) {
            $first = @(Get-Content -LiteralPath $InstallIdFile -TotalCount 1 -ErrorAction Stop)
            if ($first.Count -gt 0 -and $null -ne $first[0]) { $id = ([string]$first[0]).Trim() }
        }
    } catch { $id = '' }
    if ($id -notmatch '\A[0-9A-Za-z_-]{8,36}\z') {
        $bytes = New-Object byte[] 32
        try { ([System.Security.Cryptography.RandomNumberGenerator]::Create()).GetBytes($bytes) } catch { (New-Object System.Random).NextBytes($bytes) }
        $id = ([Convert]::ToBase64String($bytes) -replace '[^0-9A-Za-z]', '')
        if ($id.Length -gt 24) { $id = $id.Substring(0, 24) }
        try { Write-TextNoBom $InstallIdFile ($id + "`r`n") } catch { }
    }
    $script:InstallId = $id
    return $id
}

function Get-ProgressUrl {
    # 흉내가 바꿔치면(JARVIS_PROGRESS_URL) 그 주소 · 🔴0.3.36: 시험이 함수 묶음으로 읽은 셸(JARVIS_LIB_ONLY=1)은 라이브로 못 보낸다
    #   (맥 progress_url 짝 · 레버를 잃은 시험의 전송이 라이브에 도착한 사고 뒤 · tests/lib-only-no-live.sh 가 잰다).
    if ($env:JARVIS_PROGRESS_URL) { return [string]$env:JARVIS_PROGRESS_URL }
    if ($env:JARVIS_LIB_ONLY -eq '1' -or $script:JarvisLibOnly) { return 'http://127.0.0.1:9/lib-only-no-live' }
    return [string]$ProgressUrl
}

function Send-Progress($step, $ev, $elapsed, $detail, $envInfo, $extra) {
    # 진행 한 줄을 서버로 보낸다. fail-open — 무슨 일이 있어도 설치를 막지 않는다(계약 1절).
    #   $extra = 추가 칸(v0.3.18 evidence 이벤트의 text·reason·masked · 진행 전송 계약의 증거 절) · 없으면 종전과 같은 본문.
    $script:ProgressLastOk = $false   # 0.3.38: 마지막 전송이 실제로 닿았는가(「운영팀에 알렸습니다」는 이것이 참일 때만)
    if ($Mode -ne 'full') { return }
    if (-not $script:NoticeShown) { return }   # 0.3.36: 첫 화면 고지 전에는 보내지 않는다(맥 progress_send 짝 · 끝맺음 J-UNK-00 포함 · tests/notice-before-send.sh ⓓ)
    if ($env:JARVIS_NO_PROGRESS -eq '1') { return }   # 흉내 시험이 실제 서버로 나가지 않게 하는 레버(사람이 쓰는 길이 아니다)
    $url = Get-ProgressUrl
    $reqSent = $false   # 0.3.38: 요청을 실제로 내보냈는가(본문 준비 실패는 연속 실패로 세지 않는다)
    try {
        $fields = [ordered]@{
            install_id        = (Get-InstallId)
            installer_version = $InstallerVersion
            os                = 'win'
            step              = $step
            event             = $ev
            at                = (Get-Date -Format o)
        }
        if ($null -ne $elapsed) { $fields['elapsed_s'] = [int]$elapsed }
        if ($detail)            { $fields['detail']    = [string]$detail }
        if ($null -ne $envInfo) { $fields['env']       = $envInfo }
        if ($null -ne $extra)   { foreach ($k in @($extra.Keys)) { $fields[[string]$k] = $extra[$k] } }
        $body = ($fields | ConvertTo-Json -Compress -Depth 4)
        $ProgressPreference = 'SilentlyContinue'
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
        $reqSent = $true
        $resp = Invoke-WebRequest -Uri $url -Method POST `
            -Body ([System.Text.Encoding]::UTF8.GetBytes($body)) `
            -ContentType 'application/json; charset=utf-8' -UseBasicParsing `
            -TimeoutSec $ProgressTimeoutSec -ErrorAction Stop
        $script:ProgressLastOk = $true
        $script:ProgressEverOk = $true; $script:ProgressFailRun = 0
        # v0.3.20 — 운영팀이 청한 촬영은 이 답에 실려 온다(계약 5절 ① · 보고가 없어도 닿는 길 = 하트비트가 곧 수신함).
        #   ⚠아무것도 출력 스트림에 흘리지 않는다 — 이 함수의 반환값이 부르는 쪽의 종료 코드에 섞이면 안 된다(이 파일 위쪽의 같은 함정).
        try { Receive-CaptureRequest ((ConvertFrom-Json -InputObject ([string]$resp.Content) -ErrorAction Stop).capture) } catch { }
    } catch {
        if ($reqSent) { $script:ProgressFailRun = [int]$script:ProgressFailRun + 1 }   # 0.3.38: 백신 보류 1분 판정의 재료(실제로 보낸 요청이 실패한 경우만)
        if (-not $script:ProgressWarned) {
            $script:ProgressWarned = $true
            Write-Log ('progress send failed (fail-open) - ' + $_.Exception.Message)
        }
    }
}

# ══ 증거(evidence) 이벤트 — v0.3.18 (진행 전송 계약의 증거 절 · 계약 확정 2026-09-15 20:0x) ════════════════════════
#   언제: 정체(대기 3분 이상) · 실패(진단 코드 = rc≠0) · 도움 요청(원격 해결 보고가 열림) — (이유 × 단계)마다 한 번.
#   무엇: 설치 창 글자(Start-Transcript 파일 · 없으면 설치 기록)의 마지막 부분 · 보내기 **전에 이 기계에서 마스킹**한다(masked=true).
#   🔴마스킹 규칙의 정본은 서버(web-install src/mask.ts)이고, 여기의 식은 그 대조표 `mask-vectors.json`(web-install 725093c ·
#     사본 = tests/mask-vectors.json)의 ps1_regex 를 **글자 그대로** 옮긴 것이다 — 고치려면 대조표부터 고친다(시험이 식과 대조표를 글자 대조한다).
#   ⚠서버가 받은 뒤 한 번 더 마스킹한다(이중) — 이쪽 마스킹은 「기계 밖으로 나가기 전」의 방어다.
#   ⚠.NET 의 \b·\s 는 유니코드 기준이라 JS 와 한글 바로 옆에서 갈릴 수 있다(예: 「코드aBc…#…」 처럼 한글에 붙은 코드) — 서버 재마스킹이 받친다.
$EvidenceMaskRules = @(
    @('[A-Za-z0-9._%+-]{1,64}@[A-Za-z0-9-]{1,63}(?:\.[A-Za-z0-9-]{1,63})*\.[A-Za-z]{2,63}', '<EMAIL>'),
    @('(?i)\bBearer\s+[A-Za-z0-9._~+/=-]+', '<TOKEN>'),
    @('\bsk-[A-Za-z0-9_-]{8,}', '<TOKEN>'),
    @('\b[A-Za-z0-9_-]{20,}#[A-Za-z0-9_-]{8,}\b', '<LOGIN_CODE>'),
    @('(?i)(Paste code here if prompted\s*>\s*)(\S+)', '$1<LOGIN_CODE>'),
    @('(?i)\b([A-Za-z]:(?:\\{1,2}|/)Users(?:\\{1,2}|/))([^\\/\r\n"''<>|:*?]+)', '$1<USER>'),
    @('(/Users/)([^/\s"''<>]+)', '$1<USER>')
)
$EvidenceNameLines = '(?i)\b(?:USERNAME|USERPROFILE|LOGNAME|USER|HOME)\b[ \t]*[=:][ \t]*([^\r\n]+)|\bwhoami\b[ \t]*[:=>][ \t]*([^\r\n]+)|(?:^|\n)[ \t]*([A-Za-z][A-Za-z0-9.-]{1,63}\\[A-Za-z0-9._-]{2,63})[ \t]*(?:\r?\n|$)'
$EvidenceMaxNames   = 64       # 서버 scrub.ts MAX_NAMES 와 같은 값
$EvidenceSourceBytes = 60000   # 파일 끝에서 읽는 양
$EvidenceTextBytes   = 32000   # 마스킹 뒤 보내는 양(요청 본문 64KB 안 · ConvertTo-Json 이 < > 를 < 로 늘려도 남는다)
$script:EvidenceSent = @{}

function Protect-EvidenceText([string]$Raw) {
    # 순서 = 서버 maskEvidenceText 와 같다: 표시된 로그인 이름을 먼저 <USER> 로 · 그다음 구조 규칙 일곱.
    if (-not $Raw) { return $Raw }
    $names = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($Raw, $EvidenceNameLines)) {
        if ($names.Count -ge $EvidenceMaxNames) { break }
        $v = ''
        foreach ($g in 1..3) { if ($m.Groups[$g].Success) { $v = $m.Groups[$g].Value; break } }
        $v = ($v.Trim() -replace '["'']', '')
        if ($v.Length -ge 2 -and -not $names.Contains($v)) { $names.Add($v) }
        $seg = (($v -split '[\\/]')[-1]).Trim()
        if ($seg.Length -ge 2 -and $names.Count -lt $EvidenceMaxNames -and -not $names.Contains($seg)) { $names.Add($seg) }
    }
    # 🔴서버 정본(web-install mask.ts 8571653)의 4단계를 그대로 옮긴다 — ①이름은 원문에서 뽑아 두고(위) ②구조 규칙이 맞힌 자리에는
    #   표식 대신 자리표(NUL M<번호> NUL)를 심고 ③이름 치환 ④자리표를 표식으로 되돌린다.
    #   왜: 이름을 먼저 지우면 「hong@…」 이 「<USER>@…」 가 되고, 구조 결과 위에서 이름을 지우면 이름이 하필 Users·EMAIL 일 때
    #   C:\Users\ 접두사나 <EMAIL> 표식 자체가 뭉개진다(대조표 order_dependency_1~4).
    $sentinels = New-Object System.Collections.Generic.List[string]
    $text = $Raw
    foreach ($r in $EvidenceMaskRules) {
        $ph = $r[1]
        $text = [regex]::Replace($text, $r[0], [System.Text.RegularExpressions.MatchEvaluator]{
            param($m)
            $res = [regex]::Replace($ph, '\$(\d)', [System.Text.RegularExpressions.MatchEvaluator]{ param($g) $m.Groups[[int]$g.Groups[1].Value].Value })
            $sentinels.Add($res)
            return ([string][char]0 + 'M' + ($sentinels.Count - 1) + [string][char]0)
        })
    }
    if ($names.Count -gt 0) {
        $alt = (@($names | Sort-Object -Property Length -Descending | ForEach-Object { [regex]::Escape($_) }) -join '|')
        $text = [regex]::Replace($text, $alt, '<USER>')
    }
    $text = [regex]::Replace($text, '\x00M(\d+)\x00', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $sentinels[[int]$m.Groups[1].Value] })
    return $text
}

function Get-EvidenceText {
    # 설치 창 글자 = Start-Transcript 파일(켜져 있을 때) · 아니면 설치 기록(화면 줄을 전부 담는다) — 끝에서 읽어 마스킹한 뒤 자른다.
    # 🔴c5(2026-09-18) — 못 읽었으면(빈 문자열) 조용히 공백을 보내지 않는다. 서버가 「정체가 났다」만 받고
    #   「무엇이 보였나」는 못 받는 사고(09-17 10:01 실기 WHm7yvpu)가 여기서 났다 — Send-EvidenceEvent 는 $Text 가 falsy(빈 문자열)면
    #   text 칸 자체를 뺀다(그 자체는 'requested' 등에 쓰는 의도된 동작 · 안 건드린다). 그래서 이 함수는 **읽기에 실패했다는 사실 자체를**
    #   빈 글이 아니라 사유 코드로 돌려준다 — 관측 실패를 사유로 말하게 한다.
    $src = if ($script:TranscriptOn -and (Test-Path -LiteralPath $TranscriptFile)) { $TranscriptFile } else { $LogFile }
    $bytes = Get-FileBytesCapped $src $EvidenceSourceBytes
    if ($null -eq $bytes -or $bytes.Length -eq 0) { return '[text:empty(no-source)]' }
    $cut = $false
    try { $cut = ((Get-Item -LiteralPath $src -ErrorAction Stop).Length -gt $bytes.Length) } catch { }
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) { $raw = [System.Text.Encoding]::Unicode.GetString($bytes, 2, $bytes.Length - 2) }
    else { $raw = [System.Text.Encoding]::UTF8.GetString($bytes); if ($raw.Length -gt 0 -and $raw[0] -eq [char]0xFEFF) { $raw = $raw.Substring(1) } }
    # 끝에서 잘라 읽었으면 첫 줄은 반쪽이다 — 반쪽 토큰이 규칙에 안 걸린 채 나가지 않게 버린다.
    if ($cut) { $nl = $raw.IndexOf("`n"); if ($nl -ge 0) { $raw = $raw.Substring($nl + 1) } else { $raw = '' } }
    $masked = Protect-EvidenceText $raw
    $out = Get-RemoteHelpTailBytes $masked $EvidenceTextBytes
    if (-not $out) { return '[text:empty(masked-or-cut)]' }
    return $out
}

# 🔴c5(2026-09-18) — 그림을 먼저 찍어(실패 사유까지 손에 쥔 채) 글자를 보내야, 찍기가 죽어도
#   그 사유가 evidence_text 에 실려 서버에 닿는다(옛 순서는 글자를 먼저 보낸 뒤 그림을 올려서, 그림이 예외로 죽으면
#   catch 가 Write-Log 로 이 기계의 파일에만 적고 서버엔 아무 신호도 안 갔다).
function Get-EvidenceCaptures([string[]]$Kinds) {
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($k in @($Kinds)) {
        $bytes = $null; $err = ''
        try { $bytes = Get-EvidenceKindJpeg $k } catch { $err = [string]$_.Exception.Message }
        if (($null -eq $bytes -or $bytes.Length -eq 0) -and -not $err) { $err = 'empty' }
        $out.Add([ordered]@{ Kind = $k; Bytes = $bytes; FailReason = $err })
    }
    return $out
}
function Get-EvidenceCaptureFailNote($Captures) {
    $lines = @()
    foreach ($c in @($Captures)) {
        if ($null -eq $c.Bytes -or $c.Bytes.Length -eq 0) {
            $r = if ($c.FailReason) { [string]$c.FailReason } else { 'empty' }
            $lines += ('[capture:' + $c.Kind + ' fail=' + $r + ']')
        }
    }
    if ($lines.Count -eq 0) { return '' }
    return (Get-RemoteHelpTailBytes (Protect-EvidenceText ($lines -join ' ')) 400)
}
function Send-CapturedEvidenceImages($Slot, $Captures) {
    foreach ($c in @($Captures)) {
        if ($null -ne $c.Bytes -and $c.Bytes.Length -gt 0) { [void](Send-EvidenceImage $Slot $c.Kind $c.Bytes) }
    }
}
function Send-EvidenceOnce([string]$Reason) {
    # fail-open · (이유 × 단계) 한 번 · 설치를 막지 않는다.
    try {
        $key = $Reason + '|' + (Get-CurrentStep)
        if ($script:EvidenceSent.ContainsKey($key)) { return }
        $script:EvidenceSent[$key] = $true
        $t = Get-EvidenceText
        $captures = Get-EvidenceCaptures (Get-DefaultEvidenceKinds)   # v0.3.20 — 글자만으로는 09-16 실기의 정체를 알 수 없었다
        $failNote = Get-EvidenceCaptureFailNote $captures
        if ($failNote) { $t = ([string]$t) + "`n" + $failNote }   # 사진이 안 찍혔으면 그 사유도 글자 칸에 함께 싣는다(c5)
        $slot = Send-EvidenceEvent $Reason $t
        Send-CapturedEvidenceImages $slot $captures
        Write-Log ('evidence sent: ' + $key + ' ' + [System.Text.Encoding]::UTF8.GetByteCount([string]$t) + 'B')
    } catch { Write-Log ('evidence error (fail-open): ' + $_.Exception.Message) }
}

function Get-CurrentStep {
    # 지금까지 화면에 찍힌 마지막 [n/10] — 실패 전송이 「어느 단계에서 막혔나」를 싣게 한다.
    for ($i = $script:StepLog.Count - 1; $i -ge 0; $i--) {
        if ([string]$script:StepLog[$i] -match '\[([0-9]{1,2}/[0-9]{1,2})\]') { return $Matches[1] }
    }
    return '0/10'
}

function Get-InstallDiskFreeBytes {
    # 남은 디스크 = 설치가 쓰는 드라이브(%LOCALAPPDATA% · 없으면 사용자 폴더)의 AvailableFreeSpace — CIM 없이 .NET 만 쓴다.
    #   빈 경로는 먼저 가른다 — 5.1(.NET Framework)의 GetPathRoot('') 는 null 이 아니라 예외다(적대 검토 지적 · 7 은 null).
    $at = if ($env:LOCALAPPDATA) { [string]$env:LOCALAPPDATA } else { [string]$env:USERPROFILE }
    $root = [System.IO.Path]::GetPathRoot($at)
    return [uint64](New-Object System.IO.DriveInfo($root)).AvailableFreeSpace
}
function ConvertTo-InstallGb($Bytes) {
    # 정수 GB(2^30 바이트 · 반올림 · 맥 env_gb_round 짝) 글자. 숫자로 못 읽으면 빈 글자.
    if ($null -eq $Bytes -or [string]$Bytes -eq '') { return '' }   # [decimal]$null = 0 — 못 읽은 값이 「0」 으로 나가지 않게
    try { $d = [decimal]$Bytes } catch { return '' }
    if ($d -lt 0) { return '' }
    return [string][decimal]::Floor(($d + 536870912) / 1073741824)
}

function Get-InstallEnv {
    # 살핌(info) 이벤트에 싣는 환경 값 — 계약 2절 의 env 칸. 못 읽는 값은 넣지 않는다(fail-open).
    $e = @{}
    try { $cv = (& claude --version 2>$null | Select-Object -First 1); if ($cv) { $e['claude_ver'] = [string]$cv } } catch { }
    try { if ($script:CysCli) { $vv = (& $script:CysCli --version 2>$null | Select-Object -First 1); if ($vv) { $e['cys_ver'] = [string]$vv } } } catch { }
    try { $e['win_build'] = [string]([System.Environment]::OSVersion.Version.Build) } catch { }
    try { $e['ps_ver'] = [string]$PSVersionTable.PSVersion } catch { }
    try { $e['admin'] = [bool]$script:IsAdmin } catch { }
    try {
        $av = @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction Stop | ForEach-Object { $_.displayName } | Where-Object { $_ })
        if ($av.Count -gt 0) { $e['av'] = ($av -join ', ') } else { $e['av'] = '미상' }
    } catch { $e['av'] = '미상' }
    try {
        $prog = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice' -ErrorAction Stop).ProgId
        if ($prog) { $e['browser'] = [string]$prog }
    } catch { }
    # 0.3.36: hw_model = 기기 모델명(제조사 + 모델 · 고지 목록 「기기 모델명」 · 맥 hw.model 짝 · 2026-09-24 결정).
    #   자르기·지우기는 다른 값과 같이 서버가 한다(scrub + 200자). ⛔기기 고유번호(Win32_BIOS SerialNumber ·
    #   Win32_ComputerSystemProduct IdentifyingNumber·UUID · 자산 태그)는 절대 싣지 않는다 — tests/hw-model-env.sh 가 잰다.
    try {
        $cs = Get-CimInstance -ClassName Win32_ComputerSystem -OperationTimeoutSec 5 -ErrorAction Stop
        $hm = (@([string]$cs.Manufacturer, [string]$cs.Model) | ForEach-Object { $_.Trim() } | Where-Object { $_ }) -join ' '
        if ($hm) { $e['hw_model'] = $hm }
    } catch { }
    # 0.3.36: mem_gb = 꽂힌 메모리 합(Win32_PhysicalMemory Capacity · 맥 hw.memsize 짝) · disk_free_gb = 남은 디스크 —
    #   정수 GB 로 반올림한다(정밀 바이트 값은 기기 지문이 될 수 있다 · 2026-09-24 결정). 못 읽으면 칸을 만들지 않는다.
    #   ⛔메모리 모듈의 SerialNumber·PartNumber 는 읽지 않는다(Capacity 한 칸만).
    try {
        $mb = (@(Get-CimInstance -ClassName Win32_PhysicalMemory -OperationTimeoutSec 5 -ErrorAction Stop) | Measure-Object -Property Capacity -Sum).Sum
        $g = ConvertTo-InstallGb $mb; if ($g -and $g -ne '0') { $e['mem_gb'] = $g }   # 메모리 0 = 못 읽음(칸 없음 · 맥과 같은 뜻)
    } catch { }
    try { $g = ConvertTo-InstallGb (Get-InstallDiskFreeBytes); if ($g) { $e['disk_free_gb'] = $g } } catch { }
    return $e
}

# ── 화면·창 그림 (윈도우 전용 · 못 찍으면 $null 이라 첨부만 빠지고 설치는 이어간다) ──
function Resize-Bitmap($bmp, $maxW) {
    if ($bmp.Width -le $maxW) { return $bmp.Clone() }
    $w = $maxW; $h = [int]($bmp.Height * ($maxW / $bmp.Width))
    $out = New-Object System.Drawing.Bitmap($w, $h)
    $g = [System.Drawing.Graphics]::FromImage($out)
    try {
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImage($bmp, 0, 0, $w, $h)
    } finally { $g.Dispose() }
    return $out
}
function ConvertTo-Jpeg($image, $quality) {
    $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
    $prm = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $prm.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]$quality)
    $ms = New-Object System.IO.MemoryStream
    try { $image.Save($ms, $codec, $prm); return $ms.ToArray() } finally { $ms.Dispose(); $prm.Dispose() }
}
function Get-ScreenJpeg {
    # 화면 전체 → JPEG(가로 1280px · 품질 60). 계약 3절 ③.
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        $b = [System.Windows.Forms.SystemInformation]::VirtualScreen
        $shot = New-Object System.Drawing.Bitmap($b.Width, $b.Height)
        $g = [System.Drawing.Graphics]::FromImage($shot)
        try { $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size) } finally { $g.Dispose() }
        $small = Resize-Bitmap $shot 1280
        $shot.Dispose()
        $bytes = ConvertTo-Jpeg $small 60
        $small.Dispose()
        return $bytes
    } catch { return $null }
}
function Get-LoginWindowJpeg($proc) {
    # 살아 있는 로그인 창 하나 → JPEG(계약 3절 ④ · PrintWindow). 없으면 $null(생략 기록).
    # 🔴v0.3.20 — 찍는 일은 Get-WindowJpeg 하나로 모았다(설치 창·앱 창과 같은 코드를 세 벌 두지 않는다).
    #   이 함수에 남는 일은 **어느 창인가**를 고르는 것뿐이다.
    if ($null -eq $proc) { return $null }
    try {
        $h = [IntPtr]::Zero
        try { $h = $proc.MainWindowHandle } catch { $h = [IntPtr]::Zero }
        if ($h -eq [IntPtr]::Zero) { return $null }
        return (Get-WindowJpeg $h)
    } catch { return $null }
}

# ══ 캡처 증거 — v0.3.20 (2026-09-16) ═══════════════════════════════════
# 왜: 2026-09-16 실기(07:1x)에서 로그인이 5분 멈췄는데 도착한 것은 **글자 증거뿐**이었고,
#   설치가 끝난 뒤 첫 자리에 떠 있던 훅 오류 3줄은 **어떤 경로로도 오지 않았다**(사람이 손으로 찍은 사진이 유일한 근거였다).
#   ⇒ 「사람이 사진을 안 찍어도 운영팀이 상황을 안다」가 이 블록의 목적이다.
# 🔴🔴찍는 창은 **넷뿐**이고 전부 우리가 연 창이다 — installer_window · login_window · app_window · first_pane.
#   ⛔**전체 화면을 찍지 마라.** 서버에는 그런 종류가 없고(400), 그림은 **가려지지 않은 채** 저장된다.
#   ★그리고 서버는 그 그림이 정말 그 창인지 **재지 못한다** — 전체 화면을 찍어 app_window 라 이름 붙이면 그대로 저장된다.
#     ⇒ 참가자에게 「다른 창은 찍지 않습니다」라고 약속하는 주체가 이 파일이므로 **그 약속을 지키는 코드도 여기뿐이다.**
#     그래서 창 손잡이를 지정해 그 창만 잘라낸다(전체 화면을 찍어 좌표로 오려내면 위에 겹친 남의 창이 함께 찍힌다).
#   Get-ScreenJpeg 함수는 남겨 두되 **부르는 자리가 0** 이고, 시험이 그 0 을 센다(지우면 「왜 안 쓰는가」가 사라진다).
# 계약 정본 = 서버 도움 API 문서 10-2c·d·e 절 — 두 걸음으로 보낸다:
#   ① POST /api/progress (event=evidence) → 201 이 { seq, upload_token, upload{…}, capture } 를 준다
#   ② POST /api/progress/evidence/<seq>/image?kind=&filename= · 머리글 x-progress-upload · 본문 = 그림 바이트
#   토큰은 한 장용이 아니다 — **60분 안에 여러 장**을 같은 토큰으로 올린다.
# ⚠여기서 안 재는 것: 윈도우에서 PrintWindow 가 가려진 창·고DPI 에서 무엇을 담는지 · 한 장이 1.5MB 안에 들어가는지
#   (맥에는 윈도우 콘솔이 없어 이 기계에서는 한 번도 못 찍었다 — 윈 실기 몫).
$EvidenceImageMaxBytes    = 1572864              # 한 장 1.5MB(계약 3절 · 넘으면 413)
$EvidenceImageCap         = 12                   # 설치당 하루 12장(계약 3절 · 넘으면 429 image_cap)
$EvidenceImageKinds       = @('installer_window', 'login_window', 'app_window', 'first_pane')
$EvidenceHookErrorPattern = 'Stop hook error|hook error'
# ⓕ③ 오류 글 — 정해 준 낱말 그대로(대소문자 무관). ⚠우리 자신의 안내문에도 걸릴 수 있어 **이유마다 한 번**으로 막는다.
$CaptureErrorTextPattern  = 'error|exception|failed|denied|not recognized'
$script:EvidenceImageSent = 0
$script:EvidenceImageDone = $false   # 오늘 몫을 다 썼다(429 image_cap) — 더 시도하지 않는다
$script:CaptureSent       = @{}      # 이유|단계 → 이미 보냈다
$script:CaptureInSay      = $false   # Say 안에서 다시 Say 로 들어가는 것을 막는다
$script:CaptureReady      = $false   # 이 블록이 다 읽힌 뒤에만 Say 가 ⓕ③ 을 본다(파일 앞쪽 Say 호출 보호)
$script:CaptureRequested  = $null    # 운영팀이 청한 촬영(계약 5절) — 받은 그 자리에서 쓰고 버린다
# 단계 소요 기준선 — ⛔코드에 고정표를 두지 않는다(지어낸 숫자가 측정을 대신해 버린다 · 계약 4절).
$script:StepBaselineSec   = @{}
$script:StepBaselineNote  = 'not-fetched'   # not-fetched | ok:<칸수> | http:<코드> | empty | error | skip:*

function Get-EvidenceBaseUrl {
    # 진행 전송과 같은 주소를 쓴다 — 흉내가 JARVIS_PROGRESS_URL 로 바꿔치면 그림도 같은 가짜 서버로 간다.
    return (Get-ProgressUrl)
}
function Update-StepBaselines {
    # [1/10] 에서 한 번 부른다. 못 받으면 표는 비어 있고 「평소의 두 배」 판정은 통째로 잠든다 — 그 사실을 기록에 남긴다.
    if ($Mode -ne 'full') { $script:StepBaselineNote = 'skip:mode'; return }
    if ($env:JARVIS_NO_PROGRESS -eq '1') { $script:StepBaselineNote = 'skip:no-progress'; return }
    try {
        $ProgressPreference = 'SilentlyContinue'
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
        $u = (Get-EvidenceBaseUrl) + '/baseline?os=win'
        $r = Invoke-WebRequest -Uri $u -Method GET -UseBasicParsing -TimeoutSec $ProgressTimeoutSec -ErrorAction Stop
        if ([int]$r.StatusCode -ne 200) { $script:StepBaselineNote = 'http:' + [int]$r.StatusCode; return }
        $j = ConvertFrom-Json -InputObject ([string]$r.Content) -ErrorAction Stop
        $n = 0
        foreach ($row in @($j.steps)) {
            # ⛔median_elapsed_s 가 null 이면 **아직 모른다**는 뜻이다 — 내장 기본값으로 대신하지 않는다(계약 4절).
            if ($null -eq $row) { continue }
            $step = [string]$row.step
            if (-not $step) { continue }
            if ($null -eq $row.median_elapsed_s) { continue }
            $v = 0.0
            if (-not ([double]::TryParse([string]$row.median_elapsed_s, [ref]$v))) { continue }
            if ($v -le 0) { continue }
            $script:StepBaselineSec[$step] = [double]$v
            $n++
        }
        $script:StepBaselineNote = $(if ($n -gt 0) { 'ok:' + $n } else { 'empty' })
    } catch { $script:StepBaselineNote = 'error' }
    Write-Log ('step baseline: ' + $script:StepBaselineNote + ' (빈 칸 = 그 단계 느림 촉발 꺼짐)')
}
function Test-StepSlow([string]$Step, [double]$Sec) {
    # 돌려주는 것 = $true 기준선의 2배를 넘었다. ★칸이 없으면 **거짓**이다 — 「모른다」를 「빠르다」로도 「느리다」로도 읽지 않는다.
    if (-not $script:StepBaselineSec.ContainsKey($Step)) { return $false }
    $b = [double]$script:StepBaselineSec[$Step]
    if ($b -le 0) { return $false }
    return ($Sec -gt ($b * 2))
}

# ── 창 하나를 그림으로 (윈도우 전용 · 못 찍으면 $null 이라 그림만 빠지고 설치는 이어간다) ──
# 🔴(Q6LNC844 · 2026-11-09) 형식 등록을 함수 하나로 뺐다 — 앞 판은 설치 창 그림이 형식을 만들려고 Get-WindowJpeg 를 손잡이 0 으로 불렀는데,
#   그 함수 첫 줄이 손잡이 0 이면 등록 **전에** 돌아가 형식이 영영 안 생겼다 ⇒ 설치 창 그림이 늘 빠졌고, 그때 난 TypeNotFound 가
#   끝맺음의 「마지막 오류」로 적혀 진짜 끝(Ctrl-C 등)을 가렸다(MYS9P74K 09-21 · 2JZN3EEJ 09-30 · Q6LNC844 11-09 세 건). 못 만들면 던진다.
function Add-JarvisWinType {
    if (([System.Management.Automation.PSTypeName]'Jarvis.Win').Type) { return }
    Add-Type -Namespace Jarvis -Name Win -ErrorAction Stop -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PrintWindow(System.IntPtr hwnd, System.IntPtr hdc, uint flags);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr hwnd, out RECT r);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsHungAppWindow(System.IntPtr hwnd);
[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr hwnd);
public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
'@
}
function Get-WindowJpeg($h) {
    if ($null -eq $h -or $h -eq [IntPtr]::Zero) { return $null }
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        Add-JarvisWinType
        # 🔴먹통 창은 건너뛴다 — PrintWindow 는 대상 창의 실타래에 **동기로** 부탁하고 기다린다.
        #   응답을 멈춘 창이면 그 기다림이 끝나지 않아 **설치기가 통째로 멈춘다**(외부 검토 1차 지적 채택 2026-09-16).
        #   ⚠이것으로 모든 멈춤이 사라지지는 않는다 — 부른 뒤에 먹통이 되는 창은 이 검사 뒤에 있다(잔여 · 윈 실기 몫).
        try { if ([Jarvis.Win]::IsHungAppWindow($h)) { Write-Log 'window capture skip (창이 응답하지 않는다)'; return $null } } catch { }
        $r = New-Object Jarvis.Win+RECT
        if (-not [Jarvis.Win]::GetWindowRect($h, [ref]$r)) { return $null }
        $w = $r.Right - $r.Left; $ht = $r.Bottom - $r.Top
        if ($w -le 0 -or $ht -le 0) { return $null }
        $bmp = New-Object System.Drawing.Bitmap($w, $ht)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $printed = $false
        try {
            $hdc = $g.GetHdc()
            try { $printed = [bool][Jarvis.Win]::PrintWindow($h, $hdc, 2) } finally { $g.ReleaseHdc($hdc) }
        } finally { $g.Dispose() }
        # (Q6LNC844 · 교차 검토 2차) PrintWindow 가 실패를 돌려주면 빈 그림을 보내지 않는다.
        if (-not $printed) { $bmp.Dispose(); Write-Log 'window capture skip (PrintWindow 실패)'; return $null }
        # 🔴한 장 1.5MB 를 넘으면 서버가 413 으로 돌려보낸다(자르지 않는다) ⇒ **우리가 품질을 낮춰 다시 인코딩한다**.
        #   가로도 함께 줄인다 — 품질만 낮추면 큰 화면에서 상한 안에 못 들어간다.
        foreach ($try in @(@(1280, 60), @(1280, 40), @(960, 40), @(800, 30))) {
            $small = Resize-Bitmap $bmp $try[0]
            $bytes = ConvertTo-Jpeg $small $try[1]
            $small.Dispose()
            if ($null -ne $bytes -and $bytes.Length -le $EvidenceImageMaxBytes) { $bmp.Dispose(); return $bytes }
        }
        $bmp.Dispose()
        Write-Log 'window capture skip (가장 낮은 품질로도 한 장 상한을 못 맞췄다)'
        return $null
    } catch { return $null }
}
# 🔴(Q6LNC844 ⓑ · 운영 결정 2026-11-09) 설치 창 그림은 **별도 프로세스 + 시간 상한**으로 찍는다.
#   PrintWindow 는 대상 창의 실타래에 동기로 부탁하고 기다린다 — 먹통 검사(IsHungAppWindow)는 부르기 **전**만 본다.
#   설치기가 그림 한 장 때문에 멈추면 사람은 화면을 읽지 않고 창을 닫는다 ⇒ 그림보다 설치기 생존이 먼저다.
#   ⇒ 같은 찍기 함수(Get-WindowJpeg · 살아 있는 정의 그대로)를 자식 PowerShell 에서 돌리고, 상한에 닿으면 그 자식(번호로만)을 끄고 그림 없이 간다.
#   상한 = 맥판과 같은 10초(perl alarm 10) · 상한이 덮는 것 = 자식이 뜬 뒤 찍기를 기다리는 시간(+ 끌 때 2초). 부모 쪽 형식 등록(첫 1회 컴파일)·자식 띄우기는 그 밖이다.
#   자식은 창 없이 뜬다(CreateNoWindow) — 이 창의 콘솔에 붙지 않아 Ctrl+C·입력과 엮이지 않는다고 본다(윈 실기 확인 항목).
#   ⚠-EncodedCommand 를 쓰지 않는다 — 백신이 그 모양을 악성 신호로 본다. 대본은 작업 폴더의 임시 파일(BOM 붙은 UTF-8 · 5.1 이 한글을 읽게)이고 끝나면 지운다.
#   ⚠앱 창(app_window)·로그인 창은 종전대로 이 프로세스에서 찍는다 — 앱 창은 현장 122장 무멈춤 실적이 있어 바꾸지 않았다(REPORT 4절 ⓑ).
$WindowCaptureCapSec = 10
$script:CaptureChildPid = 0
function Invoke-IsolatedWindowJpeg($h) {
    $base = Join-Path $JarvisHome ('capture-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    $ps1 = $base + '.ps1'; $out = $base + '.jpg'; $lg = $base + '.log'
    $p = $null
    try {
        $src = @(
            'param([long]$H, [string]$Out, [string]$Lg, [long]$Max)'
            'function Write-Log($m) { try { [System.IO.File]::AppendAllText($Lg, [string]$m + [Environment]::NewLine) } catch { } }'
            '$EvidenceImageMaxBytes = $Max'
            ('function Add-JarvisWinType {' + ${function:Add-JarvisWinType} + '}')
            ('function Resize-Bitmap {' + ${function:Resize-Bitmap} + '}')
            ('function ConvertTo-Jpeg {' + ${function:ConvertTo-Jpeg} + '}')
            ('function Get-WindowJpeg {' + ${function:Get-WindowJpeg} + '}')
            'try {'
            '    $b = Get-WindowJpeg ([IntPtr]$H)'
            '    if ($b) { [System.IO.File]::WriteAllBytes($Out, [byte[]]$b) }'
            '} catch { Write-Log (''child error: '' + $_.Exception.Message); exit 3 }'
        ) -join "`n"
        [System.IO.File]::WriteAllText($ps1, $src, (New-Object System.Text.UTF8Encoding $true))
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
        $psi.Arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $ps1 + '" -H ' + [long]$h + ' -Out "' + $out + '" -Lg "' + $lg + '" -Max ' + [long]$EvidenceImageMaxBytes
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $script:CaptureChildPid = $p.Id
        if (-not $p.WaitForExit($WindowCaptureCapSec * 1000)) {
            Write-Log ('window capture: ' + $WindowCaptureCapSec + 's cap — child pid ' + $p.Id + ' ' + (Stop-CaptureChild $p) + ' (그림 없이 계속)')
            return $null
        }
        if (Test-Path -LiteralPath $lg) {
            foreach ($ln in @(Get-Content -LiteralPath $lg -Encoding UTF8 -ErrorAction SilentlyContinue)) { if ($ln) { Write-Log ('window capture (격리): ' + $ln) } }
        }
        $ec = $null
        try { $ec = $p.ExitCode } catch { $ec = $null }
        # 자식이 아예 못 돈 끝(실행 정책·제한 언어 모드·백신 차단 등)을 「그냥 못 찍음」과 가르게 종료 코드를 남긴다(교차 검토 2차).
        if (($null -ne $ec) -and ($ec -ne 0)) { Write-Log ('window capture (격리): child exit ' + $ec + ' (그림 없이 계속)') }
        if (-not (Test-Path -LiteralPath $out)) {
            # (윈 실기 2026-11-09) 자식이 정상 종료(0)인데 그림이 없던 끝은 사유 줄이 없었다 — 「못 찍음」을 한 줄 남긴다.
            if (($null -eq $ec) -or ($ec -eq 0)) { Write-Log 'window capture (격리): 그림 없음(창 크기·손잡이 확인 실패 등 · 그림 없이 계속)' }
            return $null
        }
        return [System.IO.File]::ReadAllBytes($out)
    } catch {
        try { Write-Log ('window capture (격리) 실패 — 그림 없이 계속: ' + $_.Exception.Message) } catch { }
        return $null
    } finally {
        # 🔴(교차 검토 2차 major) 어느 길로 나가든 살아 있는 자식은 여기서 끈다 — 대기 중 예외로 빠져나온 길도 포함.
        if ($p) {
            $live = $false
            try { $live = -not $p.HasExited } catch { $live = $false }
            if ($live) { try { Write-Log ('window capture: child pid ' + $p.Id + ' ' + (Stop-CaptureChild $p) + ' (정리)') } catch { } }
            try { $p.Dispose() } catch { }
        }
        Remove-Item -LiteralPath $ps1, $out, $lg -Force -ErrorAction SilentlyContinue
    }
}
function Stop-CaptureChild($p) {
    # 그 자식 하나만(번호 · 이름 매칭 없음) 끄고 2초 기다린 뒤 실제로 끝났는지 본다 — 돌려주는 말 = 'killed' 또는 'termination unconfirmed'.
    #   ⚠자식이 띄운 손자(5.1 Add-Type 의 csc.exe)는 함께 끄지 않는다 — 컴파일러는 스스로 끝난다(남는 위험은 REPORT 5절).
    try { $p.Kill() } catch { }
    $done = $false
    try { $done = $p.WaitForExit(2000) } catch { $done = $false }
    if (-not $done) { try { $done = $p.HasExited } catch { $done = $false } }
    if ($done) { return 'killed' }
    return 'termination unconfirmed'
}
function Get-InstallerWindowJpeg {
    # 설치 창 = 우리 콘솔 창 하나. ⛔전체 화면이 아니다 — 쓰시는 분의 다른 창은 담기지 않는다.
    try {
        Add-JarvisWinType
        $h = [Jarvis.Win]::GetConsoleWindow()
        if ($h -eq [IntPtr]::Zero) { return $null }   # 콘솔이 없다(입력 리디렉트·흉내) — 그림 없이 간다
        # (윈 실기 2026-11-09 · Windows 11 26200) Windows Terminal 안에서도 GetConsoleWindow 가 「보이는」 대리 창을 준다 ⇒ 보임 검사만으로는 못 가른다.
        #   WT 는 자기 안에서 돈 프로세스에 WT_SESSION 을 넣는다 → 이것을 먼저 본다(다른 탭이 담기지 않게 · 지원하지 않음 명시).
        if ($env:WT_SESSION) { Write-Log 'window capture skip (Windows Terminal — WT_SESSION)'; return $null }
        # (교차 검토 2차) Windows Terminal(ConPTY)의 콘솔 창은 숨은 대리 창이라 찍어도 보이는 설치 창이 아니다 — 자식을 띄우지 않고 그림 없이 간다.
        if (-not [Jarvis.Win]::IsWindowVisible($h)) { Write-Log 'window capture skip (보이지 않는 콘솔 창 — Windows Terminal 등)'; return $null }
        return (Invoke-IsolatedWindowJpeg $h)   # 별도 프로세스 + 10초 상한(위 머리 주석)
    } catch { return $null }
}
function Get-LoginWindowJpegLive {
    # 살아 있는 로그인 창(대기 중일 때만 있다). 없으면 $null.
    if (-not $script:LoginProc) { return $null }
    try { if ($script:LoginProc.HasExited) { return $null } } catch { return $null }
    return (Get-LoginWindowJpeg $script:LoginProc)
}
function Get-AppWindowJpeg {
    # 자비스 앱 창 하나. 없으면 $null.
    # 🔴이름만 보고 고르지 않는다 — 이름이 같은 남의 프로그램이나 쓰시는 분이 따로 띄워 둔 창이 찍힐 수 있다
    #   (외부 검토 1차 지적 채택 2026-09-16). ⇒ **우리가 깐 자리에서 도는 것**만 찍는다.
    #   ⚠창 손잡이를 쥐고 있다가 쓰는 길은 못 쓴다 — 보통은 상시 가동 프로그램이 앱을 띄우고 우리는 그 자리에 없다.
    #   ⚠우리가 깐 자리를 모르면(프로그램을 못 찾은 실행) **찍지 않는다** — 모를 때는 안 찍는 쪽이 맞다.
    try {
        if (-not $script:CysCli) { Write-Log 'app window skip (우리가 깐 자리를 모른다)'; return $null }
        $dir = ''
        try { $dir = (Split-Path $script:CysCli -Parent) } catch { $dir = '' }
        if (-not $dir) { return $null }
        foreach ($n in @('cys-app', 'cysr', 'cys')) {
            foreach ($p in @(Get-Process -Name $n -ErrorAction SilentlyContinue)) {
                if ($p.MainWindowHandle -eq [IntPtr]::Zero) { continue }
                $exe = ''
                try { $exe = [string]$p.Path } catch { $exe = '' }
                if (-not $exe) { continue }
                if (-not $exe.StartsWith($dir.TrimEnd('\') + '\', [System.StringComparison]::OrdinalIgnoreCase)) { continue }
                return (Get-WindowJpeg $p.MainWindowHandle)
            }
        }
        Write-Log 'app window skip (우리가 깐 자리에서 도는 창을 못 찾았다)'
        return $null
    } catch { return $null }
}
function Get-EvidenceKindJpeg([string]$Kind) {
    # 종류 이름 → 그림. ⛔모르는 이름에는 **아무것도 주지 않는다**(전체 화면으로 대신하는 길을 만들지 않는다).
    # ⚠first_pane 은 이 판에서 **그림을 만들지 않는다** — 윈도우에서 첫 자리는 자비스 앱 창 **안의 한 칸**이라
    #   따로 잘라낼 창 손잡이가 없다. 그 자리의 내용은 글자 증거(seat=master · 끝 40줄)로 보낸다.
    #   ⇒ 없는 것을 app_window 로 이름만 바꿔 보내지 않는다(서버는 그것을 가려낼 수 없다).
    switch ($Kind) {
        'installer_window' { return (Get-InstallerWindowJpeg) }
        'login_window'     { return (Get-LoginWindowJpegLive) }
        'app_window'       { return (Get-AppWindowJpeg) }
        'first_pane'       { Write-Log 'first_pane skip (윈도우에서는 앱 창 안의 한 칸이라 따로 찍을 창이 없다)'; return $null }
        default            { Write-Log ('evidence image skip (모르는 종류): ' + $Kind); return $null }
    }
}

# ── 두 걸음 보내기 (계약 2절) ─────────────────────────────────────────────
function Send-EvidenceEvent([string]$Reason, [string]$Text) {
    # ① 증거 이벤트. 돌려주는 것 = @{ Seq; Token } (그림 자리) 또는 $null.
    #   ⚠글자는 **선택**이다 — 빈 글을 보내면 400 이라 아예 칸을 빼고 보낸다.
    #   ⚠흉내는 이 함수를 갈아 끼워 줄을 파일에 적는다(그래서 진행 전송과 따로 둔다).
    if ($Mode -ne 'full') { return $null }
    if (-not $script:NoticeShown) { return $null }   # 0.3.36: 고지 전에는 증거도 보내지 않는다(맥 evidence_event_send 짝)
    if ($env:JARVIS_NO_PROGRESS -eq '1') { return $null }
    try {
        $fields = [ordered]@{
            install_id        = (Get-InstallId)
            installer_version = $InstallerVersion
            os                = 'win'
            step              = (Get-CurrentStep)
            event             = 'evidence'
            at                = (Get-Date -Format o)
            reason            = $Reason
        }
        if ($Text) { $fields['text'] = [string]$Text; $fields['masked'] = $true }
        $body = ($fields | ConvertTo-Json -Compress -Depth 4)
        $ProgressPreference = 'SilentlyContinue'
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
        $r = Invoke-WebRequest -Uri (Get-EvidenceBaseUrl) -Method POST `
            -Body ([System.Text.Encoding]::UTF8.GetBytes($body)) `
            -ContentType 'application/json; charset=utf-8' -UseBasicParsing `
            -TimeoutSec $ProgressTimeoutSec -ErrorAction Stop
        $j = ConvertFrom-Json -InputObject ([string]$r.Content) -ErrorAction Stop
        Receive-CaptureRequest $j.capture   # 운영팀이 청한 촬영은 이 답에 실려 온다(계약 5절 · 하트비트가 곧 수신함)
        if ($null -eq $j.seq -or -not $j.upload_token) { return $null }
        return @{ Seq = [string]$j.seq; Token = [string]$j.upload_token }
    } catch {
        if (-not $script:ProgressWarned) {
            $script:ProgressWarned = $true
            Write-Log ('progress send failed (fail-open) - ' + $_.Exception.Message)
        }
        return $null
    }
}
function Send-EvidenceImage($Slot, [string]$Kind, $Bytes) {
    # ② 그림 한 장. 돌려주는 것 = $true 보냈다. fail-open — 무슨 일이 있어도 설치를 막지 않는다.
    # 🔴바이트 묶음으로 못을 박는다 — 다른 함수를 거쳐 온 그림은 낱개 값들의 묶음(Object[])으로 풀려 있을 수 있고,
    #   그대로 보내면 본문이 「숫자 글자」로 나가 길이가 어긋난다(2026-09-16 실측: 보내기가 통째로 실패했다).
    if ($null -ne $Bytes) { $Bytes = [byte[]]$Bytes }
    if ($null -eq $Slot -or -not $Slot.Token) { return $false }
    if ($script:EvidenceImageDone) { return $false }
    if ($EvidenceImageKinds -notcontains $Kind) { Write-Log ('evidence image skip (계약에 없는 종류): ' + $Kind); return $false }
    if ($null -eq $Bytes -or $Bytes.Length -eq 0) { Write-Log ('evidence image skip (그림이 없다): ' + $Kind); return $false }
    if ($Bytes.Length -gt $EvidenceImageMaxBytes) { Write-Log ('evidence image skip (' + $Bytes.Length + 'B > 한 장 상한): ' + $Kind); return $false }
    if ($script:EvidenceImageSent -ge $EvidenceImageCap) { Write-Log ('evidence image skip (설치당 ' + $EvidenceImageCap + '장 상한): ' + $Kind); return $false }
    try {
        $ProgressPreference = 'SilentlyContinue'
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
        $u = (Get-EvidenceBaseUrl) + '/evidence/' + $Slot.Seq + '/image?kind=' + $Kind + '&filename=' + $Kind + '.jpg'
        # ⛔길이를 손으로 넣지 마라 — 보내는 쪽이 이미 넣는다. 두 번 넣으면 본문과 어긋나 보내기가 거부된다
        #   (2026-09-16 실측 오류: content would exceed Content-Length). 계약이 요구하는 길이 머리글은 그대로 나간다.
        $h = @{ 'x-progress-upload' = $Slot.Token }
        [void](Invoke-WebRequest -Uri $u -Method POST -Body $Bytes -ContentType 'image/jpeg' `
            -Headers $h -UseBasicParsing -TimeoutSec $ProgressTimeoutSec -ErrorAction Stop)
        $script:EvidenceImageSent++
        Write-Log ('evidence image sent: ' + $Kind + ' ' + $Bytes.Length + 'B (' + $script:EvidenceImageSent + '/' + $EvidenceImageCap + ')')
        return $true
    } catch {
        # 🔴429 는 두 종류다 — 오늘 몫을 다 쓴 것(image_cap)이면 더 시도하지 않는다(재시도해도 같은 답이다).
        $code = 0; $errText = ''
        try { $code = [int]$_.Exception.Response.StatusCode } catch { $code = 0 }
        try { $errText = [string]$_.ErrorDetails.Message } catch { $errText = '' }
        if ($code -eq 429 -and $errText -match 'image_cap') {
            $script:EvidenceImageDone = $true
            Write-Log 'evidence image: 오늘 몫을 다 썼다(image_cap) — 이 실행에서는 더 올리지 않는다'
        } elseif (-not $script:EvidenceImageWarned) {
            $script:EvidenceImageWarned = $true
            Write-Log ('evidence image failed (fail-open) ' + $code + ' - ' + $_.Exception.Message)
        }
        return $false
    }
}
function Send-EvidenceImages($Slot, [string[]]$Kinds) {
    foreach ($k in @($Kinds)) { [void](Send-EvidenceImage $Slot $k (Get-EvidenceKindJpeg $k)) }
}
function Get-DefaultEvidenceKinds {
    # 정체·이상 징후에 함께 보내는 것 = 설치 창 + (살아 있으면) 로그인 창.
    $kinds = @('installer_window')
    if ($script:LoginProc) {
        $alive = $false
        try { $alive = -not $script:LoginProc.HasExited } catch { $alive = $false }
        if ($alive) { $kinds += 'login_window' }
    }
    return ,([string[]]$kinds)
}

# ── 운영팀 촬영 요청 (계약 5절 · 받는 쪽만 만든다) ─────────────────────────
function Receive-CaptureRequest($Req) {
    # 받으면 그 자리에서 쓰고 버린다. ⛔받았다는 확인을 서버에 돌려주지 않고, 재시도·영속화도 만들지 않는다
    #   (들고 있다가 어긋나는 쪽이 더 나쁘다 — 운영팀이 다시 걸면 된다). sig 는 우리가 검사하지 않는다(키가 없다).
    if ($null -eq $Req) { return }
    try {
        $kinds = @(@($Req.kinds) | Where-Object { $EvidenceImageKinds -contains [string]$_ })   # 모르는 이름은 **그것만** 건너뛴다
        if ($kinds.Count -eq 0) { Write-Log 'capture request: 찍을 수 있는 종류가 없다'; return }
        $script:CaptureRequested = [string[]]$kinds
        Write-Log ('capture request 받음: ' + ($kinds -join ','))
    } catch { }
}
function Invoke-CaptureRequested {
    # 받아 둔 촬영 요청이 있으면 그 자리에서 찍어 보낸다(reason=requested).
    if ($null -eq $script:CaptureRequested) { return }
    $kinds = $script:CaptureRequested
    $script:CaptureRequested = $null   # 1회성
    try {
        $slot = Send-EvidenceEvent 'requested' ''
        Send-EvidenceImages $slot $kinds
        Write-Log ('capture requested 처리: ' + ($kinds -join ','))
    } catch { Write-Log ('capture requested error (fail-open): ' + $_.Exception.Message) }
}

function Send-CaptureEvidence([string]$Reason, [string]$Detail) {
    # ⓕ 이상 징후 촉발(slow·retry·error-text) — 글자 증거 + 그림. (이유 × 단계)마다 한 번 · fail-open.
    #   0.3.36: 고지 전에는 촉발하지 않는다(지난 실행 꼬리의 error-text 가 [1/10] 앞에서 글자·창 그림을 보내던 길 · 한 번 표시도 남기지 않는다).
    if (-not $script:NoticeShown) { return }
    try {
        $step = Get-CurrentStep
        $key = $Reason + '|' + $step
        if ($script:CaptureSent.ContainsKey($key)) { return }
        $script:CaptureSent[$key] = $true
        $t = Get-EvidenceText
        if ($Detail) {
            # 🔴사유 글도 **반드시** 마스킹한다 — ⓕ③ 은 콘솔 줄을 통째로 넘기고 그 줄에는 경로·메일이 들어 있다.
            $head = Get-RemoteHelpTailBytes (Protect-EvidenceText ('[' + $Reason + '] ' + $Detail)) 400
            $t = $head + "`n" + [string]$t
        }
        $slot = Send-EvidenceEvent $Reason $t
        Send-EvidenceImages $slot (Get-DefaultEvidenceKinds)
        # 🔴여기도 마스킹한다 — 이 기록 파일(bootstrap.log)은 실패 때 통째로 붙여 보낸다.
        Write-Log ('capture evidence: ' + $key + ' ' + (Protect-EvidenceText ([string]$Detail)))
    } catch { Write-Log ('capture evidence error (fail-open): ' + $_.Exception.Message) }
}

# ── 설치 완료 뒤(post-install) 증거 — [10/10] 각성 판정 직후 한 번 ────────────────────────────
# 왜: 09-16 실기에서 설치는 성공으로 끝났는데 **첫 자리 화면에 훅 오류 3줄이 떠 있었다.** 설치기는 그것을 본 적이 없다.
function Get-PostInstallText([string]$Cli, [string]$Ref, [string]$Via = '') {
    # 돌려주는 것 = 마스킹·상한을 거친 글자(못 읽으면 '' · 재설치면 표식 한 줄은 남긴다)
    $mark = if ($Via -eq 'reinstall') { 'install=reinstall' + "`n" } else { '' }
    if (-not $Ref) { return $mark }
    $scr = Invoke-CysCapped $Cli ('read-screen --surface ' + $Ref) $ChildReadCapMs
    if ($null -eq $scr) { return $mark }
    $lines = @(([string]$scr).TrimEnd() -split "`r?`n")
    $from = [math]::Max(0, $lines.Count - 40)
    $hook = @($lines | Where-Object { $_ -match $EvidenceHookErrorPattern }).Count
    $body = $mark + 'seat=master' + "`n" + 'hook_errors=' + $hook + "`n" + (($lines[$from..($lines.Count - 1)]) -join "`n")
    return (Get-RemoteHelpTailBytes (Protect-EvidenceText $body) $EvidenceTextBytes)
}
function Send-PostInstallEvidence([string]$Cli, [string]$Ref, [string]$Via = '') {
    # fail-open · 설치당 한 번 · 설치를 막지 않는다(성공 끝맺음 뒤에 부른다).
    try {
        $key = 'post-install|10/10'
        if ($script:CaptureSent.ContainsKey($key)) { return }
        $script:CaptureSent[$key] = $true
        $t = Get-PostInstallText $Cli $Ref $Via
        $slot = Send-EvidenceEvent 'post-install' $t
        Send-EvidenceImages $slot @('app_window')
        Write-Log ('evidence sent: ' + $key + $(if ($Via) { ' via=' + $Via } else { '' }) + ' text=' + [System.Text.Encoding]::UTF8.GetByteCount([string]$t) + 'B')
    } catch { Write-Log ('post-install evidence error (fail-open): ' + $_.Exception.Message) }
}
$script:CaptureReady = $true

# ── 첨부 (보고가 열린 뒤에만 · 각각 실패해도 다음으로 · 계약 3절 순서) ──
function Get-FileBytesCapped($path, $max) {
    try {
        if (-not (Test-Path -LiteralPath $path)) { return $null }
        $bytes = [System.IO.File]::ReadAllBytes($path)
        if ($bytes.Length -le $max) { return $bytes }
        # 기록·화면 글자는 끝이 중요하다 — 끝에서 $max 바이트만 남긴다.
        $tail = New-Object byte[] $max
        [Array]::Copy($bytes, ($bytes.Length - $max), $tail, 0, $max)
        return $tail
    } catch { return $null }
}
# 글자 첨부(기록·설치 창 글자·환경 보고·프로세스 목록)는 보내기 전에 이 컴퓨터에서 지운다 — 보고 본문과 같은 가림 함수·같은 이름 묶음.
#   가림 v3 「둘로 가름」(모델 installerAttachment): **추정 없음** — 파일 크기 문지기(읽기 전) → 파일 전체를
#   엄격한 UTF-8 하나로 읽음(머리표 EF BB BF 는 뗀다 · UTF-16 은 머리표가 있어도 읽지 않는다) → NUL 이면 닫음 → 전체를 가림 → 끝에서 $max 바이트로 자름.
#   이름 묶음 = 보고를 열 때 수확한 묶음($script:RhNames · 넘침 보존) + 이 컴퓨터의 계정 이름 원본 + 이 파일에서 다시 수확.
#   ⚠닫힌 실패(크기 · 틀린 UTF-8 · NUL · 넘침 · 예산 · 시계 · 읽기 실패)면 `<전부 지움>` 한 낱말을 보낸다(파일이 있었다는 사실만 · 원문 0) ·
#     파일이 없거나 비었거나 머리표뿐이면 $null(보내지 않음).
function Get-RemoteHelpAttachKnown {
    $set = ConvertTo-RemoteHelpNameSet $script:RhNames
    $names = New-Object 'System.Collections.Generic.List[object]'
    foreach ($n in $set.Names) { $names.Add($n) }
    if ($env:USERNAME) { $names.Add([string]$env:USERNAME) }
    if ($env:USERPROFILE) { $names.Add([string](Split-Path -Leaf $env:USERPROFILE)) }
    return @{ names = $names.ToArray(); overflow = [bool]$set.Overflow }
}
function Get-ScrubbedTextBytes($path, $max) {
    $label = ''
    try {
        if (-not (Test-Path -LiteralPath $path)) { return $null }
        $label = Split-Path -Leaf $path
        # 크기 문지기 — 읽기 전에 바이트 수로(UTF-8 은 바이트 수 ≥ 코드 단위 수)
        $info = New-Object System.IO.FileInfo($path)
        if ($info.Length -eq 0) { return $null }
        if ($info.Length -gt $script:RhFieldUnitsMax) { Write-Log ('attach masked whole (size): ' + $label); return [System.Text.Encoding]::UTF8.GetBytes($script:RhScrubFull) }
        # 쓰는 중인 기록 파일도 읽히게 쓰기 공유로 연다 · 바이트 그대로 읽는다(글자셋 판정은 ConvertTo-RemoteHelpAttachment 의 엄격한 UTF-8 하나)
        $fs = New-Object System.IO.FileStream($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]'ReadWrite, Delete')
        $ms = New-Object System.IO.MemoryStream
        try { $fs.CopyTo($ms) } finally { $fs.Dispose() }
        $sent = ConvertTo-RemoteHelpAttachment $ms.ToArray() (Get-RemoteHelpAttachKnown) $max $script:RhScrubBudgetMs
        if ($null -eq $sent) { return $null }
        if ($sent.Full) { Write-Log ('attach masked whole (' + $sent.Reason + '): ' + $label) }
        return [byte[]]$sent.Bytes
    } catch {
        Write-Log ('attach scrub failed (통째 가림을 보냄): ' + $label + ' - ' + $_.Exception.GetType().Name)
        return [System.Text.Encoding]::UTF8.GetBytes($script:RhScrubFull)
    }
}
function Get-ProcTreeBytes {
    # 프로세스 목록도 글 첨부와 같은 길(가린 뒤 보냄 · 실행 파일 이름에 든 계정 이름·집 경로를 지운다)
    try {
        $tree = @(Get-ProcTree $PID)
        $lines = @('# 실행 중인 프로그램(뿌리 ' + $PID + ')')
        foreach ($t in $tree) { $lines += (('  ' * [int]$t.Depth) + [string]$t.Id + ' ' + [string]$t.Name) }
        $sent = ConvertTo-RemoteHelpAttachment ([System.Text.Encoding]::UTF8.GetBytes(($lines -join "`r`n"))) (Get-RemoteHelpAttachKnown) $AttachMaxBytes $script:RhScrubBudgetMs
        if ($null -eq $sent) { return $null }
        if ($sent.Full) { Write-Log ('attach masked whole (' + $sent.Reason + '): proc-tree.txt') }
        return [byte[]]$sent.Bytes
    } catch { return [System.Text.Encoding]::UTF8.GetBytes($script:RhScrubFull) }
}
function Send-Attachment($kind, $filename, $bytes) {
    # 돌려주는 것 = $true 보냈다. 보고가 없으면(x-help-client 없음) 아무것도 안 한다.
    if (-not $script:RhId) { return $false }
    if ($null -eq $bytes -or $bytes.Length -eq 0) { Write-Log ('attach skip (empty): ' + $kind); return $false }
    if ($bytes.Length -gt $AttachMaxBytes) { Write-Log ('attach skip (' + $bytes.Length + 'B > cap): ' + $kind); return $false }
    try {
        $fields = [ordered]@{ kind = $kind; filename = $filename; content_b64 = [Convert]::ToBase64String($bytes) }
        $r = Invoke-RemoteHelpHttp 'POST' ('/api/help/' + $script:RhId + '/attach') ($fields | ConvertTo-Json -Compress)
        if ($r.Code -eq 201) { Write-Log ('attach ok: ' + $kind + ' ' + $bytes.Length + 'B'); return $true }
        Write-Log ('attach failed (' + $r.Code + '): ' + $kind); return $false
    } catch { Write-Log ('attach error (fail-open): ' + $kind + ' - ' + $_.Exception.Message); return $false }
}
function Send-FailAttachments {
    # 보고가 열린 직후 부른다 — 계약 3절 순서 · 각각 fail-open. 로그인 창 그림은 대기 중 찍어 둔 것을 쓴다.
    if (-not $script:RhId) { return }
    [void](Send-Attachment 'log_full' 'bootstrap.log' (Get-ScrubbedTextBytes $LogFile $AttachMaxBytes))
    if ($script:TranscriptOn) { try { Stop-Transcript | Out-Null } catch { }; $script:TranscriptOn = $false }
    [void](Send-Attachment 'console_text' 'transcript.txt' (Get-ScrubbedTextBytes $TranscriptFile $AttachMaxBytes))
    # 🔴v0.3.20 — 전체 화면을 붙이던 자리다. 쓰시는 분의 다른 창이 함께 나가므로 **찍는 것만 설치 창 한정**으로 바꿨다.
    #   Get-ScreenJpeg 함수는 남겨 두되 **부르는 자리는 0** 이다(시험이 그 0 을 센다).
    #   ⚠칸 이름(kind)은 'screen_png' 그대로 둔다 — 첨부 6종과 그 순서는 **서버 계약(3절)**이고 우리가 혼자 바꿀 자리가 아니다.
    #     이름이 내용과 어긋나는 것은 알고 둔 것이다(서버가 계약을 손볼 때 함께 고칠 항목 · 보고서 2절에 올렸다).
    #     파일 이름만 사실대로 바꿨다 — 받는 사람이 무엇을 보고 있는지 알 수 있게.
    [void](Send-Attachment 'screen_png' 'installer-window.jpg' (Get-InstallerWindowJpeg))
    if ($script:LoginCapFiles.Count -gt 0) {
        foreach ($f in $script:LoginCapFiles) { [void](Send-Attachment 'login_window_png' (Split-Path -Leaf $f) (Get-FileBytesCapped $f $AttachMaxBytes)) }
    } else {
        Write-Log 'attach: login window capture 없음(로그인 창이 살아 있지 않았거나 못 찍었다)'
    }
    [void](Send-Attachment 'proc_tree' 'proc-tree.txt' (Get-ProcTreeBytes))
    [void](Send-Attachment 'env_full' 'env-report.md' (Get-ScrubbedTextBytes $ReportFile $AttachMaxBytes))
}

# ── 콘솔 빠른 편집(QuickEdit) 끄기 (2026-09-16) ─────────
# 🔴샌드박스 실측: 설치 창을 한 번 클릭하면 콘솔이 「선택」 모드로 들어가 출력이 멈추고, 그동안 설치가 13분 멈췄다
#   (사람이 Esc·Enter 를 누를 때까지 화면 쓰기가 막힌다 · 창 제목 앞에 「선택」 이 붙는다).
#   ⇒ 설치기가 도는 동안만 빠른 편집을 끄고, 끝맺음 뒤 원래 값으로 되돌린다(창을 닫지 않은 사람이 글을 복사할 수 있게).
# ⚠fail-open — 콘솔이 아니거나(입력 리디렉트·맥 흉내) 형식 등록·호출이 실패하면 아무 일도 하지 않는다(설치는 막지 않는다).
# ⚠여기서 안 재는 것: 맥에는 윈도우 콘솔이 없어 이 함수는 흉내로 못 돈다(정적 축만) · 윈도우 터미널(ConPTY) 창은 이 설정과 무관하다.
$script:QuickEditSaved = $null
function Disable-ConsoleQuickEdit {
    try {
        if ($env:OS -ne 'Windows_NT') { return }
        if ([Console]::IsInputRedirected) { return }
        if (-not ([System.Management.Automation.PSTypeName]'Jarvis.ConMode').Type) {
            Add-Type -Namespace Jarvis -Name ConMode -ErrorAction Stop -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll", SetLastError = true)] public static extern System.IntPtr GetStdHandle(int nStdHandle);
[System.Runtime.InteropServices.DllImport("kernel32.dll", SetLastError = true)] public static extern bool GetConsoleMode(System.IntPtr hConsole, out uint mode);
[System.Runtime.InteropServices.DllImport("kernel32.dll", SetLastError = true)] public static extern bool SetConsoleMode(System.IntPtr hConsole, uint mode);
'@
        }
        $h = [Jarvis.ConMode]::GetStdHandle(-10)   # STD_INPUT_HANDLE
        [uint32]$m = 0
        if (-not [Jarvis.ConMode]::GetConsoleMode($h, [ref]$m)) { return }
        if ((([int64]$m) -band 0x40) -eq 0) { return }   # ENABLE_QUICK_EDIT_MODE 가 이미 꺼져 있다
        $new = [uint32]((([int64]$m) -bor 0x80) -band 4294967231)   # ENABLE_EXTENDED_FLAGS 켜고 0x40 끔
        if ([Jarvis.ConMode]::SetConsoleMode($h, $new)) {
            $script:QuickEditSaved = $m
            Write-Log ('console quickedit off (was 0x' + ('{0:X}' -f $m) + ')')
        }
    } catch { try { Write-Log ('console quickedit untouched (fail-open): ' + $_.Exception.Message) } catch { } }
}
function Restore-ConsoleQuickEdit {
    try {
        if ($null -eq $script:QuickEditSaved) { return }
        $h = [Jarvis.ConMode]::GetStdHandle(-10)
        [void][Jarvis.ConMode]::SetConsoleMode($h, [uint32]$script:QuickEditSaved)
        $script:QuickEditSaved = $null
    } catch { }
}

# ── 자동 갱신 잠금 참가·위임 · 롤백 자산 보존 (cysr 1.1.8 · 설계 AUTO-UPDATE-118 3-2절 · 3-7절 ② · 📌13′) ──
#   맥판 bootstrap.sh 「자동 갱신 잠금」 절과 같은 계약 — 다른 것만 적는다.
#   · 잠금 = %LOCALAPPDATA%\cys-update\txn.lock 의 0번 바이트 배타 잠금(LockFileEx · FileStream.Lock) — **이 PowerShell 프로세스가 쥔다**
#     (설치 도우미는 `powershell -File` 로 따로 뜬 프로세스라 끝나면 OS 가 푼다). cys 의 잠금(전 범위)·설치기 ⓪-a(0번 바이트)와 겹쳐 서로 막는다.
#   · 소유자 기록 pid = $PID · start_time = 이 프로세스 생성 시각(FILETIME ÷ 10^7 − 11644473600 = cys 가 sysinfo 로 재는 값과 같은 식).
#   · 위임 = setup.exe /CYSTXN · init-pack·rotate --txn + **그 자식에만** env CYS_UPDATE_TXN(Invoke-WithCysTxnEnv · rotate 는 psi 환경) · 데몬을 띄울 수 있는
#     cys 호출(ping·daemon·new-surface·감지 표)도 그 호출에만(잠금을 쥔 동안 토큰 없는 자동 기동은 cys 가 거부한다).
#     ⛔프로세스 전체 $env: 0(2판 이종 검토 1·교차 검토 4) — 클로드 설치기·로그인·앱 창·자비스는 토큰을 못 본다(그 후손이 토큰으로 참가 명령을 부르면 조상 검증까지 통과한다).
#   · 롤백 자산 = 새 cys.exe 의 `self-update --preserve-installer`(본문은 불변 보관소에서 · 검증·놓기는 cys 한 곳 · 여기서는 부르기만).
$CysUpdateDir   = Join-Path $env:LOCALAPPDATA 'cys-update'
$CysTxnRetryMax = 3
$CysTxnRetrySec = $(if ($env:JARVIS_TXN_RETRY_SEC) { [int]$env:JARVIS_TXN_RETRY_SEC } else { 30 })   # 시험만 줄인다(사람이 쓰는 길 = 30)
$CysTxnPrivateSddl = 'D:P(A;OICI;FA;;;OW)(A;OICI;FA;;;SY)'   # cys update::ensure_private_dir 와 같은 값(소유자·SYSTEM 만)
$CysTxnBusySay    = '자비스가 지금 새 판으로 바꾸는 중이에요. 5분 뒤 다시 실행해 주세요.'
$CysTxnRecoverSay = '자비스가 지난번 새 판 바꾸기를 마무리하는 중이에요. 5분 뒤 다시 실행해 주세요.'
$CysTxnWaitSay    = '자비스가 지금 새 판으로 바꾸는 중이라 잠시 기다려 봅니다(최대 약 2분).'   # 3판(2차 검토 N8): 첫 재시도에 화면 1줄(무화면 ≈130초 제거)
# 3판(2차 검토 N1 · 이종 검토 2차): 기다려도 안 풀리는 원인 = J-UPD-03 「잠금 자리 이상」(원인별 문구 · 원격 해결 열림) — busy 만 J-UPD-01(기다림)
$CysTxnOddSay = @{
    unsafe  = '자비스의 새 판 바꾸기 자리(cys-update 폴더)가 이 계정 전용이 아니거나 다른 곳으로 이어져 있어, 안전을 위해 아무것도 바꾸지 않았습니다.'
    nolock  = '자비스의 새 판 바꾸기 자리(잠금 파일)를 열거나 쓰지 못해 아무것도 바꾸지 않았습니다. 백신이나 권한 때문일 수 있습니다.'
    refused = '자비스의 새 판 바꾸기 자리를 이 설치 도우미가 넘겨받지 못해 여기서 멈췄습니다.'
    nojudge = '지난번 새 판 바꾸기 기록이 오래 남아 있는데 판정할 프로그램이 없어, 덮어 깔지 않고 멈췄습니다.'
}
$CysTxnJournalStaleMin = 30   # 3판(N1 ⑥): 판정할 cys 가 없는 저널이 이보다 오래면 기다려도 안 풀린다 = J-UPD-03(종결 저널은 제외 · 4판 m2)
$CysTxnRecheckMax = 3          # 4판(3차 검토 m4): nolock(자리를 못 엶·씀)은 J-UPD-03 전에 제자리 짧은 재확인 — 백신 순간 잠김 흡수 · busy 기다림과 별개
$CysTxnRecheckSec = $(if ($null -ne $env:JARVIS_TXN_RECHECK_SEC) { [int]$env:JARVIS_TXN_RECHECK_SEC } else { 1 })   # 상한 = 3 × 1초(시험만 줄인다)
$CysTxnTerminalStates = @('DONE', 'DEFERRED', 'RB_DONE', 'RB_FAILED', 'PACK_DONE')   # cys journal::State::is_terminal 과 같은 칸
$CysAssetsDlTimeoutSec = $(if ($env:JARVIS_ASSETS_DL_TIMEOUT_SEC) { [int]$env:JARVIS_ASSETS_DL_TIMEOUT_SEC } else { 900 })   # 4판(3차 검토 M1): 본 받기([5/10] -TimeoutSec 900)와 같은 상한
$script:CysTxnLock  = $null   # 쥔 FileStream
$script:CysTxnToken = ''
$script:CysTxnOwner = $null   # 소유자 기록 칸(묘비를 쓸 때 다시 쓴다)
$script:CysTxnState = ''

function Get-CysTxnStartTime {
    # 이 프로세스 생성 시각(epoch 초) — sysinfo(windows) compute_start 와 같은 식 · 정수 나눗셈(배정밀도로 18자리를 나누면 끝자리가 흔들린다)
    $ft = [long]([System.Diagnostics.Process]::GetCurrentProcess().StartTime.ToFileTimeUtc())
    $rem = [long]0
    return ([System.Math]::DivRem($ft, [long]10000000, [ref]$rem) - [long]11644473600)
}
function New-CysTxnDir {
    # 없으면 소유자 전용 DACL 로 만든다(못 하면 보통 폴더 — 사용자 프로필 상속 꼴도 cys 가 받아들인다) · rc = 폴더가 있는가
    if (Test-Path -LiteralPath $CysUpdateDir -PathType Container) { return $true }
    try {
        $ds = New-Object System.Security.AccessControl.DirectorySecurity
        $ds.SetSecurityDescriptorSddlForm($CysTxnPrivateSddl)
        [void][System.IO.Directory]::CreateDirectory($CysUpdateDir, $ds)
    } catch {
        try { [void][System.IO.Directory]::CreateDirectory($CysUpdateDir) } catch { }
    }
    return (Test-Path -LiteralPath $CysUpdateDir -PathType Container)
}
function Test-CysTxnSddlPrivate([string]$Sddl, [string]$Me) {
    # 순수 — cys update::sd_is_private 와 같은 규칙: 소유자 = 나·BA·SY · 허용 ACE = OW·SY·BA·나 뿐 · 거부 ACE 무관 · NO_ACCESS_CONTROL·못 읽는 꼴 = 아님
    $alias = $Me
    if ($Me -eq 'S-1-5-18') { $alias = 'SY' } elseif ($Me -match '^S-1-5-21-.*-500$') { $alias = 'LA' } elseif ($Me -match '^S-1-5-21-.*-501$') { $alias = 'LG' }
    $o = $Sddl.IndexOf('O:'); $d = $Sddl.IndexOf('D:')
    if ($o -lt 0 -or $d -lt 0 -or $o -gt $d) { return $false }
    $g = $Sddl.IndexOf('G:', $o + 2)
    $oe = if ($g -ge 0 -and $g -lt $d) { $g } else { $d }
    $owner = $Sddl.Substring($o + 2, $oe - $o - 2)
    if (-not (($owner -ceq $Me) -or ($owner -ceq $alias) -or ($owner -ceq 'BA') -or ($owner -ceq 'SY'))) { return $false }
    $dacl = $Sddl.Substring($d + 2)
    $s = $dacl.IndexOf('S:'); if ($s -ge 0) { $dacl = $dacl.Substring(0, $s) }
    $fe = $dacl.IndexOf('('); if ($fe -lt 0) { $fe = $dacl.Length }
    if ($dacl.Substring(0, $fe).Contains('NO_ACCESS_CONTROL')) { return $false }
    foreach ($ace in @($dacl.Substring($fe) -split '[()]' | Where-Object { $_ })) {
        $f = $ace.Split(';')
        if ($f.Count -ne 6) { return $false }
        if ($f[0] -ceq 'A') { if (-not (($f[5] -ceq 'OW') -or ($f[5] -ceq 'SY') -or ($f[5] -ceq 'BA') -or ($f[5] -ceq $Me) -or ($f[5] -ceq $alias))) { return $false } }
        elseif ($f[0] -cne 'D') { return $false }
    }
    return $true
}
function Test-CysTxnPathPrivate([string]$Path) {
    # 2판(교차 검토 5): 진입마다 — 갱신 폴더·잠금·소유자 기록이 연결점(reparse·junction)이 아니고 소유자 전용(DACL read-back)인가 · 없음 = 참(우리가 만든다) · 못 읽음 = 아님
    if (-not (Test-Path -LiteralPath $Path)) { return $true }
    try {
        $it = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if ($it.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { return $false }
        if ([System.Environment]::OSVersion.Platform -ne 'Win32NT') { return $true }   # 윈 아닌 곳(맥 pwsh 시험) = 연결점만 본다
        $sddl = (Get-Acl -LiteralPath $Path -ErrorAction Stop).Sddl
        return (Test-CysTxnSddlPrivate $sddl ([System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value))
    } catch { return $false }
}
$CysTxnRenameSource = @'
using System;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
namespace Jarvis {
public static class TxnRename {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern SafeFileHandle CreateFileW(string name, uint access, uint share, IntPtr sa, uint disp, uint flags, IntPtr tmpl);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool SetFileInformationByHandle(SafeFileHandle h, int cls, IntPtr info, uint size);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool MoveFileExW(string src, string dst, uint flags);
    // 0 = 바꿔치기 됨 · 아니면 마지막 Win32 오류. 순서 = Rust std::fs::rename(윈)과 같다: FileRenameInfoEx(바꾸기 + POSIX 꼴) → MoveFileEx(바꾸기)
    public static int Replace(string src, string dst) {
        int err = 0;
        using (SafeFileHandle h = CreateFileW(src, 0x00010000 | 0x00100000, 7, IntPtr.Zero, 3, 0, IntPtr.Zero)) {
            if (h.IsInvalid) { err = Marshal.GetLastWin32Error(); }
            else {
                byte[] name = System.Text.Encoding.Unicode.GetBytes(dst.StartsWith(@"\\?\") ? dst : @"\\?\" + dst);
                int off = 2 * IntPtr.Size + 4;
                int size = off + name.Length + 2;
                IntPtr buf = Marshal.AllocHGlobal(size);
                try {
                    for (int i = 0; i < size; i++) { Marshal.WriteByte(buf, i, 0); }
                    Marshal.WriteInt32(buf, 0, 0x1 | 0x2);
                    Marshal.WriteInt32(buf, 2 * IntPtr.Size, name.Length);
                    Marshal.Copy(name, 0, IntPtr.Add(buf, off), name.Length);
                    if (SetFileInformationByHandle(h, 22, buf, (uint)size)) { return 0; }
                    err = Marshal.GetLastWin32Error();
                } finally { Marshal.FreeHGlobal(buf); }
            }
        }
        if (MoveFileExW(src, dst, 0x1 | 0x8)) { return 0; }
        int e2 = Marshal.GetLastWin32Error();
        return (e2 != 0) ? e2 : err;
    }
}
}
'@
$script:CysTxnRenameOk = $null
function Rename-CysTxnReplace([string]$Src, [string]$Dst) {
    # 임시 → 제자리 바꿔치기 한 번 — cys write_atomic(std::fs::rename)과 같은 운영체제 길(윈) · 그 함수를 못 붙이는 기계·윈 아닌 곳 = File.Replace/Move
    if ($null -eq $script:CysTxnRenameOk) {
        $script:CysTxnRenameOk = $false
        if ([System.Environment]::OSVersion.Platform -eq 'Win32NT') {
            try {
                if (-not ('Jarvis.TxnRename' -as [type])) { Add-Type -TypeDefinition $CysTxnRenameSource -Language CSharp -ErrorAction Stop }
                $script:CysTxnRenameOk = $true
            } catch { Write-Log ('txn: 바꿔치기 함수를 못 붙임 — File.Replace 로 · ' + $_.Exception.Message) }
        }
    }
    if ($script:CysTxnRenameOk) {
        $e = [Jarvis.TxnRename]::Replace([System.IO.Path]::GetFullPath($Src), [System.IO.Path]::GetFullPath($Dst))
        if ($e -ne 0) { throw ('Win32 ' + $e + ' ' + ([System.ComponentModel.Win32Exception]::new([int]$e)).Message) }
        return
    }
    if (Test-Path -LiteralPath $Dst) { [System.IO.File]::Replace($Src, $Dst, $null) } else { [System.IO.File]::Move($Src, $Dst) }
}
function Write-CysTxnFile([string]$Path, [byte[]]$Bytes) {
    # 원자 쓰기(임시 → 바꿔치기) — 소유자 기록은 cys·설치기 ⓪-a 가 읽는다(찢어진 내용 0)
    #   ⚠File.Replace 는 윈 CI 에서 방금 쓴 기록 위로 3초 내내 실패했다(37548178821 · 37548828686 의 [ⓔ] 3.3초 = 옛 「지우고 옮기기」 폴백이 살림)
    #     ⇒ 바꿔치기 = Rename-CysTxnReplace(cys 와 같은 길) · 100ms 간격 30번(3초)까지 다시 해 본다.
    #   ⛔2판(교차 검토 3): 「지우고 옮기기」 폴백 삭제 — 기록이 없는 창은 정상 위임 자식을 rc 26 으로 만든다 · 끝내 못 바꾸면 throw(부르는 쪽이 잠금을 쥔 채 판단).
    $tmp = $Path + '.u5.' + $PID
    [System.IO.File]::WriteAllBytes($tmp, $Bytes)
    $last = ''
    for ($i = 0; $i -lt 30; $i++) {
        try { Rename-CysTxnReplace $tmp $Path; return } catch { $last = $_.Exception.Message; Start-Sleep -Milliseconds 100 }
    }
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    throw ('바꿔치기 실패(3초): ' + $last)
}
function ConvertTo-CysTxnOwnerJson($o) {
    # lock.rs Owner 와 같은 칸 · 들여쓰기 JSON(설치기 ⓪-a 는 공백을 걷어 '"txn_id":"<id>"' · '"epoch":<n>,' 를 찾는다)
    $rel = if ($o.released) { 'true' } else { 'false' }
    $j = "{`n  `"owner`": `"install-link`",`n  `"pid`": $($o.pid),`n  `"txn_id`": `"$($o.txn_id)`",`n  `"epoch`": $($o.epoch),`n  `"started_at`": $($o.started_at),`n  `"boot_id`": $($o.boot_id),`n  `"start_time`": $($o.start_time),`n  `"released`": $rel`n}"
    return (New-Object System.Text.UTF8Encoding($false)).GetBytes($j)
}
function Test-CysTxnFree([string]$Path) {
    # 그 잠금 파일이 지금 비었는가(0번 바이트 배타를 잠깐 잡아 본다 · 잡으면 바로 놓는다) · 못 열면 비지 않은 것으로(조용한 진행 0)
    $f = $null
    try {
        $f = [System.IO.File]::Open($Path, 'OpenOrCreate', 'ReadWrite', 'ReadWrite')
        $f.Lock(0, 1); $f.Unlock(0, 1); return $true
    } catch { return $false } finally { if ($f) { $f.Close() } }
}
function Lock-CysTxnOnce {
    # 한 번 잡아 본다 → $script:CysTxnState = ok · busy(기다림) · nodir(폴더가 없고 만들 수도 없음 = lock.rs participate 처럼 잠금 없이 진행) ·
    #   nolock(폴더는 있는데 잠금·기록을 못 엶·씀) · unsafe(소유자 전용 아님 / 연결점) — nolock·unsafe 는 다시 해 보지 않고 J-UPD-03 (순서 = lock.rs acquire: 배타 잠금 → 기록)
    $script:CysTxnState = 'nolock'
    $existed = Test-Path -LiteralPath $CysUpdateDir
    if (-not (New-CysTxnDir)) { if (-not $existed) { $script:CysTxnState = 'nodir' }; Write-Log 'txn: 갱신 폴더를 만들 수 없음'; return }
    $lockPath = Join-Path $CysUpdateDir 'txn.lock'
    $ownerPath = Join-Path $CysUpdateDir 'txn.owner.json'
    foreach ($pp in @($CysUpdateDir, $lockPath, $ownerPath)) {
        if (-not (Test-CysTxnPathPrivate $pp)) { $script:CysTxnState = 'unsafe'; Write-Log ('txn: 소유자 전용이 아니거나 연결점 — 끝(2판 교차 검토 5) · ' + (Redact $pp)); return }
    }
    $lk = $null
    try { $lk = [System.IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'ReadWrite') } catch { Write-Log ('txn: 잠금 파일을 열 수 없음(nolock) · ' + $_.Exception.Message); return }
    try { $lk.Lock(0, 1) } catch { $lk.Close(); $script:CysTxnState = 'busy'; Write-Log 'txn: busy txn.lock'; return }
    $prev = $null; $epoch = 1
    if (Test-Path -LiteralPath $ownerPath) {
        try { $prev = [System.IO.File]::ReadAllBytes($ownerPath); $epoch = [long]((([System.Text.Encoding]::UTF8.GetString($prev)) | ConvertFrom-Json).epoch) + 1 } catch { $epoch = 1 }
    }
    $rb = New-Object byte[] 16
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($rb)
    $id = -join ($rb | ForEach-Object { $_.ToString('x2') })
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $boot = $now - [long]([System.Diagnostics.Stopwatch]::GetTimestamp() / [System.Diagnostics.Stopwatch]::Frequency)
    $o = [pscustomobject]@{ pid = $PID; txn_id = $id; epoch = $epoch; started_at = $now; boot_id = $boot; start_time = (Get-CysTxnStartTime); released = $false }
    try { Write-CysTxnFile $ownerPath (ConvertTo-CysTxnOwnerJson $o) } catch { $lk.Unlock(0, 1); $lk.Close(); Write-Log ('txn: 소유자 기록을 쓸 수 없음(nolock) · ' + $_.Exception.Message); return }
    # 옛 트랜잭션의 위임 자식·토큰 없는 참가 명령이 아직 일하는 중이면 열지 않는다(소유자 기록을 먼저 쓴 뒤에 본다 · 거절이면 직전 기록 복원)
    $names = @('txn.child.lock') + @(1..4 | ForEach-Object { 'txn.child.lock.' + $_ } | Where-Object { Test-Path -LiteralPath (Join-Path $CysUpdateDir $_) }) + @('txn.part.lock')
    foreach ($n in $names) {
        if (Test-CysTxnFree (Join-Path $CysUpdateDir $n)) { continue }
        $restored = $true
        try { if ($prev) { Write-CysTxnFile $ownerPath $prev } else { Remove-Item -LiteralPath $ownerPath -Force -ErrorAction Stop } } catch { $restored = $false; Write-Log ('txn: 직전 소유자 기록 복원 실패 — 끝(3판 N6 · ' + $_.Exception.Message + ')') }
        $lk.Unlock(0, 1); $lk.Close()
        $script:CysTxnState = $(if ($restored) { 'busy' } else { 'nolock' }); Write-Log ('txn: ' + $script:CysTxnState + ' ' + $n); return
    }
    $script:CysTxnLock = $lk; $script:CysTxnOwner = $o; $script:CysTxnToken = ($id + ':' + $epoch); $script:CysTxnState = 'ok'
}
function Unlock-CysTxn {
    # 놓기 = 묘비(released:true)를 먼저 쓰고 잠금을 푼다(lock.rs 와 같은 순서) · 토큰·env 는 언제나 거둔다 · 쥔 것이 없으면 env 만 지운다
    #   ⛔2판(교차 검토 3): 묘비를 못 쓰면 **잠금을 쥔 채** 둔다 — 「잠금 풀림 + 묘비 없는 옛 기록 + 이 창 생존」 이면 새 러너가 잠금을 잡고 기록을 쓰기 전 창에서
    #     옛 토큰이 새 세대 잠금 아래 받아들여질 수 있다. 쥔 채면 이 창이 끝날 때 OS 가 풀고(그때 옛 토큰의 조상 검증이 깨진다) · 다음 Unlock-CysTxn 이 묘비를 다시 해 본다.
    if ($script:CysTxnLock) {
        $tomb = $false
        try { $script:CysTxnOwner.released = $true; Write-CysTxnFile (Join-Path $CysUpdateDir 'txn.owner.json') (ConvertTo-CysTxnOwnerJson $script:CysTxnOwner); $tomb = $true } catch { Write-Log ('txn: 묘비를 쓰지 못함 — 잠금은 이 창이 끝날 때까지 쥔다(2판 교차 검토 3) · ' + $_.Exception.Message) }
        if ($tomb) {
            try { $script:CysTxnLock.Unlock(0, 1) } catch { }
            try { $script:CysTxnLock.Close() } catch { }
            $script:CysTxnLock = $null
            Write-Log ('txn: released ' + $script:CysTxnOwner.txn_id + ':' + $script:CysTxnOwner.epoch)
        }
    }
    $script:CysTxnToken = ''
    Remove-Item Env:CYS_UPDATE_TXN -ErrorAction SilentlyContinue
    Remove-Item Env:CYS_UPDATE_TXN_DEPTH -ErrorAction SilentlyContinue
}
function Invoke-WithCysTxnEnv([scriptblock]$Body) {
    # 2판(이종 검토 1·교차 검토 4): 이 블록에서 띄우는 프로세스에만 토큰 env(참가 명령 · 설치기 · 데몬을 띄울 수 있는 cys 호출) · 쥔 것이 없으면 그대로 · 뒤에 지운다
    if (-not $script:CysTxnToken) { return (& $Body) }
    $env:CYS_UPDATE_TXN = $script:CysTxnToken
    try { return (& $Body) } finally { Remove-Item Env:CYS_UPDATE_TXN -ErrorAction SilentlyContinue }
}
function Invoke-WithoutCysTxnEnv([scriptblock]$Body) {
    # 오래 사는 자식(앱 창 · 자비스)을 띄울 때만 토큰 env 를 잠깐 걷는다 — 띄운 뒤 되돌린다
    $saved = $env:CYS_UPDATE_TXN
    Remove-Item Env:CYS_UPDATE_TXN -ErrorAction SilentlyContinue
    try { return (& $Body) } finally { if ($saved) { $env:CYS_UPDATE_TXN = $saved } }
}
function Get-CysTxnJournalWord([string]$Json) {
    # 순수 — `cys self-update --journal-state --json` 한 줄 → wait(온전한 기록이 끝나지 않음) · go · 빈 값(못 읽음)
    try { $j = $Json | ConvertFrom-Json } catch { return '' }
    if ($null -eq $j -or $null -eq $j.journal) { return '' }
    if (($j.journal -eq 'ok') -and ($null -ne $j.terminal) -and (-not $j.terminal)) { return 'wait' }
    return 'go'
}
function Get-CysSetupArgs([string]$Dir) {
    # 순수 — 설치기 인자 한 문자열(NSIS: /S · 잠금을 쥐었으면 /CYSTXN=<토큰> · /D 는 마지막·따옴표 없이)
    $txnArg = if ($script:CysTxnToken) { ' /CYSTXN=' + $script:CysTxnToken } else { '' }
    return ('/S' + $txnArg + ' /D=' + $Dir)
}
function Get-CysTxnJournalVerdict {
    # go · wait · nojudge — 온전한데 끝나지 않았으면 wait · 망가졌으면(cys 가 degraded·corrupt 라고 말함) go(📌18 재설치 길) ·
    #   판정할 cys 가 없으면 nojudge(덮지 않는다 · 2판 교차 검토 6 · 저널이 오래면 Enter-CysTxn 이 J-UPD-03) · cys 호출 시한 20초(3판 N11 · 맥 alarm 20 짝)
    if (-not (Test-Path -LiteralPath (Join-Path $CysUpdateDir 'journal.json')) -and -not (Test-Path -LiteralPath (Join-Path $CysUpdateDir 'journal.prev.json'))) { return 'go' }
    $cands = @((Join-Path $CysUpdateDir 'runner\cys.exe'))
    try { $b = Test-CysBody; if ($b.Body -and $b.Cli) { $cands += [string]$b.Cli } } catch { }
    foreach ($c in $cands) {
        if (-not (Test-Path -LiteralPath $c)) { continue }
        try {
            $out = [string](Invoke-CysCapped $c 'self-update --journal-state --json' 20000)
            if (-not $out) { continue }
            $v = Get-CysTxnJournalWord $out
            if (-not $v) { continue }
            Write-Log ('txn: journal ' + $out + ' (판정 ' + $v + ' · ' + (Redact $c) + ')')
            return $v
        } catch { continue }
    }
    if (Test-CysTxnJournalTerminal) { Write-Log 'txn: 판정할 cys 없음 · 저널 = 종결 상태 — 진행(4판 m2)'; return 'go' }
    Write-Log 'txn: 저널 판정 불가(판정할 cys 없음) — 덮지 않는다(2판 교차 검토 6)'
    return 'nojudge'
}
function Enter-CysTxn {
    # 본문 시작 직후 · 0 = 계속 · 26 = 끝(문구·진단 코드를 찍었다)
    if ($Mode -ne 'full') { return 0 }
    Remove-Item Env:CYS_UPDATE_TXN -ErrorAction SilentlyContinue   # 2판(이종 검토 1·교차 검토 4): 물려받은 토큰도 프로세스 전체에 두지 않는다
    Remove-Item Env:CYS_UPDATE_TXN_DEPTH -ErrorAction SilentlyContinue
    $n = 0
    while ($true) {
        Lock-CysTxnOnce
        if ($script:CysTxnState -ne 'busy') { break }   # 3판(N1): 다시 해 볼 값어치가 있는 것 = busy(남이 쥠) 하나뿐
        $n++
        if ($n -gt $CysTxnRetryMax) { break }
        if ($n -eq 1) { Say $CysTxnWaitSay }
        Write-Log ('txn: busy — ' + $CysTxnRetrySec + 's 뒤 다시(' + $n + '/' + $CysTxnRetryMax + ')')
        Start-Sleep -Seconds $CysTxnRetrySec
    }
    if ($script:CysTxnState -eq 'nolock') {
        # 4판(m4): 「자리 이상」 판정 전 제자리 재확인(최대 $CysTxnRecheckMax × $CysTxnRecheckSec 초) — 그사이 busy 가 되면 그대로 J-UPD-01(기다림 루프로 되돌아가지 않는다)
        for ($i = 1; $i -le $CysTxnRecheckMax -and $script:CysTxnState -eq 'nolock'; $i++) {
            Write-Log ('txn: nolock — 재확인 ' + $i + '/' + $CysTxnRecheckMax)
            Start-Sleep -Seconds $CysTxnRecheckSec
            Lock-CysTxnOnce
        }
    }
    if ($script:CysTxnState -eq 'nodir') {
        Write-Log 'txn: 갱신 폴더가 없고 만들 수도 없음 — 잠금 없이 진행(lock.rs participate 와 같이 · 3판 N1)'
        return 0
    }
    if ($script:CysTxnState -eq 'busy') {
        Say $CysTxnBusySay
        Write-JCode 'J-UPD-01' '자비스가 새 판으로 바꾸는 중이라 이번에는 아무것도 바꾸지 않았습니다'
        Set-NextStepRerun '5분 뒤 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        return 26
    }
    if ($script:CysTxnState -ne 'ok') { Write-CysTxnOdd $script:CysTxnState; return 26 }
    Write-Log ('txn: held ' + $script:CysTxnToken + ' (owner pid ' + $PID + ')')
    $v = Get-CysTxnJournalVerdict
    if ($v -eq 'go') { return 0 }
    Unlock-CysTxn
    if (($v -eq 'nojudge') -and (Test-CysTxnJournalStale)) { Write-CysTxnOdd 'nojudge'; return 26 }
    Say $CysTxnRecoverSay
    Write-JCode 'J-UPD-02' '지난번 새 판 바꾸기의 마무리를 기다립니다'
    Set-NextStepRerun '5분 뒤 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
    return 26
}
function Test-CysTxnJournalTerminal {
    # 4판(3차 검토 m2) · 5판(4차 검토 n1): 판정할 cys 가 없을 때만 — 두 슬롯(journal.json · journal.prev.json) 중 generation 큰 쪽(= cys 가 최신으로 읽는 쪽 ·
    #   journal.rs commit_next 가 번갈아 쓴다)의 state 가 종결(cys is_terminal 과 같은 칸)이면 참 · 한쪽만 읽히면 그쪽 · 둘 다 못 읽음 = 거짓(종전 갈래)
    $best = $null
    foreach ($n in @('journal.json', 'journal.prev.json')) {
        try { $j = [System.IO.File]::ReadAllText((Join-Path $CysUpdateDir $n)) | ConvertFrom-Json } catch { continue }
        if ($null -eq $j -or $null -eq $j.state) { continue }
        $g = [long]0; if ($null -ne $j.generation) { $g = [long]$j.generation }
        if ($null -eq $best -or $g -gt $best.g) { $best = [pscustomobject]@{ g = $g; s = [string]$j.state } }
    }
    if ($null -eq $best) { return $false }
    return ($CysTxnTerminalStates -contains $best.s)
}
function Test-CysTxnJournalStale {
    # 저널(journal.json · journal.prev.json 중 새 것)이 $CysTxnJournalStaleMin 분보다 오래됐는가 — 복구기가 도는 중이면 저널은 금방 바뀐다
    $ts = @(@('journal.json', 'journal.prev.json') | ForEach-Object { Join-Path $CysUpdateDir $_ } | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { (Get-Item -LiteralPath $_).LastWriteTimeUtc })
    if ($ts.Count -eq 0) { return $false }
    return ((([DateTime]::UtcNow) - ($ts | Sort-Object -Descending | Select-Object -First 1)).TotalMinutes -gt $CysTxnJournalStaleMin)
}
function Write-CysTxnOdd([string]$Why) {
    # J-UPD-03 「잠금 자리 이상」 — 기다려도 풀리지 않는 원인(unsafe · nolock · refused · nojudge) · 원인별 문구 1줄 · 원격 해결은 열린다(J-UPD-01·02 와 다르다)
    Say $CysTxnOddSay[$Why]
    Write-Log ('txn: J-UPD-03 ' + $Why)
    Write-JCode 'J-UPD-03' ('자비스의 새 판 바꾸기 자리가 이상해 멈췄습니다(' + $Why + ')')
}
function Stop-CysTxnRefused([string]$What) {
    # 위임이 거부됐다(cys rc 26 · 설치기 exit 6) — 설계 3-2절 「못 잡으면 문구로 끝」 · 잠금은 본문 finally 가 놓는다
    #   3판(N1): 위임 거부는 기계 결정적(시작 시각·기록 불일치)이라 기다려도 안 풀린다 = J-UPD-03(원격 해결 열림)
    Write-Log ('txn: ' + $What + ' 위임 거부 — 끝(2판 교차 검토 1 · 무잠금 재실행 0)')
    Write-CysTxnOdd 'refused'
    exit 26
}
function Invoke-CysTxnLogged($what, $cli, $cmdArgs) {
    # Invoke-Logged 와 같되 잠금을 쥐었으면 --txn 위임(env 는 이 호출에만) · 위임 거부(rc 26)면 J-UPD-03 + 끝(2판 교차 검토 1 · 3판 N1)
    if ($script:CysTxnToken) {
        $rc = Invoke-WithCysTxnEnv { Invoke-Logged $what $cli (@($cmdArgs) + @('--txn', $script:CysTxnToken)) }
        if ($rc -ne 26) { return $rc }
        Stop-CysTxnRefused $what   # 2판(교차 검토 1): 위임 거부 = 문구 1줄 + 끝(잠금 없이 다시 하지 않는다)
    }
    return (Invoke-Logged $what $cli $cmdArgs)
}
function Get-CysAssetsWord([string]$Json) {
    # 순수 — `cys self-update --journal-state --json` 의 n7_installer → $true · $false · $null(그 칸 없음 = 옛 판 · 못 읽음)
    try { $j = $Json | ConvertFrom-Json } catch { return $null }
    if ($null -eq $j -or $null -eq $j.n7_installer) { return $null }
    if ($j.seq -eq 0) { return $null }   # 미발행 빌드(release_seq 0) = 놓을 자산이 없다(보관소 행 없음) — 다시 받지 않는다
    return [bool]$j.n7_installer
}
function Test-CysRollbackAssetsPresent([string]$Dir) {
    # 2판(교차 검토 7·이종 검토 2) · 3판(2차 검토 N10): 깔린 판의 롤백 자산이 쓸 만한가 = **cys 의 판정**(check::installer_assets_ok 재검증 · 러너 N7 과 같은 값)을 쓴다 —
    #   없으면 [5/10] 이 같은 판이어도 핀 설치기를 받아 두고 [6/10] 건너뜀 갈래가 Save-CysRollbackAssets 를 다시 부른다(러너 보관소 받기 = U2 후속 · master#c72a59df).
    #   판정할 cys 가 없거나 그 칸이 없는 옛 판(1.1.7 이하 = 자동 갱신 없음) = 참(챙길 것이 없다) · 시한 20초
    $cli = Join-Path $Dir 'cys.exe'
    if (-not (Test-Path -LiteralPath $cli)) { return $true }
    $w = Get-CysAssetsWord ([string](Invoke-CysCapped $cli 'self-update --journal-state --assets --json' 20000))   # 4판 m3: 재검증은 --assets 를 줄 때만
    Write-Log ('rollback assets: n7_installer=' + $w)
    return ($w -ne $false)
}
function Receive-CysSetupForAssets([string]$Dst) {
    # 3판(2차 검토 N2): 같은 판 + 롤백 자산 없음 = 설치기만 받는 갈래 — 한 번만 해 보고, 못 받으면(404·410·망) 기록·화면 1줄 뒤 설치는 이어 간다
    #   (설계 결정 4 「못 챙기면 설치 계속」 · J-DL 막힘·연결 기다림 0) · 0 = 언제나 계속
    if ($Mode -eq 'dry') { Say "[5/10] (dry-run) 되돌림 파일용 설치 파일을 받을 것입니다. 받을 곳 = $CysDownloadUrl"; return 0 }
    $tmp = $Dst + '.u5part'
    try {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Dst) | Out-Null
        if ((Test-Path -LiteralPath $Dst) -and ((Get-CysFileSha256 $Dst) -eq $CysWinSha256)) { return 0 }
        $pp = $ProgressPreference; $ProgressPreference = 'SilentlyContinue'
        try { Invoke-WebRequest -Uri $CysDownloadUrl -OutFile $tmp -UseBasicParsing -TimeoutSec $CysAssetsDlTimeoutSec -ErrorAction Stop } finally { $ProgressPreference = $pp }   # 4판 M1: 상한 = 본 받기와 같게(기본 무한 금지)
        if (((Get-Item -LiteralPath $tmp).Length -ne $CysWinBytes) -or ((Get-CysFileSha256 $tmp) -ne $CysWinSha256)) { throw '크기·지문 불일치' }
        Move-Item -LiteralPath $tmp -Destination $Dst -Force
        [void](Clear-WebMark $Dst 'cys setup')
        Say '[5/10] 받았습니다 (되돌림 파일용 · 크기·지문 확인).'
    } catch {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        Say '[5/10] 자동 갱신을 위한 준비 파일을 이번에는 받지 못했습니다 — 설치는 계속됩니다(이 설치 한 줄을 다시 실행하시면 다시 받아 봅니다).'
        Write-Log ('rollback assets: 설치기 받기 실패 — 자동 갱신 hold(N7) · [6/10] 건너뜀으로 계속(3판 N2 · 4판 M1·m1) · ' + $_.Exception.Message)
        Send-Progress '5/10' 'info' $null 'rollback-assets:dl-fail' $null
    }
    return 0
}
function Save-CysRollbackAssets([string]$Dir, [string]$Setup) {
    # 방금 깐 설치기를 자동 갱신의 롤백 자산으로 보존(N7) — cys.exe 가 받고·검증하고·놓는다 · 돌려주는 것 = ok · skip · fail-<rc>
    #   ⚠설치는 이미 끝났다 — 못 챙겨도 지금 쓰는 데는 지장이 없다. 대신 조용히 넘어가지 않고 한 줄로 말한다(자동 갱신이 이 기계에서 멈춰 서는 까닭이 된다).
    $cli = Join-Path $Dir 'cys.exe'
    if (-not (Test-Path -LiteralPath $cli) -or -not (Test-Path -LiteralPath $Setup)) { Write-Log 'rollback assets: cys.exe 또는 설치기 없음 — 건너뜀'; return 'skip' }
    $out = ''; $rc = -1
    try { $out = (& $cli self-update --preserve-installer --setup $Setup --json 2>&1) -join ' '; $rc = $LASTEXITCODE } catch { $out = $_.Exception.Message }
    Write-Log ('rollback assets: rc=' + $rc + ' ' + $out)
    if ($rc -eq 0) { return 'ok' }
    if ($out -match 'unrecognized|unexpected argument') { return 'skip' }   # 옛 판(1.1.7 이하)은 이 입구가 없다 — 그 판엔 자동 갱신도 없다
    Say '     자비스가 나중에 새 판으로 바꿀 때 쓸 되돌림 파일을 이번에는 챙기지 못했습니다. 지금 쓰시는 데는 지장이 없습니다.'
    Say '     그 파일이 없는 동안 자비스의 자동 새 판 바꾸기는 멈춰 있습니다 — 이 설치 한 줄을 나중에 다시 실행하시면 다시 챙겨 봅니다.'   # 3판: 「챙긴다」 약속 삭제 · 4판(m8): 개발 일정 약속 괄호 삭제(공개 문구 규칙)
    Write-Log ('rollback assets: 못 챙김 rc=' + $rc + ' — 자동 갱신 hold(N7 설치판 자산 없음) · 설치 링크 재실행 = 다시 챙김(2판 교차 검토 7 · master#c72a59df ⓑ)')
    Send-Progress '6/10' 'info' $null ('rollback-assets:fail rc=' + $rc) $null
    return ('fail-' + $rc)
}

# 시험이 이 파일을 「함수 묶음」으로만 읽는 문(맥판 JARVIS_LIB_ONLY 과 같은 자리·같은 까닭).
#   연결 원인 판별처럼 **부르지 않으면 잴 수 없는 것**을 러너에서 재려면 이 문이 필요하다.
#   ⚠사람이 쓰는 길이 아니다 — 설치기는 이 변수 없이 돈다(없으면 이 줄은 아무 일도 하지 않는다).
if ($env:JARVIS_LIB_ONLY -eq '1') { return }

# ── 본문 ──────────────────────────────────────────────────────────
try {
    # 🔴자리 만들기를 **끝맺음 보증 안쪽**으로 옮겼다(검토 지적 채택 2026-09-09).
    #   앞 판은 이 실패가 try 밖이라, 가장 도움이 필요한 순간에 「다음에 할 일」이 한 줄도 없이 창이 닫혔다.
    #   ⚠까닭을 「권한」 하나로 단정하지 않는다 — 공간이 꽉 찼거나 백신이 막아도 여기서 실패한다.
    # ── 🔴🔴작업 폴더는 **이름을 못 박고, 우리가 만든 자리에만 표식을 놓는다** (3차 검토 N3 · 관리자 결정) ──
    #   앞 판은 `$env:JARVIS_HOME` 값이 무엇이든 `-Force` 로 만들고 **이미 있던 남의 폴더에도 표식을 써 줬다.**
    #   ⇒ 제거기의 「우리 폴더인가」 관문이 그 표식을 소유 증거로 받아 **남의 폴더를 통째로 지웠다**
    #     (`D:\valuable\project` 로 한 번 설치하면 그 다음 지우기가 그 폴더를 재귀 삭제한다).
    #   ★설치기가 표식을 헤프게 놓으면 제거기의 관문은 **관문이 아니다.**
    #   ⇒ 두 관문을 **만들기보다 먼저** 통과해야 한다: ⑴이름이 정확히 install-jarvis ⑵이미 있으면
    #     우리 표식이 있거나 비어 있을 때만 채택. 표식을 못 쓰면 **거기서 멈춘다**(맥판과 같다).
    if ((Split-Path $JarvisHome -Leaf) -ne $JarvisHomeBaseName) {
        Write-Host ("작업 폴더로 쓸 수 없는 자리입니다: " + $JarvisHome)
        Write-Host ("     까닭: 폴더 이름이 「" + $JarvisHomeBaseName + "」 이 아닙니다")
        Write-Host ("     진단 코드: J-HOME-01 — 이 도구가 만들고 지우는 폴더의 이름은 「" + $JarvisHomeBaseName + "」 하나입니다")
        $script:JCode = 'J-HOME-01'
        $script:NextStep = ("JARVIS_HOME 을 지정하지 않으신 채로 다시 실행하시면 기본 자리(" + (Join-Path $env:USERPROFILE $JarvisHomeBaseName) + ")를 씁니다. 그 자리를 꼭 쓰시려면 이름이 " + $JarvisHomeBaseName + " 이고 아직 만들지 않은 폴더 자리를 지정해 주십시오. 이미 있는 폴더는 이 도구가 놓은 표식이 있을 때만 씁니다.")
        $script:ShowRerun = $true
        exit 3
    }
    $jarvisHomeCreated = $false
    $ownerMarkOk = Test-JarvisOwnerMark
    if (Test-JarvisHomePresent) {
        if (Test-JarvisHomeIsLink) {
            Deny-JarvisHome '그 자리는 다른 곳을 가리키는 이음줄입니다(우리가 만드는 작업 폴더는 이음줄이 아닙니다)' 'JARVIS_HOME 을 지정하지 않으신 채로 다시 실행하시면 기본 자리를 씁니다.'
        }
        if (-not (Test-Path -LiteralPath $JarvisHome -PathType Container)) {
            Deny-JarvisHome '그 자리에 폴더가 아닌 것이 이미 있습니다' '그 자리의 파일을 옮기시거나, JARVIS_HOME 을 지정하지 않으신 채로 다시 실행해 주십시오.'
        }
        # 🔴🔴**「비어 있으면 채택」을 걷어냈다**(4차 검토 BLOCK N3 확정 2026-09-10 · 맥판과 같다).
        #   ⑴결정은 「자기가 만든 폴더에만 표식」이었는데 **남이 만들어 둔 빈 폴더**도 채택해 표식을 써 줬다.
        #   ⑵`Get-ChildItem` 이 **권한 오류**를 내면 빈 목록으로 읽었다 — 「목록은 못 읽지만 파일은 만들 수
        #     있는」 폴더(남의 파일이 가득한 자리)에 표식을 써 준다.
        #   ⇒ **세지 않는다.** 표식이 없는 기존 폴더는 내용과 무관하게 거부한다(셀 필요가 없으면 틀릴 자리도 없다).
        if (-not $ownerMarkOk) {
            # 구판 지문이면 사람에게 한 번 물어 지울 수 있다(⛔자동 삭제 없음 · 아니면 종전대로 거부).
            if (Invoke-OldHomeCleanup) {
                if (-not (New-JarvisHomeNow)) { Deny-CannotMakeHome }
                $jarvisHomeCreated = $true
            } else {
                Deny-JarvisHome '그 폴더는 이미 있는데 우리 표식이 없습니다(우리가 만든 자리가 아닙니다 — 지울 때 통째로 지우는 자리이므로 채택하지 않습니다)' ('그 폴더를 지우거나 옮기신 뒤 다시 해 주십시오 — 설치 도우미는 자기가 새로 만든 폴더만 씁니다. JARVIS_HOME 을 지정하지 않으신 채로 다시 실행하시면 기본 자리(' + (Join-Path $env:USERPROFILE $JarvisHomeBaseName) + ')를 씁니다.')
            }
        }
    } else {
        # 🔴🔴**보고 나서 만드는 사이에 남이 그 자리를 만들 수 있다**(맥판과 같은 자리를 같은 방식으로 고쳤다).
        #   만들기가 실패했는데 그 자리가 **생겨 있으면** 그것은 권한 문제가 아니라 **경합**이다.
        #   앞 판은 그 경우도 「자리를 만들지 못했습니다(J-PERM-01)」로 말해 사람을 엉뚱한 데로 보냈다.
        if (New-JarvisHomeNow) {
            $jarvisHomeCreated = $true
        } elseif (Test-JarvisHomePresent) {
            # 경합 — 우리가 만든 자리가 아니다. 기존 폴더와 **같은 잣대**로 다시 잰다(표식도 다시 읽는다).
            $ownerMarkOk = Test-JarvisOwnerMark
            if (Test-JarvisHomeIsLink) {
                Deny-JarvisHome '그 자리는 다른 곳을 가리키는 이음줄입니다(우리가 만드는 작업 폴더는 이음줄이 아닙니다)' 'JARVIS_HOME 을 지정하지 않으신 채로 다시 실행하시면 기본 자리를 씁니다.'
            }
            if (-not (Test-Path -LiteralPath $JarvisHome -PathType Container)) {
                Deny-JarvisHome '그 자리에 폴더가 아닌 것이 이미 있습니다' '그 자리의 파일을 옮기시거나, JARVIS_HOME 을 지정하지 않으신 채로 다시 실행해 주십시오.'
            }
            if (-not $ownerMarkOk) {
                if (Invoke-OldHomeCleanup) {
                    if (-not (New-JarvisHomeNow)) { Deny-CannotMakeHome }
                    $jarvisHomeCreated = $true
                } else {
                    Deny-JarvisHome '그 폴더는 이미 있는데 우리 표식이 없습니다(우리가 만든 자리가 아닙니다 — 지울 때 통째로 지우는 자리이므로 채택하지 않습니다)' ('그 폴더를 지우거나 옮기신 뒤 다시 해 주십시오 — 설치 도우미는 자기가 새로 만든 폴더만 씁니다.')
                }
            }
        } else {
            Deny-CannotMakeHome
        }
    }
    if (-not $ownerMarkOk) {
        try { Write-TextNoBom $JarvisOwnerFile ($JarvisOwnerMark + "`r`n") } catch {
            Write-Host ("작업 폴더 표식을 쓰지 못했습니다: " + (Redact $JarvisOwnerFile))
            Write-Host '     진단 코드: J-PERM-01 — 파일이나 폴더를 쓸 권한이 없습니다(공간 부족·백신 차단도 같은 모양입니다)'
            $script:JCode = 'J-PERM-01'
            $script:NextStep = '저장 공간과 백신 알림을 확인하신 뒤 다시 실행해 주십시오. (표식 없이 계속하면 다음 실행이 이 폴더를 「남의 것」으로 읽습니다.)'
            if ($jarvisHomeCreated) { Remove-Item -LiteralPath $JarvisHome -Force -ErrorAction SilentlyContinue }
            exit 3
        }
    }

    if ($Mode -eq 'full') {
        [void](Get-InstallId)   # 이 실행의 설치 번호를 자리에 만들어 둔다(기기·재시도 사슬)
        # 설치 창의 글자를 통째로 파일에 담는다 — 막혔을 때 그 파일을 진단 자료로 붙인다(계약 3절 ②).
        try { Start-Transcript -LiteralPath $TranscriptFile -Force -ErrorAction Stop | Out-Null; $script:TranscriptOn = $true } catch { }
    }
    Disable-ConsoleQuickEdit   # 창 클릭 → 「선택」 모드 → 출력 정지(설치 멈춤)를 막는다 · 끝맺음 뒤 되돌린다(함수 머리 주석)
    # 머리글 앞머리 「=== 자비스 설치 도우미 」 는 지난 실행 읽기(Show-PrevRunNote)의 경계 표지다 — 앞머리는 바꾸지 않는다.
    Say "=== 자비스 설치 도우미 — $CysDisplayName $CysVersion · 설치 도우미 $InstallerVersion (모드: $Mode) ==="
    Show-PrevRunNote
    # (installer-0326 C1) 방금 끝난 설치 위의 재실행 = 할 일이 없다 — 아무것도 살피지·보내지 않고 끝낸다(카드 0 · 사람 손 0).
    #   ⚠[1/10] 고지($ProgressNotice) 전이라 진행 기록도 보내지 않는다(고지 없이 보내지 않는다) — 기록 파일 한 줄이 흔적의 전부다.
    #   ⚠재설치 길(JARVIS_ENTRY=reinstall)은 빼고 잰다 — 지우기가 신뢰 칸 정리 실패로 작업 폴더를 일부러 남긴 경우(reset-clean W-JARVISHOME)
    #     표지도 함께 남는다. 그때 10분 안의 재설치를 「이미 끝나 있습니다」로 삼키면 사람이 고르신 재설치가 아무 일도 안 한다.
    if (($Mode -eq 'full') -and ($env:JARVIS_ENTRY -ne 'reinstall')) {
        $doneWhy = Test-RecentInstallDone ([datetimeoffset]::Now)
        if ($doneWhy) {
            Write-Log ('rerun after done: nothing to do (' + $doneWhy + ')')
            Say '설치가 이미 끝나 있습니다. 새로 하실 일은 없습니다.'
            $script:NextStep = '없습니다 — 이 창은 닫으셔도 됩니다. 자비스 창에서 이어서 하시면 됩니다.'
            $script:ShowRerun = $false
            exit 0
        }
    }
    Say '[1/10] 이 컴퓨터를 살펴봅니다.'
    Say ('     ' + $RemoteHelpNotice)
    Say ('     ' + $ProgressNotice)   # 첫 화면 고지 = 서버 정본 문안(계약 2절 · 정본 1곳)
    $script:NoticeShown = $true   # 0.3.36: 전송 문은 고지 줄을 다 찍은 뒤에 연다(맥 NOTICE_SHOWN 짝 · 앞 판은 창 글자·그림 고지 전에 열렸다)
    $rc = Enter-CysTxn; if ($rc -ne 0) { exit $rc }   # 1.1.8 U5 — 자동 갱신 잠금 참가(못 잡으면 문구 한 줄로 끝 · 위 「자동 갱신 잠금」 절)
    Send-Progress '1/10' 'start' $null $null $null
    Update-StepBaselines   # ⓕ① v0.3.20 — 단계 소요 기준선을 서버에서 한 번 받는다(못 받으면 그 축은 잠든다 · 기록 1줄)
    Invoke-DetectStage1
    Invoke-DetectStage2
    Write-Report
    Show-OldCysNote
    Send-Progress '1/10' 'end' $null $null $null
    Send-Progress '1/10' 'info' $null $null (Get-InstallEnv)   # 환경 전체(계약 3절 · [1/10] 뒤 info)

    if ($Mode -eq 'detect') {
        Say '감지만 하고 끝냅니다.'
        # 끝맺음 한 줄은 그 끝에 맞아야 한다 — 「살펴보기만 한 끝」에 「이어서 갑니다」는 맞지 않는다.
        Set-NextStepRerun '실제로 설치하시려면 -DetectOnly 없이 아래 「다시 하시는 법」대로 다시 실행해 주십시오.'
        exit 0
    }

    Send-Progress '2/10' 'start' $null $null $null
    $rc = Step-InstallClaude; Send-Progress '2/10' 'end' $null ('rc=' + $rc) $null; if ($rc -ne 0) { exit $rc }
    Send-Progress '3/10' 'start' $null $null $null
    # 🔴(installer-speed-pin-0320 ⓔ' · 샌드박스 실기 2026-09-16 적색) 빠른 편집이 꺼져 있으면 마우스로 글을 긁을 수 없다 —
    #   브라우저가 저절로 안 열리는 기계에서 사람이 로그인 주소를 복사하지 못했다. ⇒ 로그인 대기 구간에서만 원래 값으로 켜 두고, 끝나면 다시 끈다.
    #   (실패로 끝나 exit 하면 본문 finally 가 되돌린다 — 켜진 채로 남는 쪽이다.)
    # RM-ANCHOR: login-stop — 공개 재설치 검증 흐름(reinstall-matrix)이 이 줄 바로 뒤에 [3/10] 앞 멈춤(Step-Login 다시 정의)을 끼운다 · 빠른 편집 줄과 로그인 줄 사이에 두지 않는다(awaken 축 = 두 줄이 붙어 있어야 한다) · 옮기거나 지우지 마라(checks [RM 표식])
    Restore-ConsoleQuickEdit   # [3/10] 로그인 대기 — 빠른 편집 켜짐(주소를 긁을 수 있게)
    Step-Login; $rc = $script:LoginRc; if ($rc -ne 0) { exit $rc }   # 반환값을 받지 않는다(Step-Login 머리 주석 · v0.3.17)
    Disable-ConsoleQuickEdit   # [3/10] 로그인이 끝났다 — 다시 끈다(창 클릭 멈춤 방지)
    # 승계 쓸기 결과를 함께 싣는다 — 「어느 자리를 물었고 각각 뭐라 답했나」가 다음 실기에서 원인을 확정한다(0.3.28).
    Send-Progress '3/10' 'end' $null ('rc=' + $script:LoginRc + $(if ($script:LoginSweep) { ' sweep=' + $script:LoginSweep } else { '' })) $null

    $Rows.Clear()
    Invoke-DetectStage1
    Invoke-DetectStage2
    Write-Report        # 기동 직전 값으로 보고를 갱신한다

    Send-Progress '4/10' 'start' $null $null $null
    $rc = Step-Prepare; Send-Progress '4/10' 'end' $null ('rc=' + $rc) $null; if ($rc -ne 0) { exit $rc }

    # 🔴[5/10]~[8/10] 이 막히면 **자비스를 깨우지 않고 여기서 끝낸다**(dbg-D5 F3 윈 짝 · 운영자 확정 2026-09-23 20:00 결정 A).
    #   앞 판은 막힌 단을 적어 두고 이 창에서 자비스를 깨웠다 — 맥판 F3 와 같은 병이다: 이미 깔린 옛 cys 가 있으면
    #   사람은 막힌 설치 뒤에 옛 판으로 깨어난 자비스를 새 판으로 믿는다(거짓 초록).
    #   ⇒ 막히면 「설치가 끝나지 않았습니다 · 진단 코드」 한 줄로 끝내고, 진단 코드가 있으니 끝맺음의 원격 해결이 이어서 돕는다.
    #   맥판 정본 = bootstrap.sh 본문의 `if [ -n "$BLOCKED_STEP" ]` 블록.
    foreach ($st in @(
        @{ Name = 'cysr 설치 파일 받기'; Step = '5/10'; Fn = { Step-DownloadCys } },
        @{ Name = 'cysr 설치';           Step = '6/10'; Fn = { Step-InstallCys } },
        @{ Name = 'cysr 확인';           Step = '7/10'; Fn = { Step-VerifyCys } },
        @{ Name = '계정 준비';          Step = '8/10'; Fn = { Step-PrepareAccount } })) {
        Send-Progress $st.Step 'start' $null $null $null
        $stepSw = [System.Diagnostics.Stopwatch]::StartNew()
        # 함수가 화면 말고 출력 스트림에 무언가를 흘리면 반환값이 배열이 된다(이 파일 위쪽의 같은 함정).
        # 그러면 성공한 단계도 막힌 것으로 읽힌다 ⇒ 마지막 값 하나만 종료 코드로 본다.
        $rc = @(& $st.Fn)[-1]
        $stepSec = [double]$stepSw.Elapsed.TotalSeconds
        Send-Progress $st.Step 'end' ([int]$stepSec) ('rc=' + $rc) $null
        # ⓕ① v0.3.20 — 기준선(서버가 준 중앙값)의 2배를 넘으면 찍는다. ★표에 그 칸이 없으면 **아무 일도 하지 않는다**.
        if (Test-StepSlow $st.Step $stepSec) { Send-CaptureEvidence 'slow' ($st.Step + ' ' + [int]$stepSec + 's > 2x ' + [int]$script:StepBaselineSec[$st.Step] + 's') }
        Invoke-CaptureRequested   # ⓕ④ v0.3.20 — 진행 답으로 받아 둔 촬영 요청을 여기서 처리한다(1회성 · 안 오면 아무 일도 안 한다)
        # ⓕ② v0.3.20 — 비치명 rc(여기서 안 멈추는 값)도 징후다. 멈추는 rc 는 아래 BlockedStep 이 받고 실패 증거가 따로 간다.
        if ($rc -ne 0) {
            $script:BlockedStep = $st.Name
            # 0.3.35(dbg-D5 F10 ①): 코드 없이 막힌 단계는 「end rc=N」 한 건뿐이었다 — 사유 칸이 빈 실패를 운영이 셀 수 있게 실패 이벤트(J-UNK-00)를 보낸다.
            if (-not $script:JCode) { Write-Log ('blocked without jcode at ' + $st.Step + ' rc=' + $rc + ' → progress fail J-UNK-00'); Send-Progress $st.Step 'fail' $null 'J-UNK-00' $null }
            break
        }
    }
    if ($script:BlockedStep) {
        # 진단 코드 없이 막힌 갈래도 있다 — 코드가 없으면 원격 해결도 안 돈다. 모르는 원인은 모른다고 적는다(J-UNK-00).
        #   ⚠실패 이벤트는 위 루프가 이미 보냈다(F10 ①) — Write-JCode 를 부르면 두 번 나가므로 화면·기록·증거만 맞춘다(맥판 jcode 와 같은 세 자리).
        if (-not $script:JCode) {
            $script:JCode = 'J-UNK-00'
            $blockedWhy = '「' + $script:BlockedStep + '」 단계에서 멈췄습니다'
            Say ('     진단 코드: J-UNK-00 — ' + $blockedWhy)
            Say ('     이 코드로 찾아보실 수 있습니다: ' + $HelpCodeUrl + 'J-UNK-00')
            Write-Log ('jcode J-UNK-00 ' + $blockedWhy)
            Send-EvidenceOnce 'fail'
        }
        Say ''
        Say ('설치가 끝나지 않았습니다 — 「' + $script:BlockedStep + '」 단계에서 멈췄습니다 (진단 코드 ' + $script:JCode + ').')
        if (-not $script:NextStep) { Set-NextStepRerun '아래 「다시 하시는 법」대로 다시 실행해 주십시오. 끝난 단계는 건너뛰고 막힌 자리부터 이어서 갑니다.' }
        Send-Progress $st.Step 'info' $null ('blocked:no-wake ' + $script:JCode) $null
        exit $rc   # 본문 finally 가 끝맺음(Write-ClosingNote · 원격 해결)을 그대로 돈다 — [2/10]~[4/10] 의 exit 와 같은 길
    }

    $Rows.Clear()
    Invoke-DetectStage1
    Invoke-DetectStage2
    Write-Report

    Send-Progress '9/10' 'start' $null $null $null
    # 여기는 마지막 문장이라 반환값이 호출부로 갈 곳도 없다 — 그대로 호스트로 흘려보낸다.
    Step-Wake

} finally {
    # 어느 경로로 끝나도 이 블록을 지난다 — 맥판의 EXIT 트랩과 같은 보증이다.
    try { Unlock-CysTxn } catch { }   # 1.1.8 U5 — 자동 갱신 잠금은 끝맺음(원격 해결 대기) 전에 놓는다
    try { Write-ClosingNote } finally { Restore-ConsoleQuickEdit }   # 끝맺음(원격 해결 대기 포함)이 끝난 뒤 빠른 편집을 되돌린다
}
