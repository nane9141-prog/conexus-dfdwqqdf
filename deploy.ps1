# deploy.ps1 — 작업 폴더의 변경을 커밋하고 배포 저장소로 올린다.
#
#   .\deploy.ps1                     커밋 메시지 자동
#   .\deploy.ps1 "메시지"            메시지 지정
#
# Cowork 작업 환경에서는 GitHub 푸시가 정책으로 막혀 있어, 이 마지막 단계만 직접 실행한다.

param([string]$Message = "")

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$remote = "https://github.com/nane9141-prog/conexus-dfdwqqdf.git"

# 중단된 git 이 남긴 잠금 파일 정리
foreach ($lock in @(".git\index.lock", ".git\HEAD.lock")) {
  if (Test-Path $lock) {
    Remove-Item $lock -Force
    Write-Host "잠금 파일 정리: $lock" -ForegroundColor DarkYellow
  }
}

git add -A

# 올릴 것이 없으면 커밋을 건너뛴다
git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
  Write-Host "커밋할 변경이 없습니다." -ForegroundColor DarkGray
} else {
  if ([string]::IsNullOrWhiteSpace($Message)) {
    $Message = "데모 업데이트 " + (Get-Date -Format "yyyy-MM-dd HH:mm")
  }
  git commit -m $Message
  Write-Host "커밋 완료: $Message" -ForegroundColor Green
}

Write-Host "푸시 중..." -ForegroundColor Cyan
git push $remote HEAD:main

if ($LASTEXITCODE -eq 0) {
  Write-Host ""
  Write-Host "배포 완료. 1~2분 뒤 반영됩니다." -ForegroundColor Green
  Write-Host "  https://nane9141-prog.github.io/conexus-dfdwqqdf/" -ForegroundColor Gray
} else {
  Write-Host "푸시 실패 — 위 메시지를 확인해 주세요." -ForegroundColor Red
}
