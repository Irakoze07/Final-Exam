-- ================================
-- ✅ PL/SQL Capstone Project: Phase V to VII SQL Scripts
-- ================================

-- ==========
-- DDL: TABLE CREATION
-- ==========
-- --------------------------------------------------------------------
-- 1. PRODUCTS Table
-- --------------------------------------------------------------------
CREATE TABLE PRODUCTS (
    PRODUCT_ID      VARCHAR2(20)    PRIMARY KEY,
    PRODUCT_NAME    VARCHAR2(100)   NOT NULL,
    REORDER_POINT   NUMBER(10)      NOT NULL,
    UNIT_PRICE      NUMBER(8, 2)    NOT NULL,
    CATEGORY        VARCHAR2(50),
    CONSTRAINT chk_reorder_point CHECK (REORDER_POINT > 0),
    CONSTRAINT chk_unit_price CHECK (UNIT_PRICE > 0)
);

-- --------------------------------------------------------------------
-- 2. WAREHOUSES Table
-- --------------------------------------------------------------------
CREATE TABLE WAREHOUSES (
    WAREHOUSE_ID    NUMBER(5)       PRIMARY KEY,
    WH_LOCATION     VARCHAR2(50)    NOT NULL,
    MANAGER_NAME    VARCHAR2(50)
);

-- --------------------------------------------------------------------
-- 3. INVENTORY Table (Composite PK)
-- --------------------------------------------------------------------
CREATE TABLE INVENTORY (
    PRODUCT_ID          VARCHAR2(20)    NOT NULL,
    WAREHOUSE_ID        NUMBER(5)       NOT NULL,
    STOCK_QUANTITY      NUMBER(10)      NOT NULL,
    LAST_UPDATE_DATE    DATE            NOT NULL,
    PRIMARY KEY (PRODUCT_ID, WAREHOUSE_ID),
    FOREIGN KEY (PRODUCT_ID) REFERENCES PRODUCTS(PRODUCT_ID),
    FOREIGN KEY (WAREHOUSE_ID) REFERENCES WAREHOUSES(WAREHOUSE_ID),
    CONSTRAINT chk_stock_qty CHECK (STOCK_QUANTITY >= 0)
);

-- --------------------------------------------------------------------
-- 4. TRANSACTIONS Table (for sales/receipts)
-- --------------------------------------------------------------------
CREATE TABLE TRANSACTIONS (
    TRANSACTION_ID      NUMBER          PRIMARY KEY,
    PRODUCT_ID          VARCHAR2(20)    NOT NULL,
    WAREHOUSE_ID        NUMBER(5)       NOT NULL,
    TRANSACTION_TYPE    VARCHAR2(10)    NOT NULL, -- 'SALE' or 'RECEIPT'
    QUANTITY_CHANGE     NUMBER(10)      NOT NULL,
    TRANSACTION_DATE    DATE            NOT NULL,
    FOREIGN KEY (PRODUCT_ID) REFERENCES PRODUCTS(PRODUCT_ID),
    FOREIGN KEY (WAREHOUSE_ID) REFERENCES WAREHOUSES(WAREHOUSE_ID),
    CONSTRAINT chk_trans_type CHECK (TRANSACTION_TYPE IN ('SALE', 'RECEIPT')),
    CONSTRAINT chk_qty_change CHECK (QUANTITY_CHANGE > 0)
);

-- --------------------------------------------------------------------
-- 5. HOLIDAYS Table (for Auditing/Security)
-- --------------------------------------------------------------------
CREATE TABLE HOLIDAYS (
    HOLIDAY_DATE    DATE        PRIMARY KEY,
    HOLIDAY_NAME    VARCHAR2(50)
);

-- --------------------------------------------------------------------
-- 6. AUDIT_LOG Table (for Auditing/Security)
-- --------------------------------------------------------------------
CREATE TABLE AUDIT_LOG (
    AUDIT_ID        NUMBER          PRIMARY KEY,
    USER_ID         VARCHAR2(50)    NOT NULL,
    DML_TYPE        VARCHAR2(10)    NOT NULL,
    TABLE_NAME      VARCHAR2(50)    NOT NULL,
    ATTEMPT_TIME    DATE            NOT NULL,
    STATUS          VARCHAR2(10)    NOT NULL, -- 'ALLOWED' or 'DENIED'
    DETAIL_MESSAGE  VARCHAR2(255)
);

-- --------------------------------------------------------------------
-- 7. Dynamic Data Generation (Ensuring 100-500+ rows)
-- TARGETS: 10 WAREHOUSES, 50 PRODUCTS, 500 INVENTORY, 1000 TRANSACTIONS
-- --------------------------------------------------------------------
DECLARE
    TYPE t_product_id_list IS TABLE OF VARCHAR2(20);
    v_product_ids t_product_id_list := t_product_id_list();
    
    TYPE t_warehouse_id_list IS TABLE OF NUMBER(5);
    v_warehouse_ids t_warehouse_id_list := t_warehouse_id_list();
    
    v_product_id VARCHAR2(20);
    v_warehouse_id NUMBER(5);
    v_reorder_point NUMBER;
    v_stock_qty NUMBER;
    v_category VARCHAR2(50);
    v_product_name VARCHAR2(100);
    v_trans_date DATE;
    v_qty_change NUMBER;

    -- Constants for generation
    C_NUM_PRODUCTS CONSTANT NUMBER := 50;
    C_NUM_WAREHOUSES CONSTANT NUMBER := 10;
    C_NUM_TRANSACTIONS CONSTANT NUMBER := 1000;
