CREATE DATABASE buoi10_kha_2;

-- 1. Tạo bảng khách hàng
CREATE TABLE customers
(
    id           SERIAL PRIMARY KEY,
    name         VARCHAR(100)   NOT NULL,
    credit_limit DECIMAL(10, 2) NOT NULL
);

-- 2. Tạo bảng đơn hàng
CREATE TABLE orders
(
    id           SERIAL PRIMARY KEY,
    customer_id  INT REFERENCES customers (id),
    order_amount DECIMAL(10, 2) NOT NULL
);


CREATE OR REPLACE FUNCTION check_credit_limit()
    RETURNS TRIGGER AS
$$
DECLARE
    v_credit_limit  DECIMAL(10, 2);
    v_current_spent DECIMAL(10, 2);

BEGIN
    SELECT credit_limit
    INTO v_credit_limit
    FROM customers
    WHERE id = NEW.customer_id;
    -- 2. Tính tổng số tiền khách hàng này ĐÃ CHI TIÊU cho các đơn hàng trước đó
    -- Sử dụng COALESCE để nếu chưa có đơn hàng nào thì mặc định trả về 0
    SELECT COALESCE(SUM(order_amount), 0)
    INTO v_current_spent
    FROM orders
    WHERE customer_id = NEW.customer_id;
    -- 3. Kiểm tra xem (Số tiền đã chi + Số tiền đơn hàng mới) có vượt hạn mức không
    IF (v_current_spent + NEW.order_amount) > v_credit_limit THEN
        -- Nếu vượt quá, đưa ra thông báo lỗi và ngăn chặn hành động Insert
        RAISE EXCEPTION 'Khách hàng (ID: %) đã vượt quá hạn mức tín dụng! Hạn mức còn lại: %, Đơn hàng mới: %',
            NEW.customer_id,
            (v_credit_limit - v_current_spent),
            NEW.order_amount;
    END IF;
    RETURN new;

END;
$$
    LANGUAGE plpgsql;

CREATE TRIGGER trg_check_credit
    BEFORE INSERT
    ON orders
    FOR EACH ROW
EXECUTE FUNCTION check_credit_limit();

INSERT INTO customers (name, credit_limit)
VALUES ('Nguyễn Văn A', 10000.00), -- Hạn mức 10,000
       ('Trần Thị B', 5000.00);
-- Hạn mức 5,000


-- Khách hàng A (Hạn mức 10,000) mua đơn hàng đầu tiên giá trị 4,000 -> Thành công
INSERT INTO orders (customer_id, order_amount)
VALUES (1, 4000.00);

-- Khách hàng A tiếp tục mua đơn hàng thứ hai giá trị 3,500 (Tổng = 7,500 < 10,000) -> Thành công
INSERT INTO orders (customer_id, order_amount)
VALUES (1, 3500.00);

-- Kiểm tra lại bảng orders xem dữ liệu đã được thêm chưa
SELECT *
FROM orders;

INSERT INTO orders (customer_id, order_amount) VALUES (1, 3000.00);
INSERT INTO orders (customer_id, order_amount) VALUES (2, 6000.00);