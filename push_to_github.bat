@echo off
echo ========================================================
echo   Al-Quran App - Push to GitHub & Auto Release Helper
echo ========================================================
echo.

where git >nul 2>&1
if errorlevel 1 (
    echo ERROR: Git install kora nei! https://git-scm.com theke Git install korun.
    pause
    exit /b
)

if not exist ".git" (
    echo Initializing Git repository...
    git init -b main
    git remote add origin https://github.com/jahedhasanwww-cell/Al-quran-app.git
) else (
    git remote set-url origin https://github.com/jahedhasanwww-cell/Al-quran-app.git >nul 2>&1
)

set /p MSG="Commit message likhun (Enter dile default 'Update Al-Quran App'): "
if "%MSG%"=="" set "MSG=Update Al-Quran App"

echo.
echo [1/3] Adding files...
git add .

echo [2/3] Committing changes...
git commit -m "%MSG%"

echo [3/3] Pushing to GitHub (main branch)...
git push -u origin main --force

echo.
set /p RTAG="Auto APK Release er jonno version tag push korben? (e.g. 2.8.0, na chaile Enter): "
if not "%RTAG%"=="" (
    git tag -f %RTAG%
    git push origin %RTAG% --force
    echo.
    echo ========================================================
    echo   Tag %RTAG% pushed! GitHub Actions egiye auto APK build
    echo   and Release toiri hocche:
    echo   https://github.com/jahedhasanwww-cell/Al-quran-app/actions
    echo ========================================================
) else (
    echo Code pushed to GitHub! Ekhon GitHub Actions theke "Run workflow" die APK build korte parben.
)
pause
