# Тестовое задание

Для выполнения задания была создана модель данных.
Две БД: 

## 1. compare_left
![ERD диаграмма compare_left](erd/compare_left.png)

Для создания был выполнен SQL-скрипт [запрос](1_compare_left.sql):
```SQL
CREATE SCHEMA IF NOT EXISTS sales;
CREATE SCHEMA IF NOT EXISTS hr;
CREATE SCHEMA IF NOT EXISTS legacy;
CREATE SCHEMA IF NOT EXISTS archive;

CREATE TABLE public.clients (
    client_id BIGINT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(20),
    registered_at TIMESTAMP(0) NOT NULL,
    loyalty_level SMALLINT NOT NULL
);

CREATE TABLE sales.orders (
    order_id BIGINT NOT NULL,
    client_id BIGINT NOT NULL,
    order_date DATE NOT NULL,
    total_amount NUMERIC(12, 2) NOT NULL,
    currency CHAR(3) NOT NULL,
    comment TEXT
);

CREATE TABLE sales.invoices (
    invoice_id UUID NOT NULL,
    order_id BIGINT NOT NULL,
    issued_at TIMESTAMP(0) NOT NULL,
    reporting_period VARCHAR(7) NOT NULL,
    amount NUMERIC(10, 2) NOT NULL,
    due_date DATE
);

CREATE TABLE hr.employees (
    employee_id BIGINT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    department_id INTEGER,
    hired_on DATE NOT NULL,
    salary NUMERIC(10, 2) NOT NULL
);

CREATE TABLE legacy.products (
    product_id BIGINT NOT NULL,
    sku VARCHAR(32) NOT NULL,
    product_name VARCHAR(150) NOT NULL,
    price NUMERIC(10, 2) NOT NULL,
    weight NUMERIC(8, 3),
    is_active BOOLEAN NOT NULL
);

CREATE TABLE archive.audit_log (
    event_id BIGINT NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);
```
## 2. compare_right
![ERD диаграмма compare_right](erd/compare_right.png)

Для создания был выполнен SQL-скрипт [запрос](2_compare_right.sql):
```SQL
CREATE SCHEMA IF NOT EXISTS crm;
CREATE SCHEMA IF NOT EXISTS sales;
CREATE SCHEMA IF NOT EXISTS personnel;
CREATE SCHEMA IF NOT EXISTS warehouse;
CREATE SCHEMA IF NOT EXISTS staging;

CREATE TABLE public.clients (
    client_id BIGINT NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(30),
    registered_at TIMESTAMP(3) NOT NULL,
    status VARCHAR(12)
);

CREATE TABLE crm.orders (
    order_id BIGINT NOT NULL,
    client_id INTEGER NOT NULL,
    order_date TIMESTAMP(0) NOT NULL,
    total_amount NUMERIC(14, 2),
    currency VARCHAR(3) NOT NULL,
    comment VARCHAR(500)
);

CREATE TABLE sales.invoices (
    invoice_id UUID NOT NULL,
    order_id BIGINT NOT NULL,
    issued_at TIMESTAMP(6) NOT NULL,
    period VARCHAR(7) NOT NULL,
    amount NUMERIC(12, 2) NOT NULL,
    due_date DATE NOT NULL
);

CREATE TABLE personnel.employees (
    employee_id BIGINT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(80) NOT NULL,
    department_id BIGINT NOT NULL,
    hired_on DATE,
    salary NUMERIC(12, 2) NOT NULL,
    manager_id BIGINT
);

CREATE TABLE warehouse.products (
    product_id BIGINT NOT NULL,
    sku VARCHAR(32) NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    price NUMERIC(12, 2) NOT NULL,
    weight NUMERIC(8, 2),
    is_active BOOLEAN
);

CREATE TABLE staging.payment_methods (
    payment_method_id BIGINT NOT NULL,
    name VARCHAR(50) NOT NULL,
    is_enabled BOOLEAN NOT NULL
);
```

Для возможности работать с несколькими БД одновременно, было использовано расширение `postgres_fdw`.

Расширение было создано в `category_left` [запрос](sql_queries/create_extension.sql):
```sql
CREATE EXTENSION postgres_fdw;
```

Был создан объект, содержащий информацию о подключении к БД  `compare_right` [запрос](sql_queries/create_server.sql):

```sql
CREATE SERVER compare_right_server
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (
	host '127.0.0.1',
	port '5432',
	dbname 'compare_right'
)
```

