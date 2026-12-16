CREATE OR REPLACE FUNCTION get_type_name (
	udt_name TEXT,
	numeric_precision INTEGER,
	numeric_scale INTEGER,
	character_maximum_length INTEGER,
	datetime_precision INTEGER
)
RETURNS TEXT
LANGUAGE SQL
IMMUTABLE
AS $$
	SELECT CASE
		WHEN udt_name = 'numeric' 
			THEN CONCAT('numeric(', numeric_precision, ', ', numeric_scale, ')')
		WHEN udt_name = 'varchar'
			THEN CONCAT('varchar(', character_maximum_length, ')')
		WHEN udt_name IN ('timestamp', 'timestamptz')
			THEN CONCAT(udt_name, '(', datetime_precision, ')')
		WHEN udt_name = 'bpchar'
			THEN CONCAT('char(', character_maximum_length, ')')
		ELSE udt_name
	END;
$$;