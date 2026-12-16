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