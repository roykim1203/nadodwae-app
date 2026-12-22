# flutter test를 Chrome으로 돌리는 스크립트 (Windows용)
#
# 왜 필요한가
#  1. Windows 스마트 앱 컨트롤이 서명 없는 flutter_tester.exe를 막아 `flutter test`가 시작되지 않는다.
#  2. `flutter test --platform chrome`은 Windows에서 canvaskit 파일을 404로 돌려줘 멈춘다
#     (테스트 서버가 역슬래시 경로를 'canvaskit/'로 시작하는지 검사하기 때문).
# 어떻게 돌리나
#  프로젝트를 임시 폴더에 복사하고, 복사본의 test/ 아래에만 canvaskit을 넣어 Chrome으로 테스트한다.
#  저장소 · Flutter SDK · 보안 설정은 바꾸지 않는다. 끝나면 임시 폴더를 지운다.
#
# 실행(저장소 폴더에서): pwsh -File tool/test_chrome.ps1
#   Windows 기본 PowerShell 5.1은 실행 정책이 스크립트를 막을 수 있어 PowerShell 7(pwsh)로 돌린다.
# 종료 코드: 0 = 모두 통과, 그 밖 = 실패 (124 = 시간 초과)

param([int]$TimeoutSec = 300)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$work = Join-Path ([IO.Path]::GetTempPath()) ('nadodwae_chrome_test_' + [guid]::NewGuid().ToString('N'))
$code = 1

# 테스트에 필요 없는 폴더와 비밀값(.env)은 복사하지 않는다
$skip = '.git', '.github', '.dart_tool', '.idea', '.vscode', 'build', 'android', 'ios', 'macos', 'windows', 'linux', 'server', 'docs', 'guide', 'tool'

try {
    $flutter = (Get-Command flutter -CommandType Application | Select-Object -First 1).Source
    $canvasKit = Join-Path (Split-Path (Split-Path $flutter)) 'bin\cache\flutter_web_sdk\canvaskit'
    if (-not (Test-Path $canvasKit)) {
        throw "canvaskit 폴더가 없습니다: $canvasKit`n먼저 flutter build web을 한 번 실행해 주세요."
    }

    New-Item -ItemType Directory $work | Out-Null
    Get-ChildItem $root -Force |
        Where-Object { $_.Name -notin $skip -and $_.Name -notlike '.env*' } |
        Copy-Item -Destination $work -Recurse
    Copy-Item $canvasKit (Join-Path $work 'test\canvaskit') -Recurse

    # 저장소의 pubspec.lock과 똑같은 패키지로만 테스트한다
    Push-Location $work
    try { & $flutter pub get --enforce-lockfile | Out-Null; $pub = $LASTEXITCODE } finally { Pop-Location }
    if ($pub -ne 0) { throw '패키지 준비 실패: 저장소에서 flutter pub get을 먼저 실행해 주세요.' }

    # 페이지가 멈추면 끝나지 않으므로 시간 제한을 둔다
    $p = Start-Process cmd.exe -ArgumentList '/c', 'flutter test --platform chrome --reporter expanded' -WorkingDirectory $work -NoNewWindow -PassThru
    $null = $p.Handle   # 이 줄이 없으면 ExitCode가 비어 있을 수 있다
    if ($p.WaitForExit($TimeoutSec * 1000)) {
        $code = $p.ExitCode
    }
    else {
        # 이 스크립트가 띄운 프로세스와 그 자식(Chrome)만 끝낸다
        taskkill.exe /PID $p.Id /T /F | Out-Null
        $code = 124
    }
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
}
finally {
    # Chrome이 파일을 늦게 놓을 수 있어 몇 번 다시 시도한다
    for ($i = 0; $i -lt 5 -and (Test-Path $work); $i++) {
        Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path $work) { Start-Sleep -Milliseconds 500 }
    }
    if (Test-Path $work) { Write-Host "임시 폴더를 지우지 못했습니다: $work" -ForegroundColor Yellow }
}

switch ($code) {
    0 { Write-Host 'Chrome 테스트: 모두 통과' -ForegroundColor Green }
    124 { Write-Host "Chrome 테스트: ${TimeoutSec}초 안에 끝나지 않아 중단" -ForegroundColor Red }
    default { Write-Host "Chrome 테스트: 실패 (종료 코드 $code)" -ForegroundColor Red }
}
exit $code
