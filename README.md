# Тестовое задание

Для выполнения задания была создана модель данных.
Две БД: 

## 1. compare_left
![ERD диаграмма compare_left](compare_left.png)

Для создания был выполнен SQL-скрипт:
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
![ERD диаграмма compare_right](compare_right.png)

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