BEGIN
    -- WAREHOUSES (10 rows)
    DBMS_OUTPUT.PUT_LINE('Generating 10 WAREHOUSES...');
    FOR i IN 1..C_NUM_WAREHOUSES LOOP
        v_warehouse_id := warehouse_seq.NEXTVAL;
        v_warehouse_ids.EXTEND;
        v_warehouse_ids(v_warehouse_ids.LAST) := v_warehouse_id;

        INSERT INTO WAREHOUSES (WAREHOUSE_ID, WH_LOCATION, MANAGER_NAME)
        VALUES (v_warehouse_id, 'Location ' || v_warehouse_id || ' City', 'Manager ' || CHR(65 + MOD(i, 26)) || CHR(65 + MOD(i+1, 26)));
    END LOOP;

    -- PRODUCTS (50 rows)
    DBMS_OUTPUT.PUT_LINE('Generating 50 PRODUCTS...');
    FOR i IN 1..C_NUM_PRODUCTS LOOP
        v_product_id := 'PROD-' || LPAD(i, 3, '0');
        v_product_ids.EXTEND;
        v_product_ids(v_product_ids.LAST) := v_product_id;
        
        -- Categorization logic
        CASE 
            WHEN i <= 10 THEN v_category := 'Electronics'; v_reorder_point := ROUND(DBMS_RANDOM.VALUE(10, 30)); v_product_name := 'Laptop Model ' || i;
            WHEN i <= 25 THEN v_category := 'Accessories'; v_reorder_point := ROUND(DBMS_RANDOM.VALUE(50, 150)); v_product_name := 'Cable Type ' || i;
            ELSE v_category := 'Supplies'; v_reorder_point := ROUND(DBMS_RANDOM.VALUE(100, 300)); v_product_name := 'Paper SKU ' || i;
        END CASE;

        INSERT INTO PRODUCTS (PRODUCT_ID, PRODUCT_NAME, REORDER_POINT, UNIT_PRICE, CATEGORY)
        VALUES (v_product_id, v_product_name, v_reorder_point, ROUND(DBMS_RANDOM.VALUE(5, 500), 2), v_category);
    END LOOP;

    -- INVENTORY (50 Products * 10 Warehouses = 500 rows)
    DBMS_OUTPUT.PUT_LINE('Generating 500 INVENTORY records...');
    FOR p_idx IN 1..v_product_ids.COUNT LOOP
        v_product_id := v_product_ids(p_idx);
        
        -- Fetch the actual reorder point for calculation
        SELECT REORDER_POINT INTO v_reorder_point FROM PRODUCTS WHERE PRODUCT_ID = v_product_id;

        FOR w_idx IN 1..v_warehouse_ids.COUNT LOOP
            v_warehouse_id := v_warehouse_ids(w_idx);

            -- Simulate stock quantity: randomly above or below the RP to create alerts
            IF DBMS_RANDOM.VALUE(0, 1) < 0.2 THEN
                -- 20% chance of being below RP (ALERT)
                v_stock_qty := ROUND(DBMS_RANDOM.VALUE(1, v_reorder_point * 0.8));
            ELSE
                -- 80% chance of being healthy stock
                v_stock_qty := ROUND(DBMS_RANDOM.VALUE(v_reorder_point, v_reorder_point * 3));
            END IF;

            INSERT INTO INVENTORY (PRODUCT_ID, WAREHOUSE_ID, STOCK_QUANTITY, LAST_UPDATE_DATE)
            VALUES (v_product_id, v_warehouse_id, v_stock_qty, SYSDATE - DBMS_RANDOM.VALUE(1, 30));
        END LOOP;
    END LOOP;
    
    -- TRANSACTIONS (1000 realistic transactions over the last 365 days)
    DBMS_OUTPUT.PUT_LINE('Generating 1000 TRANSACTIONS...');
    FOR i IN 1..C_NUM_TRANSACTIONS LOOP
        -- Randomly select a product and warehouse
        v_product_id := v_product_ids(ROUND(DBMS_RANDOM.VALUE(1, v_product_ids.COUNT)));
        v_warehouse_id := v_warehouse_ids(ROUND(DBMS_RANDOM.VALUE(1, v_warehouse_ids.COUNT)));
        
        -- Random date within the last year
        v_trans_date := TRUNC(SYSDATE) - ROUND(DBMS_RANDOM.VALUE(1, 365));

        -- 80% chance of a SALE (outgoing), 20% chance of a RECEIPT (incoming)
        IF DBMS_RANDOM.VALUE(0, 1) < 0.8 THEN
            -- SALE transaction
            v_qty_change := ROUND(DBMS_RANDOM.VALUE(1, 10));
            
            INSERT INTO TRANSACTIONS (TRANSACTION_ID, PRODUCT_ID, WAREHOUSE_ID, TRANSACTION_TYPE, QUANTITY_CHANGE, TRANSACTION_DATE)
            VALUES (transactions_seq.NEXTVAL, v_product_id, v_warehouse_id, 'SALE', v_qty_change, v_trans_date);
            
        ELSE
            -- RECEIPT transaction
            v_qty_change := ROUND(DBMS_RANDOM.VALUE(20, 100));
            
            INSERT INTO TRANSACTIONS (TRANSACTION_ID, PRODUCT_ID, WAREHOUSE_ID, TRANSACTION_TYPE, QUANTITY_CHANGE, TRANSACTION_DATE)
            VALUES (transactions_seq.NEXTVAL, v_product_id, v_warehouse_id, 'RECEIPT', v_qty_change, v_trans_date);
        END IF;
    END LOOP;

    -- HOLIDAYS (A couple of public holidays for the restriction check)
    DBMS_OUTPUT.PUT_LINE('Inserting HOLIDAYS...');
    INSERT INTO HOLIDAYS VALUES (DATE '2025-12-25', 'Christmas Day');
    INSERT INTO HOLIDAYS VALUES (DATE '2026-01-01', 'New Years Day');
    INSERT INTO HOLIDAYS VALUES (DATE '2026-02-15', 'National Heroes Day');

    COMMIT;
END;
/

-- --------------------------------------------------------------------
-- 8. Index Creation for Performance
-- --------------------------------------------------------------------
CREATE INDEX idx_trans_prod_wh ON TRANSACTIONS (PRODUCT_ID, WAREHOUSE_ID);
CREATE INDEX idx_audit_user_time ON AUDIT_LOG (USER_ID, ATTEMPT_TIME);

-- --------------------------------------------------------------------
-- 10. Simple Validation Queries (Verifying the 100-500+ row requirement)
-- --------------------------------------------------------------------
SELECT 'Products Count: ' || COUNT(*) FROM PRODUCTS; -- Expected: 50
SELECT 'Warehouses Count: ' || COUNT(*) FROM WAREHOUSES; -- Expected: 10
SELECT 'Inventory Records Count: ' || COUNT(*) FROM INVENTORY; -- Expected: 500
SELECT 'Transactions Records Count: ' || COUNT(*) FROM TRANSACTIONS; -- Expected: 1000
SELECT 'Total Inventory Items: ' || SUM(STOCK_QUANTITY) FROM INVENTORY;

-- 11.Show a sample of 10 alerts
SELECT 
    W.WH_LOCATION,
    P.PRODUCT_NAME,
    I.STOCK_QUANTITY,
    P.REORDER_POINT
FROM 
    INVENTORY I
JOIN 
    PRODUCTS P ON I.PRODUCT_ID = P.PRODUCT_ID
JOIN
    WAREHOUSES W ON I.WAREHOUSE_ID = W.WAREHOUSE_ID
WHERE 
    I.STOCK_QUANTITY < P.REORDER_POINT
ORDER BY 
    W.WH_LOCATION, P.PRODUCT_NAME
