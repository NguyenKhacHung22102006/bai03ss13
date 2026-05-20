/*
Phân tích & Giải pháp
Đề xuất cấu trúc bảng Price_Changes_Log:
Bảng này cần lưu trữ chi tiết các thông tin thay đổi. Cấu trúc cơ bản bao gồm:
log_id: Khóa chính, tự động tăng.
medicine_id: Mã thuốc (để biết thuốc nào bị đổi giá).
old_price: Giá cũ.
new_price: Giá mới.
status: Trạng thái ('TĂNG GIÁ' hoặc 'GIẢM GIÁ').
difference: Số tiền chênh lệch.
changed_at: Thời gian thay đổi (mặc định lấy thời gian hệ thống).
Thời điểm kích hoạt Trigger:
Nên sử dụng BEFORE UPDATE.
Lý do: Chúng ta có một quy tắc kiểm soát dữ liệu đầu vào là chặn không cho phép lưu nếu giá mới <= 0. Trigger BEFORE UPDATE cho phép hệ thống kiểm tra đối tượng NEW trước khi lệnh ghi đè dữ liệu vào bảng thực sự diễn ra. Nhờ vậy, ta có thể dùng lệnh SIGNAL SQLSTATE để hủy giao dịch ngay lập tức nếu dữ liệu không hợp lệ.
*/
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(12, 2) NOT NULL,
    new_price DECIMAL(12, 2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    difference DECIMAL(12, 2) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
DELIMITER //
CREATE TRIGGER LogMedicinePriceChanges
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
    END IF;
    IF NEW.price > OLD.price THEN
        INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, status, difference)
        VALUES (OLD.medicine_id, OLD.price, NEW.price, 'TĂNG GIÁ', NEW.price - OLD.price);
    ELSEIF NEW.price < OLD.price THEN
        INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, status, difference)
        VALUES (OLD.medicine_id, OLD.price, NEW.price, 'GIẢM GIÁ', OLD.price - NEW.price);
    END IF;
END //
DELIMITER ;
-- Giá tăng từ 50000 lên 65000, Chênh lệch: 15000.
UPDATE Medicines 
SET price = 65000 
WHERE medicine_id = 'M01';

-- Giá giảm từ 100000 xuống 80000. Chênh lệch: 20000.
UPDATE Medicines 
SET price = 80000 
WHERE medicine_id = 'M02';

-- Chỉ cập nhật số lượng tồn kho (stock) hoặc sửa tên, không đụng đến giá.
UPDATE Medicines 
SET stock = stock + 50 
WHERE medicine_id = 'M01';

-- Cố tình nhập giá âm, Trigger sẽ chặn lại ngay lập tức.
UPDATE Medicines 
SET price = -5000 
WHERE medicine_id = 'M01';