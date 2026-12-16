CREATE SCHEMA remote_info;

IMPORT FOREIGN SCHEMA information_schema
LIMIT TO (tables, columns)
FROM SERVER compare_right_server
INTO remote_info;