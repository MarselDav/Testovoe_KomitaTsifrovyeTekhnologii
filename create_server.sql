CREATE SERVER compare_right_server
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (
	host '127.0.0.1',
	port '5432',
	dbname 'compare_right'
)