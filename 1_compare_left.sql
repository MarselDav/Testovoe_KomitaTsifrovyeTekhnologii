-- =========================================
-- SCHEMAS
-- =========================================

CREATE SCHEMA IF NOT EXISTS sales;
CREATE SCHEMA IF NOT EXISTS hr;
CREATE SCHEMA IF NOT EXISTS legacy;
CREATE SCHEMA IF NOT EXISTS archive;


-- =========================================
-- public.clients
-- =========================================

CREATE TABLE public.clients (
    client_id BIGINT NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(20),
    registered_at TIMESTAMP(0) NOT NULL,
    loyalty_level SMALLINT NOT NULL
);


-- =========================================
-- sales.orders
-- =========================================

CREATE TABLE sales.orders (
    order_id BIGINT NOT NULL,
    client_id BIGINT NOT NULL,
    order_date DATE NOT NULL,
    total_amount NUMERIC(12, 2) NOT NULL,
    currency CHAR(3) NOT NULL,
    comment TEXT
);


-- =========================================
-- sales.invoices
-- =========================================

CREATE TABLE sales.invoices (
    invoice_id UUID NOT NULL,
    order_id BIGINT NOT NULL,
    issued_at TIMESTAMP(0) NOT NULL,
    reporting_period VARCHAR(7) NOT NULL,
    amount NUMERIC(10, 2) NOT NULL,
    due_date DATE
);


-- =========================================
-- hr.employees
-- =========================================

CREATE TABLE hr.employees (
    employee_id BIGINT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    department_id INTEGER,
    hired_on DATE NOT NULL,
    salary NUMERIC(10, 2) NOT NULL
);


-- =========================================
-- legacy.products
-- =========================================

CREATE TABLE legacy.products (
    product_id BIGINT NOT NULL,
    sku VARCHAR(32) NOT NULL,
    product_name VARCHAR(150) NOT NULL,
    price NUMERIC(10, 2) NOT NULL,
    weight NUMERIC(8, 3),
    is_active BOOLEAN NOT NULL
);


-- =========================================
-- archive.audit_log
-- Таблица без соответствия во второй БД
-- =========================================

CREATE TABLE archive.audit_log (
    event_id BIGINT NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);