Был создан объект, содержащий информацию о том, под каким пользователем будет происходить подключение к удалённой БД [запрос](sql_queries/create_user_mapping.sql):

```sql
CREATE USER MAPPING FOR postgres
SERVER compare_right_server
OPTIONS (
	user 'postgres',
	password 'password'
)
```

Был произведён импорт метаданных `compare_right` в схему `remote_info` базы `comapre_left` [запрос](sql_queries/import_schema.sql): 

```sql
CREATE SCHEMA remote_info;

IMPORT FOREIGN SCHEMA information_schema
LIMIT TO (tables, columns)
FROM SERVER compare_right_server
INTO remote_info;
```
## Задача 1.  
Есть две базы данных PostgreSQL. В разных схемах есть разные таблицы. Часть схем и таблиц пересекаются.  
Нужно:  
1. Получить полный перечень пересекающихся таблиц по наименованию таблиц.  
2. Сформировать список полей (с указанием схем сравниваемых таблиц) по которым 2 таблицы в разных схемах различаются. Различие определяется по типу, размерности, обязательности полей. Если различий нет, поле в список не попадает. 
3. Список из пункта 2 представить в виде таблицы где в строках указываются поля, по которым имеются расхождения, с указанием схем сравниваемых таблиц.  
  
В колонках указывается следующая информация о полях таблиц:  
- типы и размерности полей двух таблиц - пример результата varchar(12)\int2  
- обязательности полей двух таблиц. Пример результата null\not null  
- идентичность наименования полей двух таблиц. Пример результата «Период сдаваемой отчетности»\»Период» 

Скрипт, выполняющий данную задачу:
```SQL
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
```

Для получения типа данных столбца, объединённого с размерностями, была создана функция [запрос](sql_queries/get_type_name.sql):

```sql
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
```

Для получения обязательности столбца, приведённой к формату `null / not null` была создана функция [запрос](sql_queries/get_nullable.sql):

```sql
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
```

Результат выполнения для созданной модели данных (показаны первые 10 полей):

![Результат](results/result1.png)

Задача 2.  
Для задачи 1 сформировать SQL-скрипт, приводящий пересекающиеся таблицы и схемы к типу, размерности, обязательности, наименований таблицы друг к другу. За основу нужно взять таблицу слева. Если в таблице слева нет поля, значит скрипт должен добавить недостающее поле в таблицу справа.

