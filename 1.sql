WITH category_left_info AS(
	SELECT
		table_catalog,
		table_schema,
		table_name,
		column_name,
		get_type_name(
			udt_name,
			numeric_precision,
			numeric_scale,
			character_maximum_length,
			datetime_precision
		) AS udt_name,
		get_nullable(is_nullable) AS is_nullable
	FROM information_schema.columns
	WHERE table_schema 
		NOT IN ('remote_info', 'pg_catalog', 'information_schema')
),
category_right_info AS(
	SELECT
		table_catalog,
		table_schema,
		table_name,
		column_name,
		get_type_name(
			udt_name,
			numeric_precision,
			numeric_scale,
			character_maximum_length,
			datetime_precision
		) AS udt_name,
		get_nullable(is_nullable) AS is_nullable
	FROM remote_info.columns
	WHERE table_schema 
		NOT IN ('pg_catalog', 'information_schema')
)
SELECT 
	CONCAT_WS('/', l.table_schema, r.table_schema) AS schema_compare,
	table_name,
	CONCAT_WS('/', l.column_name, r.column_name) AS names_compare,
	CONCAT_WS('/', l.udt_name, r.udt_name) AS type_compare,
	CONCAT_WS('/', l.is_nullable, r.is_nullable) AS nullable_compare
FROM category_left_info l
INNER JOIN category_right_info r USING(table_name)
WHERE l.udt_name != r.udt_name OR l.is_nullable != r.is_nullable

-- SELECT
-- 	*
-- FROM information_schema.columns
-- WHERE table_schema 
-- 	NOT IN ('remote_info', 'pg_catalog', 'information_schema', 'public')


