DROP DATABASE IF EXISTS RikkeiClinicDB;
CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL,
    date_of_birth DATE
);

CREATE TABLE Employees (
    employee_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL,
    salary DECIMAL(18,2) NOT NULL
);

CREATE TABLE Appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_date DATETIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',

    FOREIGN KEY (patient_id)
        REFERENCES Patients(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES Employees(employee_id)
);


INSERT INTO Patients
(patient_id, full_name, phone, date_of_birth)
VALUES
(1, 'Nguyen Van An', '0901111222', '1990-05-15'),
(2, 'Tran Thi Binh', '0912222333', '1985-08-20'),
(3, 'Le Hoang Cuong', '0923333444', '2000-12-01'),
(4, 'Pham Gia Bao', '0934444555', '1998-03-11'),
(5, 'Vo Minh Chau', '0945555666', '1995-09-25');

INSERT INTO Employees
(employee_id, full_name, position, salary)
VALUES
(101, 'Dr. Hoang Minh', 'Doctor', 20000.00),
(102, 'Dr. Lan Anh', 'Doctor', 25000.00),
(103, 'Nurse Thu Ha', 'Nurse', 12000.00);

INSERT INTO Appointments
(appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES
(104, 1, 101, '2026-06-10 08:30:00', 'Pending'),
(105, 2, 102, '2026-06-11 09:00:00', 'Completed'),
(106, 3, 101, '2026-06-12 10:00:00', 'Cancelled'),
(107, 4, 102, '2026-06-13 11:00:00', 'Pending'),
(108, 5, 101, '2026-06-14 14:00:00', 'Pending'),
(109, 1, 102, '2026-06-15 15:00:00', 'Completed'),
(110, 2, 101, '2026-06-16 16:00:00', 'Pending');

-- TRIGGER CŨ BỊ LỖI

/*
Trigger này sai logic vì:
- Kiểm tra NEW.status
- Khi UPDATE Pending -> Completed
  thì NEW.status đã là 'Completed'
  nên hệ thống chặn luôn cả cập nhật hợp lệ
*/

DELIMITER //

CREATE TRIGGER PreventStatusRevert
BEFORE UPDATE ON Appointments
FOR EACH ROW
BEGIN

    -- LOGIC SAI
    IF NEW.status = 'Completed' THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Loi: Khong duoc phep thao tac tren lich kham nay!';

    END IF;

END //

DELIMITER ;

-- PHẦN A: PHÂN TÍCH LỖI

/*
Thử chuyển trạng thái:
Pending -> Completed
*/

UPDATE Appointments
SET status = 'Completed'
WHERE appointment_id = 104;

-- Kết quả:
-- ERROR 1644 (45000):
-- Loi: Khong duoc phep thao tac tren lich kham nay!


-- GIẢI THÍCH

/*
Phải dùng OLD.status.

Vì OLD lưu trạng thái trước khi UPDATE.
Nếu OLD.status = 'Completed'
nghĩa là lịch khám đã hoàn tất từ trước,
khi đó mới cần chặn thay đổi.
*/

-- PHẦN B: SỬA CHỮA TRIGGER

-- Xóa Trigger cũ

DROP TRIGGER IF EXISTS PreventStatusRevert;

-- TẠO TRIGGER MỚI ĐÚNG LOGIC

DELIMITER //

CREATE TRIGGER PreventStatusRevert
BEFORE UPDATE ON Appointments
FOR EACH ROW
BEGIN

    /*
    Nếu trạng thái cũ đã là Completed
    thì cấm chỉnh sửa tiếp
    */

    IF OLD.status = 'Completed' THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Loi: Khong duoc thay doi lich kham da Completed';

    END IF;

END //

DELIMITER ;

-- KIỂM THỬ TRIGGER MỚI

-- -------------------------------------
-- TEST 1
-- Pending -> Completed
-- HỢP LỆ
-- -------------------------------------

UPDATE Appointments
SET status = 'Completed'
WHERE appointment_id = 104;

-- Thành công


-- -------------------------------------
-- TEST 2
-- Completed -> Cancelled
-- BỊ CHẶN
-- -------------------------------------

UPDATE Appointments
SET status = 'Cancelled'
WHERE appointment_id = 105;

-- ERROR 1644 (45000):
-- Loi: Khong duoc thay doi lich kham da Completed


-- -------------------------------------
-- TEST 3
-- Completed -> Pending
-- BỊ CHẶN
-- -------------------------------------

UPDATE Appointments
SET status = 'Pending'
WHERE appointment_id = 109;

-- ERROR 1644 (45000):
-- Loi: Khong duoc thay doi lich kham da Completed

-- XEM DỮ LIỆU CUỐI CÙNG

SELECT
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
FROM Appointments
ORDER BY appointment_id;