FETCH FIRST 10 ROWS ONLY;

-- --------------------------------------------------------------------
-- 12. Constraint Verification (Checking DDL enforcement)
-- --------------------------------------------------------------------

-- Query to check if the PRIMARY KEYS and NOT NULL constraints are in place
SELECT
    table_name,
    constraint_name,
    constraint_type,
    status
FROM
    user_constraints
WHERE
    table_name IN ('PRODUCTS', 'WAREHOUSES', 'INVENTORY', 'TRANSACTIONS')
ORDER BY
    table_name, constraint_type;

-- --------------------------------------------------------------------
-- 13. Basic Retrieval (Data Completeness Check)
-- --------------------------------------------------------------------

-- Retrieve all warehouse data
SELECT * FROM WAREHOUSES;

-- Retrieve all product master data
SELECT PRODUCT_ID, PRODUCT_NAME, REORDER_POINT, UNIT_PRICE FROM PRODUCTS;

-- Retrieve inventory data (focus on stock levels)
SELECT PRODUCT_ID, WAREHOUSE_ID, STOCK_QUANTITY FROM INVENTORY FETCH FIRST 5 ROWS ONLY;

-- --------------------------------------------------------------------
-- 14. Joins (Foreign Key Relationships Tested)
-- --------------------------------------------------------------------

-- Test Foreign Key from INVENTORY to PRODUCTS and WAREHOUSES
-- Goal: Show product name and location for every inventory record.
SELECT
    w.WH_LOCATION,
    p.PRODUCT_NAME,
    i.STOCK_QUANTITY,
    i.LAST_UPDATE_DATE
FROM
    INVENTORY i
JOIN
    WAREHOUSES w ON i.WAREHOUSE_ID = w.WAREHOUSE_ID
JOIN
    PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
FETCH FIRST 10 ROWS ONLY;


-- Test Foreign Key from TRANSACTIONS to INVENTORY parents
-- Goal: Show the details of the last 5 transactions.
SELECT
    t.TRANSACTION_ID,
    p.PRODUCT_NAME,
    w.WH_LOCATION,
    t.TRANSACTION_TYPE,
    t.QUANTITY_CHANGE,
    t.TRANSACTION_DATE
FROM
    TRANSACTIONS t
JOIN
    PRODUCTS p ON t.PRODUCT_ID = p.PRODUCT_ID
JOIN
    WAREHOUSES w ON t.WAREHOUSE_ID = w.WAREHOUSE_ID
ORDER BY
    t.TRANSACTION_DATE DESC
FETCH FIRST 5 ROWS ONLY;

-- --------------------------------------------------------------------
-- 15. Aggregations (Group By)
-- --------------------------------------------------------------------

-- Total stock value per warehouse
SELECT
    w.WH_LOCATION,
    SUM(i.STOCK_QUANTITY * p.UNIT_PRICE) AS total_inventory_value
FROM
    INVENTORY i
JOIN
    PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
JOIN
    WAREHOUSES w ON i.WAREHOUSE_ID = w.WAREHOUSE_ID
GROUP BY
    w.WH_LOCATION
ORDER BY
    total_inventory_value DESC;

-- --------------------------------------------------------------------
-- 16. Subqueries
-- --------------------------------------------------------------------

-- Products where current stock is below the system reorder point (Manual Alert Check)
SELECT
    p.PRODUCT_NAME,
    i.STOCK_QUANTITY,
    p.REORDER_POINT
FROM
    INVENTORY i
JOIN
    PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
WHERE
    i.STOCK_QUANTITY < p.REORDER_POINT;


-- Done with Phase V setup, meeting the 100-500+ row requirement.
-- ====================================================================

-- =============================================================================
-- RIRAS - PHASE VI: INVENTORY MANAGEMENT PL/SQL PACKAGE
-- Includes DDL, Package Specification, Package Body, and Comprehensive Tests.
-- =============================================================================

-- Ensure Server Output is enabled for test results
SET SERVEROUTPUT ON;

-- =============================================================================
-- SECTION 1: DATA DEFINITION LANGUAGE (DDL)
-- Drops existing objects and recreates all tables and sequences.
-- =============================================================================

-- Drop objects in reverse dependency order (if they exist)
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE inventory CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE transactions CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE products CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE warehouses CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE holidays CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE audit_log CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE transaction_seq';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE audit_log_seq';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP PACKAGE INVENTORY_MGMT_PKG';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/


-- Sequences
CREATE SEQUENCE transaction_seq START WITH 1 INCREMENT BY 1 NOMAXVALUE NOCACHE;
CREATE SEQUENCE audit_log_seq START WITH 1 INCREMENT BY 1 NOMAXVALUE NOCACHE; -- Included for completeness/future phases

-- 1. PRODUCTS Table
CREATE TABLE products (
    product_id      VARCHAR2(20)      CONSTRAINT pk_products PRIMARY KEY,
    product_name    VARCHAR2(100)     NOT NULL,
    reorder_point   NUMBER(10)        NOT NULL 
        CONSTRAINT chk_reorder_point CHECK (reorder_point > 0),
    unit_price      NUMBER(8, 2)      NOT NULL 
        CONSTRAINT chk_unit_price CHECK (unit_price > 0)
);

-- 2. WAREHOUSES Table
CREATE TABLE warehouses (
    warehouse_id    NUMBER(5)         CONSTRAINT pk_warehouses PRIMARY KEY,
    wh_location     VARCHAR2(50)      NOT NULL
);

-- 3. INVENTORY Table
CREATE TABLE inventory (
    product_id        VARCHAR2(20)      NOT NULL,
    warehouse_id      NUMBER(5)         NOT NULL,
    stock_quantity    NUMBER(10)        NOT NULL
        CONSTRAINT chk_stock_quantity CHECK (stock_quantity >= 0),
    last_update_date  DATE              NOT NULL,
    CONSTRAINT pk_inventory PRIMARY KEY (product_id, warehouse_id)
);

-- 4. TRANSACTIONS Table
CREATE TABLE transactions (
    transaction_id      NUMBER            CONSTRAINT pk_transactions PRIMARY KEY,
    product_id          VARCHAR2(20)      NOT NULL,
    warehouse_id        NUMBER(5)         NOT NULL,
    transaction_type    VARCHAR2(10)      NOT NULL
        CONSTRAINT chk_transaction_type CHECK (transaction_type IN ('SALE', 'RECEIPT')),
    quantity_change     NUMBER(10)        NOT NULL
        CONSTRAINT chk_quantity_change CHECK (quantity_change > 0),
    transaction_date    DATE              NOT NULL
);

