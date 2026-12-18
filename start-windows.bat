@echo off
setlocal
cd /d "%~dp0"

where docker >nul 2>&1
if errorlevel 1 (
  if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" (
    set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
  ) else (
    echo Install Docker Desktop for Windows first, then rerun this script.
    exit /b 1
  )
)
docker compose version >nul 2>&1
if errorlevel 1 (
  echo Docker Compose v2 is required. Update Docker Desktop and try again.
  exit /b 1
)
docker info >nul 2>&1
if not errorlevel 1 goto docker_ready
echo Starting Docker Desktop...
if not exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
  echo Open Docker Desktop and try again.
  exit /b 1
)
start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
set /a WAIT_COUNT=0
:wait_docker
docker info >nul 2>&1
if not errorlevel 1 goto docker_ready
set /a WAIT_COUNT+=1
if %WAIT_COUNT% GEQ 120 (
  echo Docker did not start. Finish Docker Desktop setup and retry.
  exit /b 1
)
powershell -NoProfile -Command "Start-Sleep -Seconds 3"
goto wait_docker

:docker_ready
if exist ".env" goto start_app
powershell -NoProfile -Command "$ErrorActionPreference='Stop'; $p=[guid]::NewGuid().ToString('N')+[guid]::NewGuid().ToString('N'); $a=[guid]::NewGuid().ToString('N')+[guid]::NewGuid().ToString('N'); $r=[guid]::NewGuid().ToString('N')+[guid]::NewGuid().ToString('N'); @('POSTGRES_PASSWORD='+$p, 'JWT_ACCESS_SECRET='+$a, 'JWT_REFRESH_SECRET='+$r) | Set-Content -Encoding ascii -LiteralPath '.env'"
if errorlevel 1 (
  echo Could not create the local environment file.
  exit /b 1
)

:start_app
echo Building and starting AgriMove...
docker compose up --build -d --wait --wait-timeout 600
if errorlevel 1 (
  docker compose logs --tail 80
  echo Startup failed. See the logs above.
  exit /b 1
)
echo AgriMove is ready at http://localhost:5173
echo Local email inbox: http://localhost:8025
start "" "http://localhost:5173"
exit /b 0
