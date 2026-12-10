# ============================================================
# Script     : run_phase5.ps1
# Name       : Rubayiza Bonfils Gael
# Student ID : 28925
# Group      : C
# Project    : SSFMS - Smart Sports Facility Booking and Management System
# PDB        : c_28925_gael_ssfms_db
# ============================================================
# Runs all of Phase V in order and shows the output on screen:
#   1. install the objects (plsql/run_all.sql)
#   2. window-function analyses (plsql/analytics/run_analytics.sql)
#   3. every test script (tests/phase5)
# Each SQL script also writes its own *_output.txt.
# Run from the project folder:   .\run_phase5.ps1

$root = $PSScriptRoot

function Invoke-SqlScript ($folder, $script) {
    Write-Host ""
    Write-Host "############ $script ############" -ForegroundColor Cyan
    Push-Location (Join-Path $root $folder)
    sqlplus -S /nolog "@$script"
    Pop-Location
}

Invoke-SqlScript 'plsql'           'run_all.sql'
Invoke-SqlScript 'plsql\analytics' 'run_analytics.sql'
foreach ($t in '00_pkg_test_util.sql', '01_test_functions.sql', '02_test_procedures.sql',
               '03_test_package.sql', '04_test_transactions.sql') {
    Invoke-SqlScript 'tests\phase5' $t
}

Write-Host ""
Write-Host "############ Test summary ############" -ForegroundColor Green
Select-String -Path (Join-Path $root 'tests\phase5\*_output.txt') -Pattern 'SUMMARY' |
    ForEach-Object { "{0,-34} {1}" -f $_.Filename, $_.Line.Trim() }
