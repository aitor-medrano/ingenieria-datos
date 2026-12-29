-- Esquema de retail_db para DuckDB, sin datos.
-- Columnas y claves primarias de sample-data/create_db.sql (iabd-docker-stack),
-- con los tipos de retail.duckdb: los importes son DECIMAL(10,2) en vez de FLOAT.

CREATE TABLE departments (
    department_id   INTEGER PRIMARY KEY,
    department_name VARCHAR NOT NULL
);

CREATE TABLE categories (
    category_id            INTEGER PRIMARY KEY,
    category_department_id INTEGER NOT NULL,
    category_name          VARCHAR NOT NULL
);

CREATE TABLE products (
    product_id          INTEGER PRIMARY KEY,
    product_category_id INTEGER NOT NULL,
    product_name        VARCHAR NOT NULL,
    product_description VARCHAR NOT NULL,
    product_price       DECIMAL(10,2) NOT NULL,
    product_image       VARCHAR NOT NULL
);

CREATE TABLE customers (
    customer_id       INTEGER PRIMARY KEY,
    customer_fname    VARCHAR NOT NULL,
    customer_lname    VARCHAR NOT NULL,
    customer_email    VARCHAR NOT NULL,
    customer_password VARCHAR NOT NULL,
    customer_street   VARCHAR NOT NULL,
    customer_city     VARCHAR NOT NULL,
    customer_state    VARCHAR NOT NULL,
    customer_zipcode  VARCHAR NOT NULL
);

CREATE TABLE orders (
    order_id          INTEGER PRIMARY KEY,
    order_date        TIMESTAMP NOT NULL,
    order_customer_id INTEGER NOT NULL,
    order_status      VARCHAR NOT NULL
);

CREATE TABLE order_items (
    order_item_id            INTEGER PRIMARY KEY,
    order_item_order_id      INTEGER NOT NULL,
    order_item_product_id    INTEGER NOT NULL,
    order_item_quantity      TINYINT NOT NULL,
    order_item_subtotal      DECIMAL(10,2) NOT NULL,
    order_item_product_price DECIMAL(10,2) NOT NULL
);
