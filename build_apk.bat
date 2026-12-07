@echo off
echo ==========================================
echo   Al-Quran Flutter App - APK Builder (v6)
echo ==========================================
echo.

echo [1/3] Cleaning old build cache...
call flutter clean

echo.
echo [2/3] Fetching Flutter packages (flutter pub get)...
call flutter pub get

echo.
echo [3/3] Building Release APK (flutter build apk --release)...
call flutter build apk --release

echo.
if exist "build\app\outputs\flutter-apk\app-release.apk" (
    echo ==========================================
    echo   SUCCESS! APK created at:
    echo   build\app\outputs\flutter-apk\app-release.apk
    echo ==========================================
    start "" "build\app\outputs\flutter-apk"
) else (
    echo Build failed. Please check the error message above.
)
pause
