-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility Booking and Managament System
ALTER SESSION SET CONTAINER = CDB$ROOT;

SHOW PARAMETER db_create_file_dest

CREATE PLUGGABLE DATABASE c_28925_gael_ssfms_db
  ADMIN USER pdb_adm IDENTIFIED BY Pdb_Adm_2026
  FILE_NAME_CONVERT = ('pdbseed', 'c_28925_gael_ssfms_db');

ALTER PLUGGABLE DATABASE c_28925_gael_ssfms_db OPEN;
ALTER PLUGGABLE DATABASE c_28925_gael_ssfms_db SAVE STATE;

SHOW PDBS
