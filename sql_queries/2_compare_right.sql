-- =========================================
-- SCHEMAS
-- =========================================

CREATE SCHEMA IF NOT EXISTS crm;
CREATE SCHEMA IF NOT EXISTS sales;
CREATE SCHEMA IF NOT EXISTS personnel;
CREATE SCHEMA IF NOT EXISTS warehouse;
CREATE SCHEMA IF NOT EXISTS staging;


-- =========================================
-- public.clients
-- =========================================

CREATE TABLE public.clients (
    client_id BIGINT NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(30),
    registered_at TIMESTAMP(3) NOT NULL,
    status VARCHAR(12)
);


-- =========================================
-- crm.orders
-- =========================================

CREATE TABLE crm.orders (
    order_id BIGINT NOT NULL,
    client_id INTEGER NOT NULL,
    order_date TIMESTAMP(0) NOT NULL,
    total_amount NUMERIC(14, 2),
    currency VARCHAR(3) NOT NULL,
    comment VARCHAR(500)
);


-- =========================================
-- sales.invoices
-- =========================================

CREATE TABLE sales.invoices (
    invoice_id UUID NOT NULL,
    order_id BIGINT NOT NULL,
    issued_at TIMESTAMP(6) NOT NULL,
    period VARCHAR(7) NOT NULL,
    amount NUMERIC(12, 2) NOT NULL,
    due_date DATE NOT NULL
);


-- =========================================
-- personnel.employees
-- =========================================

CREATE TABLE personnel.employees (
    employee_id BIGINT NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(80) NOT NULL,
    department_id BIGINT NOT NULL,
    hired_on DATE,
    salary NUMERIC(12, 2) NOT NULL,
    manager_id BIGINT
);


-- =========================================
-- warehouse.products
-- =========================================

CREATE TABLE warehouse.products (
    product_id BIGINT NOT NULL,
    sku VARCHAR(32) NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    price NUMERIC(12, 2) NOT NULL,
    weight NUMERIC(8, 2),
    is_active BOOLEAN
);


-- =========================================
-- staging.payment_methods
-- Таблица без соответствия в первой БД
-- =========================================

CREATE TABLE staging.payment_methods (
    payment_method_id BIGINT NOT NULL,
    name VARCHAR(50) NOT NULL,
    is_enabled BOOLEAN NOT NULL
);