$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
docker compose up --build -d
if ($LASTEXITCODE) { throw 'Appointment Flow startup failed. Check Docker Desktop and docker compose logs.' }
docker compose ps -a
