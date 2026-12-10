# ============================================================
# Script     : run_trace.ps1
# Name       : Rubayiza Bonfils Gael
# Student ID : 28925
# Group      : C
# Project    : SSFMS - Smart Sports Facility Booking and Management System
# PDB        : c_28925_gael_ssfms_db
# ============================================================
# Phase VI, Task 5: runs the two traced transactions, then formats each raw trace file
# with TKPROF:
#   t1_row_by_row_tkprof.txt  - 16 x prc_cancel_booking
#   t2_bulk_tkprof.txt        - 1 x pkg_court_ops.close_court_for_day
# TKPROF options: sys=no hides Oracle's own SYS recursive SQL; sort puts the most
# expensive statements first; aggregate=yes adds up identical statements.
# Run from the trace folder:   .\run_trace.ps1

Set-Location $PSScriptRoot

foreach ($t in @(@{ sql = 't1_cancel_row_by_row.sql'; out = 't1_session_output.txt'; prof = 't1_row_by_row_tkprof.txt' },
                 @{ sql = 't2_close_court_bulk.sql';  out = 't2_session_output.txt'; prof = 't2_bulk_tkprof.txt' })) {
    Write-Host "Running $($t.sql) ..." -ForegroundColor Cyan
    sqlplus -S /nolog "@$($t.sql)" | Out-Null

    $line = Select-String -Path $t.out -Pattern 'TRACE_FILE=(.+\.trc)' | Select-Object -First 1
    if (-not $line) { Write-Host "No trace file name found in $($t.out)" -ForegroundColor Red; continue }
    $trc = $line.Matches[0].Groups[1].Value.Trim()

    Copy-Item $trc (Join-Path $PSScriptRoot ([IO.Path]::GetFileName($trc))) -Force
    tkprof $trc $t.prof sys=no aggregate=yes sort=prsela,exeela,fchela | Out-Null
    Write-Host "  trace file : $trc"
    Write-Host "  TKPROF     : $($t.prof)" -ForegroundColor Green
}