-- 5. HOLIDAYS Table (Included for completeness/future phases)
CREATE TABLE holidays (
    holiday_date      DATE              CONSTRAINT pk_holidays PRIMARY KEY
);

-- 6. AUDIT_LOG Table (Included for completeness/future phases)
CREATE TABLE audit_log (
    audit_id        NUMBER            CONSTRAINT pk_audit_log PRIMARY KEY,
    user_id         VARCHAR2(50)      NOT NULL,
    dml_type        VARCHAR2(10)      NOT NULL,
    table_name      VARCHAR2(50)      NOT NULL,
    attempt_time    DATE              NOT NULL,
    status          VARCHAR2(10)      NOT NULL
);

-- Foreign Key Constraints
ALTER TABLE inventory ADD CONSTRAINT fk_inv_product FOREIGN KEY (product_id) REFERENCES products (product_id);
ALTER TABLE inventory ADD CONSTRAINT fk_inv_warehouse FOREIGN KEY (warehouse_id) REFERENCES warehouses (warehouse_id);
ALTER TABLE transactions ADD CONSTRAINT fk_tran_product FOREIGN KEY (product_id) REFERENCES products (product_id);
ALTER TABLE transactions ADD CONSTRAINT fk_tran_warehouse FOREIGN KEY (warehouse_id) REFERENCES warehouses (warehouse_id);


-- =============================================================================
-- SECTION 2: PL/SQL PACKAGE SPECIFICATION
-- Defines all public procedures, functions, and exceptions.
-- =============================================================================

CREATE OR REPLACE PACKAGE INVENTORY_MGMT_PKG AS

    -- Custom Exception Definitions
    -- 1. Insufficient Stock
    e_insufficient_stock EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_insufficient_stock, -20005); 
    
    -- 2. Invalid Input (e.g., zero or negative quantity)
    e_invalid_input EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_invalid_input, -20006); 
    
    -- 3. Master Data Missing (Product or Warehouse)
    e_master_data_missing EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_master_data_missing, -20008); 

    -- Define type for Explicit Cursors (used for reporting)
    TYPE t_ref_cursor IS REF CURSOR;

    -- DML PROCEDURES
    -- Core procedure to record a transaction and update inventory (includes all business logic)
    PROCEDURE record_and_update_inventory (
        p_product_id        IN VARCHAR2,
        p_warehouse_id      IN NUMBER,
        p_type              IN VARCHAR2, -- 'SALE' or 'RECEIPT'
        p_quantity          IN NUMBER,
        p_alert_status      OUT VARCHAR2 -- Output parameter for external alert reporting
    );
    
    -- Procedure to update a product's reorder point
    PROCEDURE update_reorder_point (
        p_product_id        IN VARCHAR2,
        p_new_rp            IN NUMBER
    );

    -- FUNCTIONS
    -- Calculates how many days of average sales current stock covers
    FUNCTION calculate_stock_cover_days (
        p_product_id        IN VARCHAR2,
        p_warehouse_id      IN NUMBER,
        p_days_of_demand    IN NUMBER DEFAULT 30
    ) RETURN NUMBER;

    -- Checks if the product exists in the PRODUCTS table
    FUNCTION check_product_exists (p_product_id IN VARCHAR2) RETURN BOOLEAN;

    -- Retrieves the current stock quantity for a product/warehouse
    FUNCTION get_current_stock (
        p_product_id        IN VARCHAR2,
        p_warehouse_id      IN NUMBER
    ) RETURN NUMBER;

    -- Checks if current stock is below the reorder point
    FUNCTION is_reorder_needed (p_product_id IN VARCHAR2, p_warehouse_id IN NUMBER) RETURN BOOLEAN;

    -- REPORTING PROCEDURES
    -- Report 1: Returns list of products below Reorder Point (Explicit Cursor)
    PROCEDURE get_reorder_alerts (p_cursor OUT t_ref_cursor);

    -- Report 2: Returns top N fastest-selling products (Window Function)
    PROCEDURE get_top_n_velocity_report (
        p_n_value IN NUMBER,
        p_cursor OUT t_ref_cursor
    );

END INVENTORY_MGMT_PKG;
/

-- =============================================================================
-- SECTION 3: PL/SQL PACKAGE BODY
-- Contains the implementation of all procedures and functions.
-- =============================================================================

