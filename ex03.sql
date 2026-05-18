-- =============================================
-- Cấu trúc bảng tham chiếu
-- =============================================
CREATE TABLE IF NOT EXISTS Medicines (
    medicine_id   INT PRIMARY KEY,
    medicine_name VARCHAR(100),
    unit_price    DECIMAL(10,2),
    stock         INT
);

CREATE TABLE IF NOT EXISTS PatientDebts (
    patient_id  INT PRIMARY KEY,
    total_debt  DECIMAL(12,2) DEFAULT 0
);

-- =============================================
-- Stored Procedure
-- =============================================
DELIMITER //

DROP PROCEDURE IF EXISTS DispenseMedicine //

CREATE PROCEDURE DispenseMedicine(
    IN  p_patient_id   INT,
    IN  p_medicine_id  INT,
    IN  p_quantity     INT,
    OUT p_message      VARCHAR(255)
)
BEGIN
    -- Biến cục bộ
    DECLARE v_stock      INT;
    DECLARE v_unit_price DECIMAL(10,2);

    -- Bắt mọi lỗi SQL: rollback rồi thoát
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi: Đã xảy ra lỗi hệ thống, giao dịch bị hủy.';
    END;

    START TRANSACTION;

    -- Bước 1: Đọc tồn kho và đơn giá (LOCK FOR UPDATE để tránh race condition)
    SELECT stock, unit_price
    INTO   v_stock, v_unit_price
    FROM   Medicines
    WHERE  medicine_id = p_medicine_id
    FOR UPDATE;

    -- Bước 2: Kiểm tra tồn kho
    IF v_stock < p_quantity THEN
        ROLLBACK;
        SET p_message = 'Lỗi: Số lượng tồn kho không đủ';
    ELSE
        -- Bước 3: Trừ kho
        UPDATE Medicines
        SET    stock = stock - p_quantity
        WHERE  medicine_id = p_medicine_id;

        -- Bước 4: Cộng công nợ
        UPDATE PatientDebts
        SET    total_debt = total_debt + (p_quantity * v_unit_price)
        WHERE  patient_id = p_patient_id;

        COMMIT;
        SET p_message = 'Đã cấp phát thành công';
    END IF;

END //

DELIMITER ;