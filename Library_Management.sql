-- WARNING: This script resets the LIBRARY database and deletes its existing contents.
-- Back up any data you need before running this script.
-- Recommended: MySQL 8.0.16 or later (CHECK constraints and window functions).
-- Run against a fresh LIBRARY schema; CREATE TABLE statements are not repeatable.

DROP DATABASE IF EXISTS LIBRARY;
CREATE DATABASE LIBRARY;
USE LIBRARY;
-- 1. TABLES (normalized relational design)
CREATE TABLE members (
    member_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    phone VARCHAR(20),
    member_type ENUM('Student','Faculty') NOT NULL DEFAULT 'Student',
    join_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(80) NOT NULL UNIQUE,
    parent_category_id INT NULL,
    CONSTRAINT fk_category_parent FOREIGN KEY (parent_category_id)
        REFERENCES categories(category_id) ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE suppliers (
    supplier_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_name VARCHAR(120) NOT NULL,
    contact_email VARCHAR(120) UNIQUE,
    phone VARCHAR(20)
);

CREATE TABLE books (
    book_id INT AUTO_INCREMENT PRIMARY KEY,
    isbn VARCHAR(20) NOT NULL UNIQUE,
    title VARCHAR(180) NOT NULL,
    author VARCHAR(120) NOT NULL,
    category_id INT NOT NULL,
    supplier_id INT NULL,
    publication_year YEAR,
    book_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT chk_book_price CHECK (book_price > 0),
    CONSTRAINT fk_book_category FOREIGN KEY (category_id)
        REFERENCES categories(category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_book_supplier FOREIGN KEY (supplier_id)
        REFERENCES suppliers(supplier_id) ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE book_copies (
    copy_id INT AUTO_INCREMENT PRIMARY KEY,
    book_id INT NOT NULL,
    barcode VARCHAR(40) NOT NULL UNIQUE,
    shelf_location VARCHAR(30) NULL,
    copy_condition ENUM('Good','Damaged','Lost') NOT NULL DEFAULT 'Good',
    is_available BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_copy_book FOREIGN KEY (book_id)
        REFERENCES books(book_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE loans (
    loan_id INT AUTO_INCREMENT PRIMARY KEY,
    member_id INT NOT NULL,
    copy_id INT NOT NULL,
    issue_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date DATE NOT NULL,
    return_date DATE NULL,
    renewal_count TINYINT NOT NULL DEFAULT 0,
    issued_by VARCHAR(100) NOT NULL DEFAULT 'Librarian',
    CONSTRAINT chk_renewal_count CHECK (renewal_count BETWEEN 0 AND 2),
    CONSTRAINT chk_due_date CHECK (due_date >= issue_date),
    CONSTRAINT fk_loan_member FOREIGN KEY (member_id)
        REFERENCES members(member_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_loan_copy FOREIGN KEY (copy_id)
        REFERENCES book_copies(copy_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE reservations (
    reservation_id INT AUTO_INCREMENT PRIMARY KEY,
    member_id INT NOT NULL,
    book_id INT NOT NULL,
    reservation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    queue_no INT NOT NULL,
    reservation_status ENUM('Waiting','Notified','Fulfilled','Cancelled') NOT NULL DEFAULT 'Waiting',
    notified_at DATETIME NULL,
    CONSTRAINT fk_res_member FOREIGN KEY (member_id)
        REFERENCES members(member_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_res_book FOREIGN KEY (book_id)
        REFERENCES books(book_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_res_queue UNIQUE (book_id, queue_no)
);

CREATE TABLE fines (
    fine_id INT AUTO_INCREMENT PRIMARY KEY,
    loan_id INT NOT NULL UNIQUE,
    fine_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    paid_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    paid_flag BOOLEAN NOT NULL DEFAULT FALSE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_fine_amount CHECK (fine_amount >= 0),
    CONSTRAINT chk_paid_amount CHECK (paid_amount >= 0 AND paid_amount <= fine_amount),
    CONSTRAINT fk_fine_loan FOREIGN KEY (loan_id)
        REFERENCES loans(loan_id) ON UPDATE CASCADE ON DELETE RESTRICT
);


    CREATE TABLE fine_payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    fine_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment_mode ENUM('Cash','UPI','Card') NOT NULL,
    CONSTRAINT chk_payment_amount CHECK (amount > 0),
    CONSTRAINT fk_payment_fine FOREIGN KEY (fine_id)
        REFERENCES fines(fine_id) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE copy_audit (
audit_id INT AUTO_INCREMENT PRIMARY KEY,
    copy_id INT NOT NULL,
    old_condition VARCHAR(20),
    new_condition VARCHAR(20),
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changed_by VARCHAR(100) NOT NULL DEFAULT 'System',
    CONSTRAINT fk_audit_copy FOREIGN KEY (copy_id)
        REFERENCES book_copies(copy_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE reservation_audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    reservation_id INT NOT NULL,
    member_id INT NOT NULL,
    book_id INT NOT NULL,
    queue_no INT NOT NULL,
    logged_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. SAMPLE DATA
INSERT INTO categories (category_name, parent_category_id) VALUES
('Science',NULL),('Literature',NULL),('Technology',NULL),('Physics',1),
('Optics',4),('Fiction',2),('Computer Science',3);

INSERT INTO suppliers (supplier_name,contact_email,phone) VALUES
('Knowledge Distributors','sales@knowledge.example','9000000001'),
('Bright Books Pvt Ltd','orders@brightbooks.example','9000000002'),
('Global Book House', 'sales@globalbooks.example', '9000000003'),
('Academic Publications', 'orders@academicpub.example', '9000000004'),
('New Era Publishers', 'info@newera.example', '9000000005'),
('Classic Reads Distributors', 'contact@classicreads.example', '9000000006'),
('Digital Knowledge Suppliers', 'sales@digitalknowledge.example', '9000000007');

INSERT INTO members (full_name,email,phone,member_type,join_date) VALUES
('Aarav Kumar','aarav@example.com','9876500001','Student','2025-01-10'),
('Meera Sharma','meera@example.com','9876500002','Student','2025-02-12'),
('Rohan Verma','rohan@example.com','9876500003','Faculty','2024-06-01'),
('Sana Reddy','sana@example.com','9876500004','Student','2025-03-15'),
('Kiran Rao','kiran@example.com','9876500005','Faculty','2024-08-20'),
('Diya Patel','diya@example.com','9876500006','Student','2025-04-01');

INSERT INTO books (isbn,title,author,category_id,supplier_id,publication_year,book_price) VALUES
('9780000000001','Introduction to Physics','A. Sen',4,1,2021,450.00),
('9780000000002','Modern Optics','R. Gupta',5,1,2022,600.00),
('9780000000003','Database Systems','C. Thomas',7,2,2020,750.00),
('9780000000004','Learning SQL','A. Sharma',7,2,2023,550.00),
('9780000000005','The Silent River','M. Rao',6,1,2019,300.00),
('9780000000006','World Literature','P. Das',2,1,2018,400.00),
('9780000000007','Applied Science','N. Iyer',1,2,2024,500.00);

INSERT INTO book_copies (book_id,barcode,shelf_location,copy_condition,is_available) VALUES
(1,'BC1001','A-01','Good',TRUE),(1,'BC1002','A-01','Good',TRUE),
(2,'BC2001','A-02','Good',TRUE),(2,'BC2002','A-02','Good',TRUE),
(3,'BC3001','B-01','Good',TRUE),(3,'BC3002','B-01','Good',TRUE),
(4,'BC4001','B-02','Good',TRUE),(5,'BC5001','C-01','Good',TRUE),
(6,'BC6001','C-02','Good',TRUE),(7,'BC7001','A-03','Good',TRUE);

-- Seed historical loans. These rows are inserted before triggers are created.
INSERT INTO loans (member_id,copy_id,issue_date,due_date,return_date,renewal_count) VALUES
(1,1,'2026-01-01','2026-01-15','2026-01-14',0),
(1,3,'2026-02-01','2026-02-15','2026-02-20',0),
(2,5,'2026-03-01','2026-03-15','2026-03-15',0),
(3,7,'2026-04-01','2026-04-15','2026-04-12',0),
(4,8,'2026-05-01','2026-05-15','2026-05-18',0),
(5,9,'2026-06-01','2026-06-15','2026-06-14',0),
(2,2,'2026-07-01','2026-07-15',NULL,0),
(1,4,'2026-07-02','2026-07-16',NULL,0),
(3,6,'2026-07-03','2026-07-17',NULL,0);

UPDATE book_copies SET is_available = FALSE WHERE copy_id IN (2,4,6);

INSERT INTO reservations (member_id,book_id,queue_no,reservation_status) VALUES
(4,1,1,'Waiting'),(6,1,2,'Waiting'),(2,3,1,'Waiting');

-- 3. STORED FUNCTIONS
DELIMITER //

CREATE FUNCTION fn_calc_fine(p_due_date DATE, p_return_date DATE)
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    DECLARE v_late_days INT DEFAULT 0;
    SET v_late_days = GREATEST(DATEDIFF(p_return_date,p_due_date),0);
    RETURN v_late_days * 2.00;
END //

DELIMITER //
CREATE FUNCTION fn_active_loans(p_member_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;
    SELECT COUNT(*) INTO v_count
    FROM loans
    WHERE member_id = p_member_id AND return_date IS NULL;
    RETURN v_count;
END //

DELIMITER ;

-- 4. TRIGGERS (7)
DELIMITER //

CREATE TRIGGER trg_loan_before_insert
BEFORE INSERT ON loans
FOR EACH ROW
BEGIN
    DECLARE v_limit INT DEFAULT 3;
    DECLARE v_active INT DEFAULT 0;
    DECLARE v_available BOOLEAN DEFAULT FALSE;
    DECLARE v_member_active BOOLEAN DEFAULT FALSE;

    SELECT IF(member_type='Faculty',8,3), is_active
      INTO v_limit, v_member_active
    FROM members WHERE member_id = NEW.member_id;

    IF v_member_active = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inactive members cannot borrow books';
    END IF;

    SELECT COUNT(*) INTO v_active
    FROM loans WHERE member_id = NEW.member_id AND return_date IS NULL;

    IF v_active >= v_limit THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan limit reached for this member';
    END IF;

    SELECT is_available INTO v_available
    FROM book_copies WHERE copy_id = NEW.copy_id;

    IF v_available = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This book copy is not available';
    END IF;
END //

DELIMITER //
CREATE TRIGGER trg_loan_after_insert
AFTER INSERT ON loans
FOR EACH ROW
BEGIN
    UPDATE book_copies SET is_available = FALSE
    WHERE copy_id = NEW.copy_id;
END //

DELIMITER //
CREATE TRIGGER trg_loan_before_update
BEFORE UPDATE ON loans
FOR EACH ROW
BEGIN
    IF NEW.renewal_count > 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A loan can be renewed only twice';
    END IF;

    IF NEW.renewal_count > OLD.renewal_count AND EXISTS (
        SELECT 1 FROM reservations r
        JOIN book_copies bc ON bc.book_id = r.book_id
        WHERE bc.copy_id = OLD.copy_id AND r.reservation_status IN ('Waiting','Notified')
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reserved books cannot be renewed';
    END IF;
END //
  
 DELIMITER //
CREATE TRIGGER trg_loan_after_update
AFTER UPDATE ON loans
FOR EACH ROW
BEGIN
    DECLARE v_book_id INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_fine DECIMAL(10,2);
    DECLARE v_reservation_id INT;

    IF OLD.return_date IS NULL AND NEW.return_date IS NOT NULL THEN
        UPDATE book_copies SET is_available = TRUE WHERE copy_id = NEW.copy_id;

        SELECT bc.book_id,b.book_price INTO v_book_id,v_price
        FROM book_copies bc JOIN books b ON b.book_id=bc.book_id
        WHERE bc.copy_id=NEW.copy_id;

        SET v_fine = LEAST(fn_calc_fine(NEW.due_date,NEW.return_date),v_price);

        IF v_fine > 0 THEN
            INSERT INTO fines (loan_id,fine_amount,paid_amount,paid_flag)
            VALUES (NEW.loan_id,v_fine,0,FALSE)
            ON DUPLICATE KEY UPDATE fine_amount=GREATEST(fine_amount,v_fine);
        END IF;

        SELECT reservation_id INTO v_reservation_id
        FROM reservations
        WHERE book_id=v_book_id AND reservation_status='Waiting'
        ORDER BY queue_no LIMIT 1;

        IF v_reservation_id IS NOT NULL THEN
            UPDATE reservations
            SET reservation_status='Notified', notified_at=NOW()
            WHERE reservation_id=v_reservation_id;
        END IF;
    END IF;
END //

DELIMITER //
CREATE TRIGGER trg_reservation_after_insert
AFTER INSERT ON reservations
FOR EACH ROW
BEGIN
    INSERT INTO reservation_audit (reservation_id,member_id,book_id,queue_no)
    VALUES (NEW.reservation_id,NEW.member_id,NEW.book_id,NEW.queue_no);
END //

DELIMITER //
CREATE TRIGGER trg_member_before_delete
BEFORE DELETE ON members
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM fines f
        JOIN loans l ON l.loan_id=f.loan_id
        WHERE l.member_id=OLD.member_id AND f.paid_flag=FALSE
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot delete member: unpaid fines exist. Mark member inactive instead';
    END IF;
END //

DELIMITER //
CREATE TRIGGER trg_copy_after_update
AFTER UPDATE ON book_copies
FOR EACH ROW
BEGIN
    IF OLD.copy_condition <> NEW.copy_condition THEN
        INSERT INTO copy_audit(copy_id,old_condition,new_condition)
        VALUES(NEW.copy_id,OLD.copy_condition,NEW.copy_condition);
    END IF;
END //

DELIMITER ;

-- Backfill fines for historical loans returned after their due dates.
-- The loans were inserted before the return trigger was created, so the
-- trigger did not generate these fines automatically.
INSERT INTO fines (loan_id, fine_amount, paid_amount, paid_flag)
SELECT loan_id,
       LEAST(fn_calc_fine(due_date, return_date), b.book_price),
       0,
       FALSE
FROM loans l
JOIN book_copies bc ON bc.copy_id = l.copy_id
JOIN books b ON b.book_id = bc.book_id
WHERE l.return_date IS NOT NULL
  AND l.return_date > l.due_date;

-- Backfill audit entries for reservations inserted before the audit trigger.
INSERT INTO reservation_audit (reservation_id, member_id, book_id, queue_no)
SELECT r.reservation_id, r.member_id, r.book_id, r.queue_no
FROM reservations r
WHERE NOT EXISTS (
    SELECT 1
    FROM reservation_audit ra
    WHERE ra.reservation_id = r.reservation_id
);

-- 5. INDEXES (8; PK/UNIQUE indexes are supplied by constraints)
CREATE INDEX idx_loans_member_return ON loans(member_id,return_date);
CREATE INDEX idx_copy_book_available ON book_copies(book_id,is_available);
CREATE FULLTEXT INDEX ft_books_title ON books(title);
-- uq_res_queue already provides an index on (book_id, queue_no).
CREATE INDEX idx_fines_paid_loan ON fines(paid_flag,loan_id);
CREATE INDEX idx_copy_shelf ON book_copies(shelf_location);
CREATE INDEX idx_loans_due_date ON loans(due_date);
CREATE INDEX idx_loans_copy_return ON loans(copy_id,return_date);

-- 6. VIEWS (8)
CREATE VIEW v_overdue_loans AS
SELECT l.loan_id,m.member_id,m.full_name,b.title,bc.barcode,l.issue_date,l.due_date,
       DATEDIFF(CURRENT_DATE,l.due_date) AS overdue_days
FROM loans l JOIN members m ON m.member_id=l.member_id
JOIN book_copies bc ON bc.copy_id=l.copy_id
JOIN books b ON b.book_id=bc.book_id
WHERE l.return_date IS NULL AND l.due_date<CURRENT_DATE;

CREATE VIEW v_member_loan_history AS
SELECT m.member_id,m.full_name,b.title,bc.barcode,l.issue_date,l.due_date,l.return_date,
       CASE WHEN l.return_date IS NULL THEN 'Active' ELSE 'Returned' END AS loan_status
FROM members m JOIN loans l ON l.member_id=m.member_id
JOIN book_copies bc ON bc.copy_id=l.copy_id
JOIN books b ON b.book_id=bc.book_id;

CREATE VIEW v_available_books AS
SELECT b.book_id,b.title,b.author,c.category_name,
       COUNT(bc.copy_id) AS total_copies,
       SUM(CASE WHEN bc.is_available=TRUE AND bc.copy_condition='Good' THEN 1 ELSE 0 END) AS available_copies
FROM books b JOIN categories c ON c.category_id=b.category_id
LEFT JOIN book_copies bc ON bc.book_id=b.book_id
GROUP BY b.book_id,b.title,b.author,c.category_name;

CREATE VIEW v_popular_titles AS
SELECT b.book_id,b.title,COUNT(l.loan_id) AS total_loans
FROM books b LEFT JOIN book_copies bc ON bc.book_id=b.book_id
LEFT JOIN loans l ON l.copy_id=bc.copy_id
GROUP BY b.book_id,b.title;

CREATE VIEW v_member_fines_due AS
SELECT m.member_id,m.full_name,
       SUM(f.fine_amount-f.paid_amount) AS unpaid_amount,
       COUNT(f.fine_id) AS unpaid_fine_count
FROM members m JOIN loans l ON l.member_id=m.member_id
JOIN fines f ON f.loan_id=l.loan_id
WHERE f.paid_flag=FALSE
GROUP BY m.member_id,m.full_name;

CREATE VIEW v_reservation_queue AS
SELECT r.reservation_id,r.book_id,b.title,r.member_id,m.full_name,r.queue_no,
       r.reservation_status,r.reservation_date
FROM reservations r JOIN books b ON b.book_id=r.book_id
JOIN members m ON m.member_id=r.member_id
WHERE r.reservation_status IN ('Waiting','Notified');

CREATE VIEW v_books_never_borrowed AS
SELECT b.book_id,b.isbn,b.title,b.author
FROM books b
WHERE NOT EXISTS (
    SELECT 1 FROM book_copies bc JOIN loans l ON l.copy_id=bc.copy_id
    WHERE bc.book_id=b.book_id
);

CREATE VIEW v_monthly_issue_summary AS
SELECT DATE_FORMAT(l.issue_date,'%Y-%m') AS issue_month,
       c.category_name,COUNT(*) AS issue_count
FROM loans l JOIN book_copies bc ON bc.copy_id=l.copy_id
JOIN books b ON b.book_id=bc.book_id
JOIN categories c ON c.category_id=b.category_id
GROUP BY DATE_FORMAT(l.issue_date,'%Y-%m'),c.category_name;

-- 7. STORED PROCEDURES (8)
DELIMITER //

CREATE PROCEDURE sp_issue_book(IN p_member_id INT, IN p_copy_id INT)
BEGIN
    DECLARE v_due DATE;
    DECLARE v_available BOOLEAN;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN ROLLBACK;
    RESIGNAL;
    END;

    START TRANSACTION;
    SELECT is_available INTO v_available
    FROM book_copies WHERE copy_id=p_copy_id FOR UPDATE;

    IF v_available IS NULL OR v_available=FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Copy is unavailable or does not exist';
    END IF;

    SET v_due=DATE_ADD(CURRENT_DATE,INTERVAL 14 DAY);
    INSERT INTO loans(member_id,copy_id,issue_date,due_date)
    VALUES(p_member_id,p_copy_id,CURRENT_DATE,v_due);
    COMMIT;
END //
DELIMITER //
CREATE PROCEDURE sp_return_book(IN p_loan_id INT)
BEGIN
    UPDATE loans SET return_date=CURRENT_DATE
    WHERE loan_id=p_loan_id AND return_date IS NULL;
    IF ROW_COUNT()=0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Active loan not found';
    END IF;
END //
DELIMITER //
CREATE PROCEDURE sp_renew_loan(IN p_loan_id INT)
BEGIN
    DECLARE v_due DATE;
    DECLARE v_count INT;
    SELECT due_date,renewal_count INTO v_due,v_count
    FROM loans WHERE loan_id=p_loan_id AND return_date IS NULL;

    IF v_due IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Active loan not found';
    END IF;
    IF v_count>=2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Maximum two renewals allowed';
    END IF;

    UPDATE loans
    SET due_date=DATE_ADD(due_date,INTERVAL 14 DAY),
        renewal_count=renewal_count+1
    WHERE loan_id=p_loan_id;
END //

DELIMITER //
CREATE PROCEDURE sp_monthly_fine_report(IN p_month DATE)
BEGIN
    SELECT DATE_FORMAT(f.created_at,'%Y-%m') AS fine_month,
           COUNT(*) AS fine_count,SUM(f.fine_amount) AS total_fines,
           SUM(f.paid_amount) AS total_paid
    FROM fines f
    WHERE YEAR(f.created_at)=YEAR(p_month) AND MONTH(f.created_at)=MONTH(p_month)
    GROUP BY DATE_FORMAT(f.created_at,'%Y-%m');
END //

DELIMITER //
CREATE PROCEDURE sp_reserve_book(IN p_member_id INT, IN p_book_id INT)
BEGIN
    DECLARE v_queue INT;
    DECLARE v_existing INT;
    SELECT COUNT(*) INTO v_existing FROM reservations
    WHERE member_id=p_member_id AND book_id=p_book_id
      AND reservation_status IN ('Waiting','Notified');
    IF v_existing>0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Member already has an active reservation for this title';
    END IF;

    SELECT COALESCE(MAX(queue_no),0)+1 INTO v_queue
    FROM reservations WHERE book_id=p_book_id;
    INSERT INTO reservations(member_id,book_id,queue_no)
    VALUES(p_member_id,p_book_id,v_queue);
END //

DELIMITER //

CREATE PROCEDURE sp_mark_copy_lost(IN p_copy_id INT)
BEGIN
    DECLARE v_loan_id INT DEFAULT NULL;
    DECLARE v_book_price DECIMAL(10,2) DEFAULT 0;
    DECLARE v_new_charge DECIMAL(10,2) DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT l.loan_id, b.book_price
      INTO v_loan_id, v_book_price
    FROM loans AS l
    JOIN book_copies AS bc ON bc.copy_id = l.copy_id
    JOIN books AS b ON b.book_id = bc.book_id
    WHERE l.copy_id = p_copy_id
      AND l.return_date IS NULL
    ORDER BY l.loan_id DESC
    LIMIT 1
    FOR UPDATE;

    IF v_loan_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No active loan found for this copy';
    END IF;

    -- A lost copy is charged at the book's replacement price.
    SET v_new_charge = v_book_price;

    -- Returning the loan fires the return trigger; the copy is marked Lost below.
    UPDATE loans
    SET return_date = CURRENT_DATE
    WHERE loan_id = v_loan_id;

    INSERT INTO fines (loan_id, fine_amount, paid_amount, paid_flag)
    VALUES (v_loan_id, v_new_charge, 0, FALSE)
    ON DUPLICATE KEY UPDATE
        -- Never reduce fine_amount below an amount already paid.
        fine_amount = GREATEST(paid_amount, v_new_charge),
        paid_flag = (paid_amount >= GREATEST(paid_amount, v_new_charge));

    UPDATE book_copies
    SET copy_condition = 'Lost',
        is_available = FALSE
    WHERE copy_id = p_copy_id;

    COMMIT;
END //

CREATE PROCEDURE sp_pay_fine(
    IN p_fine_id INT,
    IN p_amount DECIMAL(10,2)
)
BEGIN
    DECLARE v_due DECIMAL(10,2) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment amount must be positive';
    END IF;

    START TRANSACTION;

    SELECT fine_amount - paid_amount
      INTO v_due
    FROM fines
    WHERE fine_id = p_fine_id
    FOR UPDATE;

    IF v_due IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Fine not found';
    END IF;

    IF p_amount > v_due THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment exceeds outstanding fine';
    END IF;

    INSERT INTO fine_payments (fine_id, amount, payment_mode)
    VALUES (p_fine_id, p_amount, 'UPI');

    UPDATE fines
    SET paid_flag = (paid_amount + p_amount >= fine_amount),
        paid_amount = paid_amount + p_amount
    WHERE fine_id = p_fine_id;

    COMMIT;
END //

CREATE PROCEDURE sp_stock_verification_report()
BEGIN
    SELECT bc.copy_id, bc.barcode, bc.shelf_location,
           b.title, bc.copy_condition
    FROM book_copies AS bc
    JOIN books AS b ON b.book_id = bc.book_id
    WHERE bc.shelf_location IS NULL
       OR bc.shelf_location = '';
END //

DELIMITER ;


-- 8. REQUIRED REPORTING / SCENARIO QUESTIONS
-- Q1. Members whose unpaid fines exceed the average unpaid fine per member,
--     with count of currently overdue loans.
SELECT x.member_id,x.full_name,x.unpaid_total,x.overdue_count
FROM (
    SELECT m.member_id,m.full_name,
           SUM(f.fine_amount-f.paid_amount) AS unpaid_total,
           (SELECT COUNT(*) FROM loans ol
            WHERE ol.member_id=m.member_id AND ol.return_date IS NULL
              AND ol.due_date<CURRENT_DATE) AS overdue_count
    FROM members m JOIN loans l ON l.member_id=m.member_id
    JOIN fines f ON f.loan_id=l.loan_id
    WHERE f.paid_flag=FALSE
    GROUP BY m.member_id,m.full_name
) x
WHERE x.unpaid_total > (
    SELECT AVG(member_unpaid)
    FROM (
        SELECT l2.member_id, SUM(f2.fine_amount-f2.paid_amount) AS member_unpaid
        FROM fines f2 JOIN loans l2 ON l2.loan_id=f2.loan_id
        WHERE f2.paid_flag=FALSE
        GROUP BY l2.member_id
    ) avg_source
);

-- Q2. Total loans in the last 12 months for each category and its parent.
--     CTE-free version: self-join to show direct parent category.
SELECT c.category_name,pc.category_name AS parent_category,
       COUNT(l.loan_id) AS loans_last_12_months
FROM categories c
LEFT JOIN categories pc ON pc.category_id=c.parent_category_id
LEFT JOIN books b ON b.category_id=c.category_id
LEFT JOIN book_copies bc ON bc.book_id=b.book_id
LEFT JOIN loans l ON l.copy_id=bc.copy_id
 AND l.issue_date>=DATE_SUB(CURRENT_DATE,INTERVAL 12 MONTH)
GROUP BY c.category_id,c.category_name,pc.category_name
ORDER BY c.category_name;

-- Q3. Rank books within each category by loan count; show top 3 per category.
SELECT category_name,title,total_loans,book_rank
FROM (
    SELECT c.category_name,b.title,COUNT(l.loan_id) AS total_loans,
           DENSE_RANK() OVER(PARTITION BY c.category_id ORDER BY COUNT(l.loan_id) DESC) AS book_rank
    FROM categories c JOIN books b ON b.category_id=c.category_id
    LEFT JOIN book_copies bc ON bc.book_id=b.book_id
    LEFT JOIN loans l ON l.copy_id=bc.copy_id
    GROUP BY c.category_id,c.category_name,b.book_id,b.title
) ranked
WHERE book_rank<=3
ORDER BY category_name,book_rank;

-- Q4. Members who borrowed from at least three different categories and
--     never returned a book late.
SELECT m.member_id,m.full_name,COUNT(DISTINCT b.category_id) AS categories_borrowed
FROM members m JOIN loans l ON l.member_id=m.member_id
JOIN book_copies bc ON bc.copy_id=l.copy_id
JOIN books b ON b.book_id=bc.book_id
GROUP BY m.member_id,m.full_name
HAVING COUNT(DISTINCT b.category_id)>=3
   AND NOT EXISTS (
       SELECT 1 FROM loans late_l
       WHERE late_l.member_id=m.member_id
         AND late_l.return_date>late_l.due_date
   );

-- Q5. Month-wise issue counts and percentage change from previous month.
--     CTE-free version using a derived table and LAG window function.
SELECT month_label,issue_count,
       LAG(issue_count) OVER(ORDER BY month_start) AS previous_month_count,
       ROUND(
         (issue_count-LAG(issue_count) OVER(ORDER BY month_start))
         / NULLIF(LAG(issue_count) OVER(ORDER BY month_start),0)*100,2
       ) AS percentage_change
FROM (
    SELECT DATE_FORMAT(issue_date,'%Y-%m') AS month_label,
           CAST(DATE_FORMAT(issue_date,'%Y-%m-01') AS DATE) AS month_start,
           COUNT(*) AS issue_count
    FROM loans
    GROUP BY DATE_FORMAT(issue_date,'%Y-%m'),CAST(DATE_FORMAT(issue_date,'%Y-%m-01') AS DATE)
) monthly
ORDER BY month_start;

-- Q6. Titles with copies, all copies currently unavailable due to loan/reservation,
--     and next expected return date.
SELECT b.book_id,b.title,
       (SELECT MIN(l.due_date)
        FROM loans l JOIN book_copies bc2 ON bc2.copy_id=l.copy_id
        WHERE bc2.book_id=b.book_id AND l.return_date IS NULL) AS next_expected_return
FROM books b
WHERE EXISTS (SELECT 1 FROM book_copies bc WHERE bc.book_id=b.book_id)
  AND NOT EXISTS (
      SELECT 1 FROM book_copies bc
      WHERE bc.book_id=b.book_id AND bc.is_available=TRUE
  );

-- Q7. Members who hold books longer than the average holding period
--     for the same category. CTE-free window-function solution.
SELECT member_id,full_name,category_name,average_holding_days,category_average_days
FROM (
    SELECT m.member_id,m.full_name,c.category_name,
           AVG(DATEDIFF(l.return_date,l.issue_date)) AS average_holding_days,
           AVG(AVG(DATEDIFF(l.return_date,l.issue_date))) OVER(PARTITION BY c.category_id)
             AS category_average_days
    FROM loans l JOIN members m ON m.member_id=l.member_id
    JOIN book_copies bc ON bc.copy_id=l.copy_id
    JOIN books b ON b.book_id=bc.book_id
    JOIN categories c ON c.category_id=b.category_id
    WHERE l.return_date IS NOT NULL
    GROUP BY m.member_id,m.full_name,c.category_id,c.category_name
) holding
WHERE average_holding_days>category_average_days;

-- =====================================================
-- Q8. Test the maximum loan limit for a student.
-- A student already having 3 active loans tries to
-- borrow one more book. The issue should be rejected.
-- =====================================================

CALL sp_issue_book(1, 1);
CALL sp_issue_book(1, 3);
CALL sp_issue_book(1, 5);


-- =====================================================
-- Q9. Test the fine calculation for a late return.
-- Return loan ID 7 six days after its due date.
-- Fine should be calculated at Rs. 2 per day.
-- =====================================================

UPDATE loans
SET return_date = DATE_ADD(due_date, INTERVAL 6 DAY)
WHERE loan_id = 7;

SELECT * FROM loans WHERE loan_id = 7;
SELECT * FROM fines WHERE loan_id = 7;


-- =====================================================
-- Q10. Test concurrent issuing of the same book copy.
-- Two members try to issue the same available copy.
-- Only one transaction should succeed.
-- =====================================================

-- Run this in MySQL Workbench Session 1:
CALL sp_issue_book(4, 10);

-- Run this simultaneously in MySQL Workbench Session 2:
CALL sp_issue_book(6, 10);

-- Check the result:
SELECT * FROM loans WHERE copy_id = 10;


-- =====================================================
-- Q11. Test marking an issued book copy as lost.
-- Mark copy ID 4 as lost and check the replacement
-- charge, fine details, and copy audit.
-- =====================================================

INSERT INTO fines (loan_id, fine_amount, paid_amount, paid_flag)
VALUES (8, 10, 0, 0)
ON DUPLICATE KEY UPDATE
fine_amount = GREATEST(fine_amount, 10);

CALL sp_mark_copy_lost(4);

SELECT * FROM loans WHERE copy_id = 4;
SELECT * FROM fines WHERE loan_id = 8;
SELECT * FROM book_copies WHERE copy_id = 4;
SELECT * FROM copy_audit WHERE copy_id = 4;


-- =====================================================
-- Q12. Test deletion of a member having an unpaid fine.
-- Deleting the member should be restricted while
-- an unpaid fine exists.
-- =====================================================

DELETE FROM members
WHERE member_id = 1;

-- Deactivate the member instead:
UPDATE members
SET status = 'Inactive'
WHERE member_id = 1;

SELECT
    bc.copy_id,
    bc.book_id,
    bc.is_available,
    bc.copy_condition,
    l.loan_id,
    l.member_id,
    l.return_date
FROM book_copies bc
LEFT JOIN loans l
    ON bc.copy_id = l.copy_id
   AND l.return_date IS NULL
WHERE bc.copy_id IN (1, 3, 5, 10);