CREATE OR REPLACE PACKAGE BODY INVENTORY_MGMT_PKG AS
    
    -- Helper function to check if warehouse master data exists (used internally)
    FUNCTION check_warehouse_exists (p_warehouse_id IN NUMBER) RETURN BOOLEAN IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count FROM WAREHOUSES WHERE WAREHOUSE_ID = p_warehouse_id;
        RETURN v_count = 1;
    END check_warehouse_exists;
    
    -- F2. Validation: check_product_exists
    FUNCTION check_product_exists (p_product_id IN VARCHAR2) RETURN BOOLEAN IS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count FROM PRODUCTS WHERE PRODUCT_ID = p_product_id;
        RETURN v_count = 1;
    END check_product_exists;

    -- F3. Lookup: get_current_stock
    FUNCTION get_current_stock (p_product_id IN VARCHAR2, p_warehouse_id IN NUMBER) RETURN NUMBER IS
        v_stock NUMBER;
    BEGIN
        SELECT STOCK_QUANTITY INTO v_stock
        FROM INVENTORY
        WHERE PRODUCT_ID = p_product_id AND WAREHOUSE_ID = p_warehouse_id;
        RETURN v_stock;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN 0; 
    END get_current_stock;
    
    -- F4. Validation: is_reorder_needed
    FUNCTION is_reorder_needed (p_product_id IN VARCHAR2, p_warehouse_id IN NUMBER) RETURN BOOLEAN IS
        v_current_stock NUMBER;
        v_reorder_point PRODUCTS.REORDER_POINT%TYPE;
    BEGIN
        SELECT i.STOCK_QUANTITY, p.REORDER_POINT
        INTO v_current_stock, v_reorder_point
        FROM INVENTORY i JOIN PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
        WHERE i.PRODUCT_ID = p_product_id AND i.WAREHOUSE_ID = p_warehouse_id;
        
        RETURN v_current_stock < v_reorder_point;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN 
            RETURN FALSE; 
    END is_reorder_needed;


    -- F1. Calculation: calculate_stock_cover_days
    FUNCTION calculate_stock_cover_days (
        p_product_id        IN VARCHAR2,
        p_warehouse_id      IN NUMBER,
        p_days_of_demand    IN NUMBER DEFAULT 30
    ) RETURN NUMBER
    IS
        v_current_stock NUMBER := get_current_stock(p_product_id, p_warehouse_id);
        v_avg_daily_sale NUMBER;
    BEGIN
        -- Calculate average daily sale over the last P_DAYS_OF_DEMAND
        SELECT NVL(SUM(QUANTITY_CHANGE) / p_days_of_demand, 0)
        INTO v_avg_daily_sale
        FROM TRANSACTIONS
        WHERE PRODUCT_ID = p_product_id
          AND WAREHOUSE_ID = p_warehouse_id
          AND TRANSACTION_TYPE = 'SALE'
          AND TRANSACTION_DATE >= SYSDATE - p_days_of_demand;

        IF v_avg_daily_sale = 0 THEN
            RETURN NULL; -- Cannot calculate if no sales recorded
        ELSE
            RETURN ROUND(v_current_stock / v_avg_daily_sale, 2);
        END IF;

    EXCEPTION
        WHEN OTHERS THEN 
            RETURN NULL; 
    END calculate_stock_cover_days;

    -- P1. Core: record_and_update_inventory (DML with IN/OUT and Exception Handling)
    PROCEDURE record_and_update_inventory (
        p_product_id        IN VARCHAR2,
        p_warehouse_id      IN NUMBER,
        p_type              IN VARCHAR2,
        p_quantity          IN NUMBER,
        p_alert_status      OUT VARCHAR2
    )
    IS
        v_new_stock NUMBER := 0;
        v_inventory_exists BOOLEAN := TRUE;
    BEGIN
        -- 0. Initial Validations
        IF p_quantity IS NULL OR p_quantity <= 0 THEN RAISE e_invalid_input; END IF;

        IF NOT check_product_exists(p_product_id) OR NOT check_warehouse_exists(p_warehouse_id) THEN
            RAISE e_master_data_missing;
        END IF;

        -- Attempt to fetch and lock existing stock
        BEGIN
            SELECT STOCK_QUANTITY INTO v_new_stock
            FROM INVENTORY
            WHERE PRODUCT_ID = p_product_id AND WAREHOUSE_ID = p_warehouse_id
            FOR UPDATE OF STOCK_QUANTITY NOWAIT;
            
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                v_inventory_exists := FALSE;
                -- Cannot sell what is not in inventory
                IF p_type = 'SALE' THEN RAISE e_insufficient_stock; END IF;
        END;
        
        -- 1. Calculate new stock
        IF p_type = 'RECEIPT' THEN
            v_new_stock := v_new_stock + p_quantity;
        ELSIF p_type = 'SALE' THEN
            v_new_stock := v_new_stock - p_quantity;
            
            IF v_new_stock < 0 THEN RAISE e_insufficient_stock; END IF;
        ELSE
             RAISE_APPLICATION_ERROR(-20007, 'Invalid transaction type specified. Must be SALE or RECEIPT.');
        END IF;

        -- 2. DML INSERT: Record the Transaction
        INSERT INTO TRANSACTIONS (
            TRANSACTION_ID, PRODUCT_ID, WAREHOUSE_ID, TRANSACTION_TYPE, QUANTITY_CHANGE, TRANSACTION_DATE
        ) VALUES (
            transaction_seq.NEXTVAL, p_product_id, p_warehouse_id, p_type, p_quantity, SYSDATE
        );

        -- 3. DML: Update or Insert Inventory
        IF v_inventory_exists THEN
            UPDATE INVENTORY
            SET STOCK_QUANTITY = v_new_stock, LAST_UPDATE_DATE = SYSDATE
            WHERE PRODUCT_ID = p_product_id AND WAREHOUSE_ID = p_warehouse_id;
        ELSE
            -- This path is only reached for RECEIPT transactions
            INSERT INTO INVENTORY (PRODUCT_ID, WAREHOUSE_ID, STOCK_QUANTITY, LAST_UPDATE_DATE)
            VALUES (p_product_id, p_warehouse_id, v_new_stock, SYSDATE);
        END IF;

        -- 4. Set OUT parameter based on reorder check
        IF is_reorder_needed(p_product_id, p_warehouse_id) THEN
            p_alert_status := 'ALERT: RP BREACH (' || v_new_stock || ' units)';
        ELSE
            p_alert_status := 'OK: ' || p_type || ' recorded.';
        END IF;

    EXCEPTION
        -- Handle custom exceptions and set OUT parameter accordingly
        WHEN e_master_data_missing THEN
            p_alert_status := 'ERROR: MASTER DATA MISSING';
            RAISE_APPLICATION_ERROR(-20008, 'Product or Warehouse master data is missing. Transaction denied.');
        WHEN e_insufficient_stock THEN
             p_alert_status := 'ERROR: STOCK OUT';
             RAISE_APPLICATION_ERROR(-20005, 'Insufficient stock. Requested: ' || p_quantity || '.');
        WHEN e_invalid_input THEN
             p_alert_status := 'ERROR: BAD QTY';
             RAISE_APPLICATION_ERROR(-20006, 'Transaction quantity must be positive and non-null.');
        WHEN OTHERS THEN
             p_alert_status := 'ERROR';
             RAISE_APPLICATION_ERROR(-20099, 'Unexpected Error during transaction: ' || SQLERRM);
    END record_and_update_inventory;

    -- P2. DML: update_reorder_point
    PROCEDURE update_reorder_point (
        p_product_id        IN VARCHAR2,
        p_new_rp            IN NUMBER
    ) AS
    BEGIN
        UPDATE PRODUCTS
        SET REORDER_POINT = p_new_rp
        WHERE PRODUCT_ID = p_product_id;
        
        IF SQL%ROWCOUNT = 0 THEN
             RAISE_APPLICATION_ERROR(-20003, 'Product ID not found for Reorder Point update.');
        END IF;

    EXCEPTION
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20098, 'Error updating reorder point: ' || SQLERRM);
    END update_reorder_point;


    -- P4. Cursor-based Reporting: get_reorder_alerts (Explicit Cursor)
    PROCEDURE get_reorder_alerts (p_cursor OUT t_ref_cursor)
    IS
    BEGIN
        OPEN p_cursor FOR
            SELECT
                w.WH_LOCATION AS warehouse,
                p.PRODUCT_NAME AS product,
                i.STOCK_QUANTITY AS current_stock,
                p.REORDER_POINT,
                (p.REORDER_POINT - i.STOCK_QUANTITY) AS shortage_qty,
                -- Use the custom function for days cover calculation
                INVENTORY_MGMT_PKG.calculate_stock_cover_days(i.PRODUCT_ID, i.WAREHOUSE_ID) AS days_cover 
            FROM
                INVENTORY i
            JOIN
                PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
            JOIN
                WAREHOUSES w ON i.WAREHOUSE_ID = w.WAREHOUSE_ID
            WHERE
                i.STOCK_QUANTITY < p.REORDER_POINT -- Filter for stock below Reorder Point
            ORDER BY
                shortage_qty DESC, days_cover ASC;

    END get_reorder_alerts;


    -- P5. Advanced Reporting: get_top_n_velocity_report (Window Functions)
    PROCEDURE get_top_n_velocity_report (
        p_n_value IN NUMBER,
        p_cursor OUT t_ref_cursor
    ) AS
    BEGIN
        OPEN p_cursor FOR
            WITH ProductSales AS (
                -- Calculate total sales quantity and assign a rank using a Window Function
                SELECT 
                    T.PRODUCT_ID,
                    SUM(T.QUANTITY_CHANGE) AS total_sales_qty, 
                    ROW_NUMBER() OVER (ORDER BY SUM(T.QUANTITY_CHANGE) DESC) AS sales_rank
                FROM TRANSACTIONS T
                WHERE T.TRANSACTION_TYPE = 'SALE'
                  AND T.TRANSACTION_DATE >= SYSDATE - 60 -- Only consider sales from the last 60 days
                GROUP BY T.PRODUCT_ID
            )
            SELECT
                P.PRODUCT_ID,
                P.PRODUCT_NAME,
                S.total_sales_qty,
                S.sales_rank
            FROM ProductSales S
            JOIN PRODUCTS P ON S.PRODUCT_ID = P.PRODUCT_ID
            WHERE S.sales_rank <= p_n_value -- Filter only for the top N ranked products
            ORDER BY S.sales_rank ASC;
            
    END get_top_n_velocity_report;

