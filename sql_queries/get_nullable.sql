CREATE OR REPLACE FUNCTION get_nullable (
	is_nullable TEXT
)
RETURNS TEXT
LANGUAGE SQL
IMMUTABLE
AS $$
	SELECT CASE 
		WHEN is_nullable = 'YES' THEN 'null'
		ELSE 'not null'
	END;
$$;