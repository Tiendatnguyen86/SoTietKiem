@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "REPO_URL=https://github.com/Tiendatnguyen86/SoTietKiem.git"
set "ACTIONS_URL=https://github.com/Tiendatnguyen86/SoTietKiem/actions"

where git >nul 2>nul
if errorlevel 1 (
    echo [LOI] Khong tim thay git trong PATH. Hay cai Git for Windows truoc.
    pause
    exit /b 1
)

if not exist ".git" (
    git init -b main
    git remote add origin "%REPO_URL%"
) else (
    git remote get-url origin >nul 2>nul
    if errorlevel 1 (
        git remote add origin "%REPO_URL%"
    ) else (
        git remote set-url origin "%REPO_URL%"
    )
)

git branch -M main

set "COMMIT_MSG="
set /p "COMMIT_MSG=Nhap ghi chu commit (Enter de dung mac dinh): "
if "%COMMIT_MSG%"=="" set "COMMIT_MSG=chore: update SoTietKiem and trigger iOS IPA build"

echo.
echo [1/3] Dang dong bo lich su voi GitHub...
git fetch origin main >nul 2>nul

echo [2/3] Dang kiem tra va tao commit...
git add -A
git diff --cached --quiet
if errorlevel 1 (
    git commit -m "%COMMIT_MSG%"
    if errorlevel 1 (
        echo [LOI] Khong the tao commit. Kiem tra git config user.name va user.email.
        pause
        exit /b 1
    )
) else (
    echo Khong co thay doi moi can commit. Thu day commit hien tai len GitHub...
)

echo [3/3] Dang day code len GitHub (%REPO_URL%)...
git push -u origin main
if errorlevel 1 (
    echo.
    echo [CAN XAC THUC] Git push that bai.
    echo Neu day la lan dau dung git tren may nay, hay dang nhap GitHub qua Git Credential Manager roi chay lai file nay.
    echo Neu GitHub da co commit moi hon, hay chay: git pull --rebase origin main
    pause
    exit /b 1
)

echo.
echo Thanh cong! Dang mo GitHub Actions de theo doi qua trinh build IPA...
start "" "%ACTIONS_URL%"
pause