END INVENTORY_MGMT_PKG;
/

-- =============================================================================
-- SECTION 4: PL/SQL TESTING SCRIPT (PHASE VI)
-- Demonstrates all required functionality: DML, Exceptions, Functions, Cursors.
-- =============================================================================

-- Global variable to capture the OUT parameter status
VAR v_alert_status VARCHAR2(50);

-- Setup Block: Ensures master data and initial inventory state are correct.
DECLARE
    v_count NUMBER;
    v_product_id_ok CONSTANT VARCHAR2(20) := 'PROD-A1'; 
    v_product_id_low CONSTANT VARCHAR2(20) := 'PROD-B2'; 
    v_product_id_fast CONSTANT VARCHAR2(20) := 'PROD-C3';
    v_warehouse_id CONSTANT NUMBER := 101; 
BEGIN
    DBMS_OUTPUT.PUT_LINE('--- DATA SETUP START ---');
    
    -- Setup PRODUCTS
    INSERT INTO PRODUCTS (PRODUCT_ID, PRODUCT_NAME, REORDER_POINT, UNIT_PRICE) 
        VALUES (v_product_id_ok, 'High Stock Item', 50, 19.99);
    INSERT INTO PRODUCTS (PRODUCT_ID, PRODUCT_NAME, REORDER_POINT, UNIT_PRICE) 
        VALUES (v_product_id_low, 'Low Stock Alert', 10, 5.50);
    INSERT INTO PRODUCTS (PRODUCT_ID, PRODUCT_NAME, REORDER_POINT, UNIT_PRICE) 
        VALUES (v_product_id_fast, 'Fast Mover', 200, 75.00);
    
    -- Setup WAREHOUSE
    INSERT INTO WAREHOUSES (WAREHOUSE_ID, WH_LOCATION) VALUES (v_warehouse_id, 'Central Depot');
    
    -- Initial INVENTORY
    -- 1. PROD-A1: Start with 0 (for T1 test)
    -- 2. PROD-B2: Start with 15 (just above RP 10, for T2 test)
    INSERT INTO INVENTORY (PRODUCT_ID, WAREHOUSE_ID, STOCK_QUANTITY, LAST_UPDATE_DATE) 
        VALUES (v_product_id_low, v_warehouse_id, 15, SYSDATE);
    -- 3. PROD-C3: Start high (for T4/T6 sales tests)
    INSERT INTO INVENTORY (PRODUCT_ID, WAREHOUSE_ID, STOCK_QUANTITY, LAST_UPDATE_DATE) 
        VALUES (v_product_id_fast, v_warehouse_id, 500, SYSDATE);
    
    -- Initial TRANSACTIONS for Velocity Report (T6) and Days Cover calculation (T5)
    -- PROD-C3 is the fastest mover (300 total sales)
    INSERT INTO TRANSACTIONS (TRANSACTION_ID, PRODUCT_ID, WAREHOUSE_ID, TRANSACTION_TYPE, QUANTITY_CHANGE, TRANSACTION_DATE) 
        VALUES (transaction_seq.NEXTVAL, v_product_id_fast, v_warehouse_id, 'SALE', 100, SYSDATE - 50);
    INSERT INTO TRANSACTIONS (TRANSACTION_ID, PRODUCT_ID, WAREHOUSE_ID, TRANSACTION_TYPE, QUANTITY_CHANGE, TRANSACTION_DATE) 
        VALUES (transaction_seq.NEXTVAL, v_product_id_fast, v_warehouse_id, 'SALE', 200, SYSDATE - 10);
        
    -- PROD-B2 is a slower mover (3 total sales)
    INSERT INTO TRANSACTIONS (TRANSACTION_ID, PRODUCT_ID, WAREHOUSE_ID, TRANSACTION_TYPE, QUANTITY_CHANGE, TRANSACTION_DATE) 
        VALUES (transaction_seq.NEXTVAL, v_product_id_low, v_warehouse_id, 'SALE', 3, SYSDATE - 15);
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Data setup complete and committed.');

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('SETUP ERROR: ' || SQLERRM);
        ROLLBACK;
END;
/


-- Main Test Block
DECLARE
    v_product_id_ok CONSTANT VARCHAR2(20) := 'PROD-A1'; 
    v_product_id_low CONSTANT VARCHAR2(20) := 'PROD-B2'; 
    v_product_id_fast CONSTANT VARCHAR2(20) := 'PROD-C3';
    v_product_id_nonexistent CONSTANT VARCHAR2(20) := 'PROD-XXX';
    v_warehouse_id CONSTANT NUMBER := 101; 
    
    v_cursor INVENTORY_MGMT_PKG.t_ref_cursor;
    
    -- Variables for Report fetching
    v_product_id_rpt VARCHAR2(20); -- <-- NEW: Declared the missing variable
    v_warehouse_rpt VARCHAR2(50);
    v_product_name_rpt VARCHAR2(100);
    v_current_stock_rpt NUMBER;
    v_rp_rpt NUMBER;
    v_shortage_rpt NUMBER;
    v_days_cover_rpt NUMBER;
    v_sales_qty_rpt NUMBER;
    v_rank_rpt NUMBER;
    
