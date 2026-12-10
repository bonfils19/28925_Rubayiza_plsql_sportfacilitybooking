-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility Booking and Managament System
ALTER SESSION SET CONTAINER = c_28925_gael_ssfms_db;

-- Full paths keep these files inside this PDB's own folder, so they cannot clash with
-- same-named files from other PDBs in the default folder (ORA-01537).

CREATE TABLESPACE ssfms_data
  DATAFILE 'C:\app\hi\product\21c\oradata\XE\C_28925_GAEL_SSFMS_DB\ssfms_data01.dbf' SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE ssfms_idx
  DATAFILE 'C:\app\hi\product\21c\oradata\XE\C_28925_GAEL_SSFMS_DB\ssfms_idx01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE ssfms_temp
  TEMPFILE 'C:\app\hi\product\21c\oradata\XE\C_28925_GAEL_SSFMS_DB\ssfms_temp01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER gael_admin DEFAULT TABLESPACE ssfms_data;
ALTER USER gael_admin TEMPORARY TABLESPACE ssfms_temp;
ALTER USER gael_admin QUOTA UNLIMITED ON ssfms_data;
ALTER USER gael_admin QUOTA UNLIMITED ON ssfms_idx;

EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5525);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port FROM dual;
