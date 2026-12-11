# deploy.ps1 — 작업 폴더의 변경을 커밋하고 배포 저장소로 올린다.
#
#   .\deploy.ps1                     커밋 메시지 자동
#   .\deploy.ps1 "메시지"            메시지 지정
#
# Cowork 작업 환경에서는 GitHub 푸시가 정책으로 막혀 있어, 이 마지막 단계만 직접 실행한다.

param([string]$Message = "")

$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot

# 한글이 깨지지 않도록 콘솔을 UTF-8 로
try { chcp 65001 > $null } catch {}
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$OutputEncoding = [Text.Encoding]::UTF8

$remote = "https://github.com/nane9141-prog/conexus-dfdwqqdf.git"
$limitMB = 95        # GitHub 한도 100MB — 여유를 둔다

# 1. 중단된 git 이 남긴 잠금 파일 정리
foreach ($lock in @(".git\index.lock", ".git\HEAD.lock")) {
  if (Test-Path $lock) {
    Remove-Item $lock -Force
    Write-Host "잠금 파일 정리: $lock" -ForegroundColor DarkYellow
  }
}

# 2. 큰 파일이 섞여 들어가지 않게 미리 막는다
$big = Get-ChildItem -Recurse -File -ErrorAction SilentlyContinue |
  Where-Object { $_.FullName -notlike "*\.git\*" -and $_.Length -gt ($limitMB * 1MB) }
foreach ($f in $big) {
  $rel = $f.FullName.Substring($PSScriptRoot.Length + 1).Replace("\", "/")
  $tracked = git ls-files --error-unmatch -- $rel 2>$null
  if (-not $tracked) {
    git check-ignore -q -- $rel 2>$null
    $ignored = ($LASTEXITCODE -eq 0)
    if (-not $ignored) {
      Add-Content -Path ".gitignore" -Value $rel -Encoding UTF8
      Write-Host ("한도 초과로 .gitignore 에 추가: {0} ({1:N0} MB)" -f $rel, ($f.Length / 1MB)) -ForegroundColor DarkYellow
    }
  }
}

# 3. 커밋
git add -A

git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
  Write-Host "커밋할 변경이 없습니다." -ForegroundColor DarkGray
} else {
  if ([string]::IsNullOrWhiteSpace($Message)) {
    $Message = "데모 업데이트 " + (Get-Date -Format "yyyy-MM-dd HH:mm")
  }
  # 메시지를 UTF-8 파일로 넘겨야 한글이 깨지지 않는다.
  # $env:TEMP 가 비어 있는 환경이 있어 저장소 안의 .git 폴더를 쓴다.
  $tmp = Join-Path $PSScriptRoot ".git\CX_COMMIT_MSG.txt"
  [IO.File]::WriteAllText($tmp, $Message, (New-Object Text.UTF8Encoding $false))
  git commit -F $tmp
  $committed = ($LASTEXITCODE -eq 0)
  Remove-Item $tmp -Force -ErrorAction SilentlyContinue
  if ($committed) {
    Write-Host "커밋 완료: $Message" -ForegroundColor Green
  } else {
    Write-Host "커밋 실패 — 위 메시지를 확인해 주세요." -ForegroundColor Red
    exit 1
  }
}

# 4. 푸시
Write-Host "푸시 중..." -ForegroundColor Cyan
git push $remote HEAD:main

if ($LASTEXITCODE -eq 0) {
  Write-Host ""
  Write-Host "배포 완료. 1~2분 뒤 반영됩니다." -ForegroundColor Green
  Write-Host "  https://nane9141-prog.github.io/conexus-dfdwqqdf/" -ForegroundColor Gray
} else {
  Write-Host ""
  Write-Host "푸시 실패 — 위 메시지를 확인해 주세요." -ForegroundColor Red
}
