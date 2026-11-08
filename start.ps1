$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$pgBin = if ($env:PG_BIN) { $env:PG_BIN } else { 'C:\Program Files\PostgreSQL\17\bin' }
$pgPort = if ($env:PG_PORT) { [int]$env:PG_PORT } else { 55439 }
$webPort = if ($env:PORT) { [int]$env:PORT } else { 8174 }
foreach ($port in @($webPort)) {
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, $port)
    try { $listener.Start() }
    catch { throw "Port $port is already in use. Stop that service before starting another copy." }
    finally { $listener.Stop() }
}
if (!$env:DENTAL_DATABASE_URL) {
    if (!(Test-Path .pgdata\PG_VERSION)) {
        & "$pgBin\initdb.exe" -D .pgdata -U desk -A trust -E UTF8 --locale=C
        if ($LASTEXITCODE) { throw 'Database initialization failed.' }
    }
    & "$pgBin\pg_ctl.exe" status -D .pgdata | Out-Null
    if ($LASTEXITCODE) {
        & "$pgBin\pg_ctl.exe" start -D .pgdata -l .pgdata\desk.log -o "-h 127.0.0.1 -p $pgPort" -w
        if ($LASTEXITCODE) { throw 'Database startup failed.' }
    }
    $env:DENTAL_DATABASE_URL = "postgresql://flow_app@127.0.0.1:$pgPort/apex_flow_contact_demo"
}
if (!$env:APP_ADMIN_URL) { $env:APP_ADMIN_URL = "postgresql://desk@127.0.0.1:$pgPort/postgres" }
if (!$env:PMS_ADMIN_URL) { $env:PMS_ADMIN_URL = "postgresql://desk@127.0.0.1:$pgPort/apex_pms_contact_demo" }
if (!$env:PMS_READER_URL) { $env:PMS_READER_URL = "postgresql://pms_reader@127.0.0.1:$pgPort/apex_pms_contact_demo" }
Set-Location (Join-Path $PSScriptRoot 'appointment_app')
bundle check
if ($LASTEXITCODE) {
    bundle install
    if ($LASTEXITCODE) { throw 'Ruby dependency installation failed.' }
}
npm.cmd ci
if ($LASTEXITCODE) { throw 'React dependency installation failed.' }
npm.cmd run build
if ($LASTEXITCODE) { throw 'React build failed.' }
bundle exec ruby bin/setup.rb
if ($LASTEXITCODE) { throw 'Database setup failed.' }
Remove-Item Env:APP_ADMIN_URL,Env:PMS_ADMIN_URL -ErrorAction SilentlyContinue
$env:RUN_REMINDERS = '1'
bundle exec puma -t 1:5 -b "tcp://127.0.0.1:$webPort"
