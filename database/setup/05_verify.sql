-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility Booking and Managament System
SET LINESIZE 200
SET PAGESIZE 100
COLUMN name              FORMAT A32
COLUMN username          FORMAT A15
COLUMN default_tablespace   FORMAT A20
COLUMN temporary_tablespace FORMAT A20
COLUMN tablespace_name   FORMAT A15

SPOOL verify_output.txt

SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS date_and_time FROM dual;

ALTER SESSION SET CONTAINER = CDB$ROOT;
SELECT name, open_mode FROM v$pdbs WHERE name = 'C_28925_GAEL_SSFMS_DB';

SELECT name, log_mode FROM v$database;

ALTER SESSION SET CONTAINER = c_28925_gael_ssfms_db;
SHOW CON_NAME

SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'GAEL_ADMIN';

SELECT tablespace_name,
       bytes / 1024 / 1024    AS size_mb,
       autoextensible,
       maxbytes / 1024 / 1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name IN ('SSFMS_DATA', 'SSFMS_IDX')
UNION ALL
SELECT tablespace_name,
       bytes / 1024 / 1024,
       autoextensible,
       maxbytes / 1024 / 1024
FROM dba_temp_files
WHERE tablespace_name = 'SSFMS_TEMP';

SPOOL OFF