Скрипт, создающий запрос, для миграции БД:
```SQL
WITH category_left_info AS (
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
    WHERE table_schema NOT IN (
        'remote_info',
        'pg_catalog',
        'information_schema'
    )
),

category_right_info AS (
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
    WHERE table_schema NOT IN (
        'pg_catalog',
        'information_schema'
    )
),

-- ПОДГОТОВКА ТАБЛИЦ
category_tables AS (
    SELECT DISTINCT
        l.table_schema AS left_schema,
        r.table_schema AS right_schema,
        l.table_name
    FROM (
        SELECT DISTINCT table_schema, table_name
        FROM category_left_info
    ) l
    INNER JOIN (
        SELECT DISTINCT table_schema, table_name
        FROM category_right_info
    ) r USING (table_name)
),

left_columns AS (
    SELECT
        t.left_schema,
        t.right_schema,
        t.table_name,
        l.column_name,
        l.udt_name,
        l.is_nullable
    FROM category_tables t
    INNER JOIN category_left_info l
        ON l.table_schema = t.left_schema
        AND l.table_name = t.table_name
),

right_columns AS (
    SELECT
        t.left_schema,
        t.right_schema,
        t.table_name,
        r.column_name,
        r.udt_name,
        r.is_nullable
    FROM category_tables t
    INNER JOIN category_right_info r
        ON r.table_schema = t.right_schema
        AND r.table_name = t.table_name
),


-- 1. ПОЛНОЕ СОВПАДЕНИЕ БЕЗ УЧЁТА РЕГИСТРА
exact_matches_candidates AS (
    SELECT
        l.left_schema,
        l.right_schema,
        l.table_name,
        l.column_name AS left_column,
        r.column_name AS right_column
    FROM left_columns l
    INNER JOIN right_columns r
        USING (left_schema, right_schema, table_name)
    WHERE LOWER(l.column_name) = LOWER(r.column_name)
),

exact_matches_ranked AS (
    SELECT
        *,
        COUNT(*) OVER (
            PARTITION BY
                left_schema,
                right_schema,
                table_name,
                left_column
        ) AS left_count,

        COUNT(*) OVER (
            PARTITION BY
                left_schema,
                right_schema,
                table_name,
                right_column
        ) AS right_count
    FROM exact_matches_candidates
),

exact_matches AS (
    SELECT *
    FROM exact_matches_ranked
    WHERE left_count = 1
      AND right_count = 1
),

-- Исключаем все столбцы, участвовавшие в первом этапе
left_after_exact AS (
    SELECT l.*
    FROM left_columns l
    WHERE NOT EXISTS (
        SELECT 1
        FROM exact_matches_candidates c
        WHERE c.left_schema = l.left_schema
          AND c.right_schema = l.right_schema
          AND c.table_name = l.table_name
          AND c.left_column = l.column_name
    )
),

right_after_exact AS (
    SELECT r.*
    FROM right_columns r
    WHERE NOT EXISTS (
        SELECT 1
        FROM exact_matches_candidates c
        WHERE c.left_schema = r.left_schema
          AND c.right_schema = r.right_schema
          AND c.table_name = r.table_name
          AND c.right_column = r.column_name
    )
),

-- 2. СОВПАДЕНИЕ КОМПОНЕНТОВ В ДРУГОМ ПОРЯДКЕ
left_parts AS (
    SELECT
        l.*,
        ARRAY(
            SELECT part
            FROM unnest(
                string_to_array(LOWER(l.column_name), '_')
            ) AS u(part)
            ORDER BY part
        ) AS name_parts
    FROM left_after_exact l
),

right_parts AS (
    SELECT
        r.*,
        ARRAY(
            SELECT part
            FROM unnest(
                string_to_array(LOWER(r.column_name), '_')
            ) AS u(part)
            ORDER BY part
        ) AS name_parts
    FROM right_after_exact r
),

order_matches_candidates AS (
    SELECT
        l.left_schema,
        l.right_schema,
        l.table_name,
        l.column_name AS left_column,
        r.column_name AS right_column
    FROM left_parts l
    INNER JOIN right_parts r
        USING (
            left_schema,
            right_schema,
            table_name,
            name_parts
        )
),

order_matches_ranked AS (
    SELECT
        *,
        COUNT(*) OVER (
            PARTITION BY
                left_schema,
                right_schema,
                table_name,
                left_column
        ) AS left_count,

        COUNT(*) OVER (
            PARTITION BY
                left_schema,
                right_schema,
                table_name,
                right_column
        ) AS right_count
    FROM order_matches_candidates
),

order_matches AS (
    SELECT *
    FROM order_matches_ranked
    WHERE left_count = 1
      AND right_count = 1
),

-- Исключаем все столбцы, участвовавшие во втором этапе
left_after_order AS (
    SELECT l.*
    FROM left_after_exact l
    WHERE NOT EXISTS (
        SELECT 1
        FROM order_matches_candidates c
        WHERE c.left_schema = l.left_schema
          AND c.right_schema = l.right_schema
          AND c.table_name = l.table_name
          AND c.left_column = l.column_name
    )
),

right_after_order AS (
    SELECT r.*
    FROM right_after_exact r
    WHERE NOT EXISTS (
        SELECT 1
        FROM order_matches_candidates c
        WHERE c.left_schema = r.left_schema
          AND c.right_schema = r.right_schema
          AND c.table_name = r.table_name
          AND c.right_column = r.column_name
    )
),

-- 3. ЧАСТИЧНОЕ СОВПАДЕНИЕ
partial_matches_candidates AS (
    SELECT
        l.left_schema,
        l.right_schema,
        l.table_name,
        l.column_name AS left_column,
        r.column_name AS right_column
    FROM left_after_order l
    INNER JOIN right_after_order r
        USING (left_schema, right_schema, table_name)
    WHERE
        LOWER(l.column_name) = ANY(
            string_to_array(LOWER(r.column_name), '_')
        )
        OR
        LOWER(r.column_name) = ANY(
            string_to_array(LOWER(l.column_name), '_')
        )
),

partial_matches_ranked AS (
    SELECT
        *,
        COUNT(*) OVER (
            PARTITION BY
                left_schema,
                right_schema,
                table_name,
                left_column
        ) AS left_count,

        COUNT(*) OVER (
            PARTITION BY
                left_schema,
                right_schema,
                table_name,
                right_column
        ) AS right_count
    FROM partial_matches_candidates
),

partial_matches AS (
    SELECT *
    FROM partial_matches_ranked
    WHERE left_count = 1
      AND right_count = 1
),


-- ОБЪЕДИНЕНИЕ СОПОСТАВЛЕННЫХ СТОЛБЦОВ
matches AS (
    SELECT
        left_schema,
        right_schema,
        table_name,
        left_column,
        right_column,
        'exact' AS match_type
    FROM exact_matches

    UNION ALL

    SELECT
        left_schema,
        right_schema,
        table_name,
        left_column,
        right_column,
        'reordered' AS match_type
    FROM order_matches

    UNION ALL

    SELECT
        left_schema,
        right_schema,
        table_name,
        left_column,
        right_column,
        'partial' AS match_type
    FROM partial_matches
),

-- ПОЛУЧЕНИЕ ХАРАКТЕРИСТИК СОПОСТАВЛЕННЫХ СТОЛБЦОВ
matched_columns AS (
    SELECT
        m.left_schema,
        m.right_schema,
        m.table_name,
        m.left_column,
        m.right_column,

        l.udt_name AS left_type,
        r.udt_name AS right_type,

        l.is_nullable AS left_nullable,
        r.is_nullable AS right_nullable

    FROM matches m

    INNER JOIN left_columns l
        ON l.left_schema = m.left_schema
        AND l.right_schema = m.right_schema
        AND l.table_name = m.table_name
        AND l.column_name = m.left_column

    INNER JOIN right_columns r
        ON r.left_schema = m.left_schema
        AND r.right_schema = m.right_schema
        AND r.table_name = m.table_name
        AND r.column_name = m.right_column
),

-- ОПЕРАЦИЯ 1. ДОБАВЛЕНИЕ ОТСУТСТВУЮЩИХ СТОЛБЦОВ
add_operations AS (
    SELECT
        1 AS operation_order,
        'ADD COLUMN' AS operation_type,

        format(
            'ALTER TABLE %I.%I ADD COLUMN %I %s%s;',
            l.right_schema,
            l.table_name,
            l.column_name,
            l.udt_name,
            CASE
                WHEN l.is_nullable = 'not null'
                    THEN ' NOT NULL'
                ELSE ''
            END
        ) AS sql_command

    FROM left_columns l

    WHERE NOT EXISTS (
        SELECT 1
        FROM matches m
        WHERE m.left_schema = l.left_schema
          AND m.right_schema = l.right_schema
          AND m.table_name = l.table_name
          AND m.left_column = l.column_name
    )
),

-- ОПЕРАЦИЯ 2. ПЕРЕИМЕНОВАНИЕ СТОЛБЦОВ
rename_operations AS (
    SELECT
        2 AS operation_order,
        'RENAME COLUMN' AS operation_type,

        format(
            'ALTER TABLE %I.%I RENAME COLUMN %I TO %I;',
            right_schema,
            table_name,
            right_column,
            left_column
        ) AS sql_command

    FROM matched_columns
    WHERE left_column IS DISTINCT FROM right_column
),

-- ОПЕРАЦИЯ 3. ИЗМЕНЕНИЕ ТИПОВ И РАЗМЕРНОСТЕЙ
type_operations AS (
    SELECT
        3 AS operation_order,
        'ALTER COLUMN TYPE' AS operation_type,

        format(
            'ALTER TABLE %I.%I ALTER COLUMN %I TYPE %s USING %I::%s;',
            right_schema,
            table_name,
            left_column,
            left_type,
            left_column,
            left_type
        ) AS sql_command

    FROM matched_columns
    WHERE left_type IS DISTINCT FROM right_type
),

-- ОПЕРАЦИЯ 4. ИЗМЕНЕНИЕ ОБЯЗАТЕЛЬНОСТИ
nullable_operations AS (
    SELECT
        4 AS operation_order,
        'ALTER NULLABILITY' AS operation_type,

        format(
            'ALTER TABLE %I.%I ALTER COLUMN %I %s;',
            right_schema,
            table_name,
            left_column,
            CASE
                WHEN left_nullable = 'not null'
                    THEN 'SET NOT NULL'
                ELSE 'DROP NOT NULL'
            END
        ) AS sql_command

    FROM matched_columns
    WHERE left_nullable IS DISTINCT FROM right_nullable
),

-- ОБЪЕДИНЕНИЕ ВСЕХ ОПЕРАЦИЙ
operations AS (
    SELECT * FROM add_operations

    UNION ALL

    SELECT * FROM rename_operations

    UNION ALL

    SELECT * FROM type_operations

    UNION ALL

    SELECT * FROM nullable_operations
)

-- ФОРМИРОВАНИЕ ЕДИНОГО SQL-СКРИПТА
SELECT
    'BEGIN;' || E'\n' ||
    COALESCE(
        string_agg(
            format(
                E'-- %s\n%s',
                operation_type,
                sql_command
            ),
            E'\n'
            ORDER BY
                operation_order,
                sql_command
        ),
        ''
    ) ||
    E'\nCOMMIT;' AS migration_script

FROM operations;
```
В результате выполнения SQL-скрипта, для модели данных, созданной в начале, был сформирован запрос для миграции БД:
```sql
BEGIN;
-- ADD COLUMN
ALTER TABLE public.clients ADD COLUMN loyalty_level int2 NOT NULL;
-- RENAME COLUMN
ALTER TABLE sales.invoices RENAME COLUMN period TO reporting_period;
-- ALTER COLUMN TYPE
ALTER TABLE crm.orders ALTER COLUMN client_id TYPE int8 USING client_id::int8;
-- ALTER COLUMN TYPE
ALTER TABLE crm.orders ALTER COLUMN comment TYPE text USING comment::text;
-- ALTER COLUMN TYPE
ALTER TABLE crm.orders ALTER COLUMN currency TYPE char(3) USING currency::char(3);
-- ALTER COLUMN TYPE
ALTER TABLE crm.orders ALTER COLUMN order_date TYPE date USING order_date::date;
-- ALTER COLUMN TYPE
ALTER TABLE crm.orders ALTER COLUMN total_amount TYPE numeric(12, 2) USING total_amount::numeric(12, 2);
-- ALTER COLUMN TYPE
ALTER TABLE personnel.employees ALTER COLUMN department_id TYPE int4 USING department_id::int4;
-- ALTER COLUMN TYPE
ALTER TABLE personnel.employees ALTER COLUMN last_name TYPE varchar(50) USING last_name::varchar(50);
-- ALTER COLUMN TYPE
ALTER TABLE personnel.employees ALTER COLUMN salary TYPE numeric(10, 2) USING salary::numeric(10, 2);
-- ALTER COLUMN TYPE
ALTER TABLE public.clients ALTER COLUMN full_name TYPE varchar(100) USING full_name::varchar(100);
-- ALTER COLUMN TYPE
ALTER TABLE public.clients ALTER COLUMN phone TYPE varchar(20) USING phone::varchar(20);
-- ALTER COLUMN TYPE
ALTER TABLE public.clients ALTER COLUMN registered_at TYPE timestamp(0) USING registered_at::timestamp(0);
-- ALTER COLUMN TYPE
ALTER TABLE sales.invoices ALTER COLUMN amount TYPE numeric(10, 2) USING amount::numeric(10, 2);
-- ALTER COLUMN TYPE
ALTER TABLE sales.invoices ALTER COLUMN issued_at TYPE timestamp(0) USING issued_at::timestamp(0);
-- ALTER COLUMN TYPE
ALTER TABLE warehouse.products ALTER COLUMN price TYPE numeric(10, 2) USING price::numeric(10, 2);
-- ALTER COLUMN TYPE
ALTER TABLE warehouse.products ALTER COLUMN product_name TYPE varchar(150) USING product_name::varchar(150);
-- ALTER COLUMN TYPE
ALTER TABLE warehouse.products ALTER COLUMN weight TYPE numeric(8, 3) USING weight::numeric(8, 3);
-- ALTER NULLABILITY
ALTER TABLE crm.orders ALTER COLUMN total_amount SET NOT NULL;
-- ALTER NULLABILITY
ALTER TABLE personnel.employees ALTER COLUMN department_id DROP NOT NULL;
-- ALTER NULLABILITY
ALTER TABLE personnel.employees ALTER COLUMN hired_on SET NOT NULL;
-- ALTER NULLABILITY
ALTER TABLE public.clients ALTER COLUMN email DROP NOT NULL;
-- ALTER NULLABILITY
ALTER TABLE sales.invoices ALTER COLUMN due_date DROP NOT NULL;
-- ALTER NULLABILITY
ALTER TABLE warehouse.products ALTER COLUMN is_active SET NOT NULL;
COMMIT;
```