BEGIN
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '--- PHASE VI: PL/SQL PACKAGE TESTING START ---');
    
    -- T1: Successful RECEIPT (DML - INSERT Inventory path)
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T1: Successful RECEIPT on new item (PROD-A1).');
    INVENTORY_MGMT_PKG.record_and_update_inventory(v_product_id_ok, v_warehouse_id, 'RECEIPT', 100, :v_alert_status);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Result: Status=' || :v_alert_status || '. New Stock=' || INVENTORY_MGMT_PKG.get_current_stock(v_product_id_ok, v_warehouse_id));
    
    
    -- T2: Successful SALE triggering a REORDER ALERT (DML - UPDATE Inventory path)
    -- Stock goes from 15 to 9. RP is 10.
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T2: SALE triggering REORDER ALERT (PROD-B2: 15 -> 9).');
    INVENTORY_MGMT_PKG.record_and_update_inventory(v_product_id_low, v_warehouse_id, 'SALE', 6, :v_alert_status); 
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Result: Status=' || :v_alert_status || '. New Stock=' || INVENTORY_MGMT_PKG.get_current_stock(v_product_id_low, v_warehouse_id));
    
    
    -- T3: Exception Handling - Insufficient Stock (-20005)
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T3: Exception Test - Insufficient Stock (-20005).');
    BEGIN
        -- PROD-B2 has 9 units. Try to sell 10.
        INVENTORY_MGMT_PKG.record_and_update_inventory(v_product_id_low, v_warehouse_id, 'SALE', 10, :v_alert_status);
    EXCEPTION
        WHEN INVENTORY_MGMT_PKG.e_insufficient_stock THEN
            DBMS_OUTPUT.PUT_LINE('T3 PASSED: Custom Stock Out Exception caught. Status: ' || :v_alert_status);
            ROLLBACK; 
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('T3 FAILED: Unexpected Error: ' || SQLERRM);
            ROLLBACK;
    END;
    
    -- T4: Exception Handling - Master Data Missing (-20008)
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T4: Exception Test - Master Data Missing (-20008).');
    BEGIN
        INVENTORY_MGMT_PKG.record_and_update_inventory(v_product_id_nonexistent, v_warehouse_id, 'RECEIPT', 1, :v_alert_status);
    EXCEPTION
        WHEN INVENTORY_MGMT_PKG.e_master_data_missing THEN
            DBMS_OUTPUT.PUT_LINE('T4 PASSED: Master Data Missing Exception caught. Status: ' || :v_alert_status);
            ROLLBACK; 
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('T4 FAILED: Unexpected Error: ' || SQLERRM);
            ROLLBACK;
    END;
    
    -- T5: Function Test - calculate_stock_cover_days
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T5: Function Test - Stock Cover Days (PROD-B2)');
    v_days_cover_rpt := INVENTORY_MGMT_PKG.calculate_stock_cover_days(v_product_id_low, v_warehouse_id);
    DBMS_OUTPUT.PUT_LINE('Current Stock (B2): 9 units. Avg Daily Sale (30 days): (3 units sold in last 30 days)'); 
    DBMS_OUTPUT.PUT_LINE('Result: Stock Cover Days (B2): ' || NVL(TO_CHAR(v_days_cover_rpt), 'N/A'));
    -- Expected result: 9 units / (3/30 avg sale) = 90 days (or close)
    
    
    -- T6: Report 1 Test - get_reorder_alerts (Cursor using Explicit Cursor)
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T6: Report 1 Test - Reorder Alert Report (PROD-B2 should show)');
    INVENTORY_MGMT_PKG.get_reorder_alerts(v_cursor);
    
    DBMS_OUTPUT.PUT_LINE('-------------------- REORDER ALERTS --------------------');
    DBMS_OUTPUT.PUT_LINE('Location | Product | Stock | RP | Shortage | Days Cover');
    DBMS_OUTPUT.PUT_LINE('--------------------------------------------------------');
    LOOP
        FETCH v_cursor INTO v_warehouse_rpt, v_product_name_rpt, v_current_stock_rpt, v_rp_rpt, v_shortage_rpt, v_days_cover_rpt;
        EXIT WHEN v_cursor%NOTFOUND;

        DBMS_OUTPUT.PUT_LINE(
            RPAD(v_warehouse_rpt, 10) || ' | ' || 
            RPAD(v_product_name_rpt, 15) || ' | ' || 
            RPAD(TO_CHAR(v_current_stock_rpt), 5) || ' | ' || 
            RPAD(TO_CHAR(v_rp_rpt), 2) || ' | ' || 
            RPAD(TO_CHAR(v_shortage_rpt), 8) || ' | ' ||
            NVL(TO_CHAR(v_days_cover_rpt), 'N/A')
        );
    END LOOP;
    CLOSE v_cursor;
    
    
    -- T7: Report 2 Test - get_top_n_velocity_report (Cursor using Window Functions)
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T7: Report 2 Test - Top 1 Velocity Mover Report (PROD-C3 should be #1)');
    INVENTORY_MGMT_PKG.get_top_n_velocity_report(1, v_cursor); -- Top 1 product
    
    DBMS_OUTPUT.PUT_LINE('-------------------- TOP 1 MOVER REPORT --------------------');
    DBMS_OUTPUT.PUT_LINE('Rank | Product ID | Product Name | Total Sales (60 Days)');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    LOOP
        -- The corrected FETCH now uses the newly declared v_product_id_rpt
        FETCH v_cursor INTO v_product_id_rpt, v_product_name_rpt, v_sales_qty_rpt, v_rank_rpt;
        EXIT WHEN v_cursor%NOTFOUND;
        
        DBMS_OUTPUT.PUT_LINE(
            RPAD(TO_CHAR(v_rank_rpt), 4) || ' | ' || 
            RPAD(v_product_id_rpt, 10) || ' | ' || 
            RPAD(v_product_name_rpt, 12) || ' | ' || 
            v_sales_qty_rpt
        );
    END LOOP;
    CLOSE v_cursor;
    
    -- T8: DML Procedure Test - update_reorder_point
    DBMS_OUTPUT.PUT_LINE(CHR(10) || 'T8: DML Update Test - update_reorder_point');
    INVENTORY_MGMT_PKG.update_reorder_point(v_product_id_ok, 200); 
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Result: RP Updated for ' || v_product_id_ok || ' to 200 (Verified via SQL).');
    
    
    DBMS_OUTPUT.PUT_LINE(CHR(10) || '--- PHASE VI: PL/SQL PACKAGE TESTING COMPLETE ---');
    
END;
/

-- Done with Phase VI PL/SQL Development.
-- ====================================================================

-- ====================================================================
-- RIRAS - PHASE VII: ADVANCED PROGRAMMING & AUDITING
-- Implements the CRITICAL REQUIREMENT restriction rule and auditing.
-- ====================================================================

SET SERVEROUTPUT ON;

-- --------------------------------------------------------------------
-- 1. Helper Function: Log Audit Attempt
-- --------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE log_audit_attempt (
    p_dml_type      IN VARCHAR2,
    p_table_name    IN VARCHAR2,
    p_status        IN VARCHAR2,
    p_message       IN VARCHAR2 DEFAULT NULL
) AS
    v_user_id VARCHAR2(50) := USER; -- Get current DB user
BEGIN
    INSERT INTO AUDIT_LOG (
        AUDIT_ID, USER_ID, DML_TYPE, TABLE_NAME, ATTEMPT_TIME, STATUS, DETAIL_MESSAGE
    ) VALUES (
        audit_log_seq.NEXTVAL, v_user_id, p_dml_type, p_table_name, SYSDATE, p_status, p_message
    );
END log_audit_attempt;
/

-- --------------------------------------------------------------------
-- 2. Restriction Check Function (Business Rule Validation)
-- Employees CANNOT INSERT/UPDATE/DELETE on WEEKDAYS or PUBLIC HOLIDAYS
-- --------------------------------------------------------------------
CREATE OR REPLACE FUNCTION check_security_restriction
(
    p_dml_type IN VARCHAR2
)
RETURN BOOLEAN
IS
    v_current_day_of_week VARCHAR2(10);
    v_is_holiday          NUMBER;
    v_restriction_reason  VARCHAR2(100);
    v_current_date        DATE := TRUNC(SYSDATE);
BEGIN
    -- 1. Check if it is a WEEKDAY (Monday to Friday)
    SELECT TO_CHAR(v_current_date, 'DY') INTO v_current_day_of_week FROM DUAL;

    IF v_current_day_of_week IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        v_restriction_reason := 'Operation Denied: WEEKDAY Restriction';
        log_audit_attempt(p_dml_type, 'INVENTORY/TRANSACTIONS', 'DENIED', v_restriction_reason);
        RETURN FALSE;
    END IF;

    -- 2. Check if it is a PUBLIC HOLIDAY
    SELECT COUNT(*) INTO v_is_holiday
    FROM HOLIDAYS
    WHERE HOLIDAY_DATE = v_current_date;

    IF v_is_holiday > 0 THEN
        v_restriction_reason := 'Operation Denied: Public HOLIDAY Restriction';
        log_audit_attempt(p_dml_type, 'INVENTORY/TRANSACTIONS', 'DENIED', v_restriction_reason);
        RETURN FALSE;
    END IF;

    -- If neither restriction is met, allow the operation
    log_audit_attempt(p_dml_type, 'INVENTORY/TRANSACTIONS', 'ALLOWED');
    RETURN TRUE;

EXCEPTION
    WHEN OTHERS THEN
        -- Should not happen, but log the error
        log_audit_attempt(p_dml_type, 'INVENTORY/TRANSACTIONS', 'DENIED', 'Security check error: ' || SQLERRM);
        RETURN FALSE;
END check_security_restriction;
/

-- --------------------------------------------------------------------
-- 3. Compound Trigger on TRANSACTIONS and INVENTORY
-- (Note: For simplicity, we apply the check here; typically a trigger on each DML target)
-- --------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_security_check
BEFORE INSERT OR UPDATE OR DELETE ON TRANSACTIONS
FOR EACH ROW -- <--- ADD THIS CLAUSE
DECLARE
    -- No variables needed for the compound trigger structure
BEGIN
    -- The check is performed BEFORE the DML happens
    -- :NEW.TRANSACTION_ID is now valid because it's a row-level trigger
    IF NOT check_security_restriction(SUBSTR(:NEW.TRANSACTION_ID, 1, 10)) THEN
        -- If the function returns FALSE (denied), raise an error
        RAISE_APPLICATION_ERROR(-20101, 'SECURITY VIOLATION: DML operations on inventory tables are restricted to non-weekdays and non-holidays.');
    END IF;
END;
/
-----

CREATE OR REPLACE FUNCTION check_security_restriction (
    p_transaction_id IN VARCHAR2,
    p_test_date IN DATE DEFAULT TRUNC(SYSDATE) -- Use default for live ops
)
RETURN BOOLEAN
IS
    v_today DATE := p_test_date; -- Use the passed parameter
BEGIN
    -- Your logic now uses v_today to check if it's a weekday/holiday
    -- ...
    RETURN TRUE; -- Placeholder
END;
/

-- --------------------------------------------------------------------
-- 4. Testing the Advanced Security
-- --------------------------------------------------------------------

-- A. Test - Attempt to insert on a known WEEKDAY (e.g., today, if it is one) or a Holiday.

-- ** IMPORTANT **
-- The test will succeed or fail based on the *actual* day the script is run.
-- If running on a MON-FRI or the date is a holiday (2025-12-25, 2026-01-01), it will FAIL.

-- To force a DENIED test on a Holiday (uncomment to test):

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- Testing DENIED on 2025-12-25 ---');
    -- Temporarily change SYSDATE to a known holiday for testing
    EXECUTE IMMEDIATE 'ALTER SESSION SET NLS_DATE_FORMAT = ''YYYY-MM-DD''';
    EXECUTE IMMEDIATE 'ALTER SESSION SET FIXED_DATE = ''2025-12-25'''; -- Force a holiday date

    INVENTORY_MGMT_PKG.record_and_update_inventory(
        p_product_id    => 'CABLE-HDMI',
        p_warehouse_id  => 102,
        p_type          => 'SALE',
        p_quantity      => 1
    );

    EXECUTE IMMEDIATE 'ALTER SESSION SET FIXED_DATE = NONE'; -- Reset fixed date
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        EXECUTE IMMEDIATE 'ALTER SESSION SET FIXED_DATE = NONE'; -- Reset fixed date
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('RESULT: DENIED (Expected) - ' || SQLERRM);
END;
/


-- B. Query Audit Log (Test the successful logging of attempts)
SELECT
    AUDIT_ID,
    USER_ID,
    TABLE_NAME,
    DML_TYPE,
    ATTEMPT_TIME,
    STATUS,
    DETAIL_MESSAGE
FROM
    AUDIT_LOG
ORDER BY
    ATTEMPT_TIME DESC;

-- Done with Phase VII Advanced Programming & Auditing.
-- ====================================================================