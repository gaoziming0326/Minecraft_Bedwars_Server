@echo off
title BedWars Network - One-Click Start
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo ============================================================
echo   BedWars Network - One-Click Start
echo   Main(25565) + Lobby(25566) + Velocity(25577) + Geyser(19132)
echo ============================================================
echo.

rem ---------- 1. find Java (JDK 21+ required for Paper 1.21.x / Velocity 3.x) ----------
set "JAVA_BIN="
if defined JAVA_HOME if exist "%JAVA_HOME%\bin\java.exe" set "JAVA_BIN=%JAVA_HOME%\bin\java.exe"
if not defined JAVA_BIN (
  for %%p in (
    "D:\MCLDownload\ext\jre-v64-220420\jdk22\bin\java.exe"
    "C:\Program Files\Java\*\bin\java.exe"
    "C:\Program Files\Eclipse Adoptium\*\bin\java.exe"
    "C:\Program Files\Microsoft\jdk-*\bin\java.exe"
    "C:\Program Files\Zulu\*\bin\java.exe"
    "C:\Program Files\Amazon Corretto\*\bin\java.exe"
    "C:\Program Files\BellSoft\*\bin\java.exe"
  ) do (
    if not defined JAVA_BIN if exist "%%p" set "JAVA_BIN=%%p"
  )
)
if not defined JAVA_BIN (
  where java >nul 2>nul && set "JAVA_BIN=java"
)
if not defined JAVA_BIN (
  echo [ERROR] Java not found. Please install JDK 21+ from https://adoptium.net/
  pause
  exit /b 1
)
echo [OK] Java: %JAVA_BIN%

rem ---------- 2. find server jars ----------
set "MAIN_JAR="
for %%f in (server\paper-*.jar) do set "MAIN_JAR=%%f"
set "LOBBY_JAR="
for %%f in (lobby\paper-*.jar) do set "LOBBY_JAR=%%f"
set "VEL_JAR="
for %%f in (velocity\velocity-*.jar) do set "VEL_JAR=%%f"
set "GEYSER_JAR="
for %%f in (geyser\Geyser.jar) do set "GEYSER_JAR=%%f"

if not defined MAIN_JAR   ( echo [ERROR] no server\paper-*.jar found & pause & exit /b 1 )
if not defined LOBBY_JAR  ( echo [ERROR] no lobby\paper-*.jar found & pause & exit /b 1 )
if not defined VEL_JAR    ( echo [ERROR] no velocity\velocity-*.jar found & pause & exit /b 1 )
if not defined GEYSER_JAR ( echo [ERROR] no geyser\Geyser.jar found & pause & exit /b 1 )

echo [OK] Main:     %MAIN_JAR%
echo [OK] Lobby:    %LOBBY_JAR%
echo [OK] Velocity: %VEL_JAR%
echo [OK] Geyser:   %GEYSER_JAR%
echo.

rem ---------- 3. start all services in separate windows ----------
echo Starting main server (port 25565) ...
start "BedWars-Main" /d "%~dp0server" cmd /k ""%JAVA_BIN%" -Xmx2G -Dfile.encoding=UTF-8 -jar "%~dp0%MAIN_JAR%" nogui"

echo Starting lobby server (port 25566) ...
start "BedWars-Lobby" /d "%~dp0lobby" cmd /k ""%JAVA_BIN%" -Xmx2G -Dfile.encoding=UTF-8 -jar "%~dp0%LOBBY_JAR%" nogui"

echo Starting Velocity proxy (port 25577) ...
start "BedWars-Velocity" /d "%~dp0velocity" cmd /k ""%JAVA_BIN%" -Xmx1G -Dfile.encoding=UTF-8 -jar "%~dp0%VEL_JAR%"

rem give the proxy a few seconds before starting Geyser
timeout /t 5 /nobreak >nul

echo Starting Geyser (UDP 19132, Bedrock bridge) ...
start "BedWars-Geyser" /d "%~dp0geyser" cmd /k ""%JAVA_BIN%" -Xmx1G -Dfile.encoding=UTF-8 -jar "%~dp0%GEYSER_JAR%"

echo.
echo ============================================================
echo   All services are starting in their own windows.
echo   Java clients  : connect to localhost:25577
echo   Bedrock clients: connect to localhost:19132 (UDP)
echo   To stop a Paper server cleanly, type "stop" in its window.
echo   This window can be closed now (services keep running).
echo ============================================================
echo.
if /i not "%~1"=="-auto" pause
