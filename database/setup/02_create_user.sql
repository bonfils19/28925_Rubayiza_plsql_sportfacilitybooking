-- Student: RUBAYIZA Bonfils Gael | Student ID: 28925 | Group: Wednesday
-- Project: Smart Sports Facility Booking and Managament System
ALTER SESSION SET CONTAINER = c_28925_gael_ssfms_db;

ALTER PROFILE DEFAULT LIMIT PASSWORD_VERIFY_FUNCTION NULL;

CREATE USER gael_admin IDENTIFIED BY gael;

GRANT DBA TO gael_admin;

CONNECT gael_admin/gael@localhost:1521/c_28925_gael_ssfms_db

SHOW USER
SHOW CON_NAME
SELECT SYSDATE AS today FROM dual;
