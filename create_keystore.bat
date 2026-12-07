@echo off
echo ========================================================
echo   Al-Quran App - Permanent Keystore + GitHub Secret Tool
echo ========================================================
echo.

set "KEYTOOL_EXE="
where keytool >nul 2>&1 && set "KEYTOOL_EXE=keytool"
if not defined KEYTOOL_EXE if exist "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" set "KEYTOOL_EXE=C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
if not defined KEYTOOL_EXE if exist "C:\Program Files\Android\Android Studio\jre\bin\keytool.exe" set "KEYTOOL_EXE=C:\Program Files\Android\Android Studio\jre\bin\keytool.exe"
if not defined KEYTOOL_EXE if exist "%LOCALAPPDATA%\Programs\Android Studio\jbr\bin\keytool.exe" set "KEYTOOL_EXE=%LOCALAPPDATA%\Programs\Android Studio\jbr\bin\keytool.exe"
if not defined KEYTOOL_EXE if defined JAVA_HOME if exist "%JAVA_HOME%\bin\keytool.exe" set "KEYTOOL_EXE=%JAVA_HOME%\bin\keytool.exe"
if not defined KEYTOOL_EXE (
    for /d %%D in ("C:\Program Files\Java\jdk*") do (
        if exist "%%D\bin\keytool.exe" set "KEYTOOL_EXE=%%D\bin\keytool.exe"
    )
)

if not defined KEYTOOL_EXE (
    echo ERROR: keytool.exe pawa jayni! Android Studio install ache kina check korun.
    pause
    exit /b
)

echo Using: "%KEYTOOL_EXE%"
echo.

if exist "android\app\al_quran_release.jks" (
    echo Keystore already exists at android\app\al_quran_release.jks!
    goto :export_base64
)

set /p KPASS="Enter a strong password (min 6 characters, letters/numbers only) & SAVE IT: "
echo.
echo Generating android\app\al_quran_release.jks ...
"%KEYTOOL_EXE%" -genkey -v -keystore android\app\al_quran_release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias alquran -storepass %KPASS% -keypass %KPASS% -dname "CN=Al-Quran App, OU=Mobile, O=AlQuran, L=Jazan, S=Jazan, C=SA"

if not exist "android\app\al_quran_release.jks" (
    echo Failed to generate keystore.
    pause
    exit /b
)

echo storePassword=%KPASS%> android\key.properties
echo keyPassword=%KPASS%>> android\key.properties
echo keyAlias=alquran>> android\key.properties
echo storeFile=al_quran_release.jks>> android\key.properties

echo.
echo ========================================================
echo   SHA-1 for Firebase Console (Add to com.alquran.app):
echo ========================================================
"%KEYTOOL_EXE%" -list -v -keystore android\app\al_quran_release.jks -alias alquran -storepass %KPASS% | findstr /C:"SHA1:" /C:"SHA256:"

:export_base64
echo.
echo Creating keystore_base64.txt for GitHub Secret (KEYSTORE_BASE64)...
powershell -NoProfile -Command "[Convert]::ToBase64String([IO.File]::ReadAllBytes('android\app\al_quran_release.jks')) | Set-Content -NoNewline 'keystore_base64.txt'"

if exist "keystore_base64.txt" (
    echo ========================================================
    echo   SUCCESS!
    echo   1. Backup: android\app\al_quran_release.jks
    echo   2. Open keystore_base64.txt, copy ALL text, and paste
    echo      into GitHub Secret: KEYSTORE_BASE64
    echo ========================================================
    notepad keystore_base64.txt
) else (
    echo Could not create keystore_base64.txt automatically.
)
pause
