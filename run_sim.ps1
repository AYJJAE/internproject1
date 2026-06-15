# Create sim directory if it doesn't exist
if (-not (Test-Path -Path "sim")) {
    New-Item -ItemType Directory -Path "sim" | Out-Null
}

# Update PATH for the current session to find GHDL
$GHDL_DIR = "C:\Users\aarya\AppData\Local\Microsoft\WinGet\Packages\ghdl.ghdl.ucrt64.mcode_Microsoft.Winget.Source_8wekyb3d8bbwe\bin"
if (Test-Path $GHDL_DIR) {
    $env:PATH = "$GHDL_DIR;" + $env:PATH
}

Write-Host "Analyzing source files..." -ForegroundColor Cyan
ghdl -a --std=08 --workdir=sim src/traffic_light_controller.vhd
if ($LASTEXITCODE -ne 0) { Write-Error "Analysis of source code failed!"; exit 1 }

Write-Host "Analyzing testbench..." -ForegroundColor Cyan
ghdl -a --std=08 --workdir=sim tb/traffic_light_tb.vhd
if ($LASTEXITCODE -ne 0) { Write-Error "Analysis of testbench failed!"; exit 1 }

Write-Host "Elaborating design..." -ForegroundColor Cyan
ghdl -e --std=08 --workdir=sim traffic_light_tb
if ($LASTEXITCODE -ne 0) { Write-Error "Elaboration failed!"; exit 1 }

Write-Host "Running simulation..." -ForegroundColor Cyan
ghdl -r --std=08 --workdir=sim traffic_light_tb --vcd=sim/traffic_light.vcd --stop-time=1us
if ($LASTEXITCODE -ne 0) { Write-Error "Simulation run failed!"; exit 1 }

Write-Host "Simulation completed successfully! Waveform file generated at sim/traffic_light.vcd" -ForegroundColor Green
