-- ============================================================================
-- MARG WAY - ELECTRIC MOBILITY MANAGEMENT SYSTEM
-- Complete Executable MySQL 8.0+ Script (Phases 2, 3 & 4)
-- Student: SNEHIL | Roll No.: 2510993319 | Section: G10 - CSE (AI-ML)
-- ============================================================================

DROP DATABASE IF EXISTS margway_db;
CREATE DATABASE margway_db;
USE margway_db;

-- ============================================================================
-- PART 1: RELATIONAL SCHEMA (10 NORMALIZED BCNF TABLES)
-- ============================================================================

-- 1. Users
CREATE TABLE Users (
    User_ID           INT          NOT NULL AUTO_INCREMENT,
    First_Name        VARCHAR(50)  NOT NULL,
    Last_Name         VARCHAR(50)  NOT NULL,
    Email             VARCHAR(100) NOT NULL,
    Phone             VARCHAR(15)  NOT NULL,
    Registration_Date DATE         NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_users PRIMARY KEY (User_ID),
    CONSTRAINT uq_users_email UNIQUE (Email)
);

-- 2. Driver
CREATE TABLE Driver (
    Driver_ID           INT          NOT NULL AUTO_INCREMENT,
    Driver_Name         VARCHAR(100) NOT NULL,
    Phone               VARCHAR(15)  NOT NULL,
    License_Number      VARCHAR(20)  NOT NULL,
    Driver_Status       VARCHAR(10)  NOT NULL DEFAULT 'Available',
    Verification_Status VARCHAR(10)  NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_driver PRIMARY KEY (Driver_ID),
    CONSTRAINT uq_driver_license UNIQUE (License_Number),
    CONSTRAINT ck_driver_status CHECK (Driver_Status IN ('Available','Busy','Inactive')),
    CONSTRAINT ck_driver_verif CHECK (Verification_Status IN ('Pending','Verified','Rejected'))
);

-- 3. Vehicle
CREATE TABLE Vehicle (
    Vehicle_ID       INT          NOT NULL AUTO_INCREMENT,
    Vehicle_Number   VARCHAR(15)  NOT NULL,
    Vehicle_Model    VARCHAR(50)  NOT NULL,
    Vehicle_Type     VARCHAR(10)  NOT NULL,
    Battery_Capacity DECIMAL(6,2) NOT NULL,
    Vehicle_Status   VARCHAR(12)  NOT NULL DEFAULT 'Available',
    CONSTRAINT pk_vehicle PRIMARY KEY (Vehicle_ID),
    CONSTRAINT uq_vehicle_number UNIQUE (Vehicle_Number),
    CONSTRAINT ck_vehicle_type CHECK (Vehicle_Type IN ('Cab','E-Bike')),
    CONSTRAINT ck_vehicle_batt CHECK (Battery_Capacity > 0),
    CONSTRAINT ck_vehicle_status CHECK (Vehicle_Status IN ('Available','Booked','Charging','Maintenance'))
);

-- 4. Charging_Station
CREATE TABLE Charging_Station (
    Station_ID      INT          NOT NULL AUTO_INCREMENT,
    Station_Name    VARCHAR(100) NOT NULL,
    Location        VARCHAR(200) NOT NULL,
    Number_of_Ports INT          NOT NULL,
    Station_Status  VARCHAR(12)  NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_station PRIMARY KEY (Station_ID),
    CONSTRAINT ck_station_ports CHECK (Number_of_Ports >= 0),
    CONSTRAINT ck_station_status CHECK (Station_Status IN ('Active','Inactive','Maintenance'))
);

-- 5. Cab_Booking
CREATE TABLE Cab_Booking (
    Booking_ID      INT           NOT NULL AUTO_INCREMENT,
    User_ID         INT           NOT NULL,
    Driver_ID       INT           NULL,
    Vehicle_ID      INT           NULL,
    Booking_Date    DATE          NOT NULL,
    Booking_Time    TIME          NOT NULL,
    Pickup_Location VARCHAR(200)  NOT NULL,
    Drop_Location   VARCHAR(200)  NOT NULL,
    Fare            DECIMAL(10,2) NOT NULL DEFAULT 0,
    Booking_Status  VARCHAR(10)   NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_booking PRIMARY KEY (Booking_ID),
    CONSTRAINT fk_booking_user FOREIGN KEY (User_ID) REFERENCES Users(User_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_booking_driver FOREIGN KEY (Driver_ID) REFERENCES Driver(Driver_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_booking_vehicle FOREIGN KEY (Vehicle_ID) REFERENCES Vehicle(Vehicle_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_booking_fare CHECK (Fare >= 0),
    CONSTRAINT ck_booking_status CHECK (Booking_Status IN ('Pending','Confirmed','Completed','Cancelled')),
    CONSTRAINT ck_booking_assigned CHECK (
        Booking_Status NOT IN ('Confirmed','Completed')
        OR (Driver_ID IS NOT NULL AND Vehicle_ID IS NOT NULL)
    )
);

-- 6. Rental
CREATE TABLE Rental (
    Rental_ID       INT           NOT NULL AUTO_INCREMENT,
    User_ID         INT           NOT NULL,
    Vehicle_ID      INT           NOT NULL,
    Start_Date_Time DATETIME      NOT NULL,
    End_Date_Time   DATETIME      NOT NULL,
    Rental_Type     VARCHAR(10)   NOT NULL,
    Rental_Cost     DECIMAL(10,2) NOT NULL,
    Rental_Status   VARCHAR(10)   NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_rental PRIMARY KEY (Rental_ID),
    CONSTRAINT fk_rental_user FOREIGN KEY (User_ID) REFERENCES Users(User_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_rental_vehicle FOREIGN KEY (Vehicle_ID) REFERENCES Vehicle(Vehicle_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_rental_dates CHECK (End_Date_Time >= Start_Date_Time),
    CONSTRAINT ck_rental_type CHECK (Rental_Type IN ('EV Car','E-Bike')),
    CONSTRAINT ck_rental_cost CHECK (Rental_Cost >= 0),
    CONSTRAINT ck_rental_status CHECK (Rental_Status IN ('Pending','Active','Completed','Cancelled'))
);

-- 7. Payment
CREATE TABLE Payment (
    Payment_ID     INT           NOT NULL AUTO_INCREMENT,
    Booking_ID     INT           NULL,
    Rental_ID      INT           NULL,
    Payment_Date   DATETIME      NOT NULL,
    Amount         DECIMAL(10,2) NOT NULL,
    Payment_Method VARCHAR(15)   NOT NULL,
    Payment_Status VARCHAR(10)   NOT NULL DEFAULT 'Pending',
    Transaction_ID VARCHAR(40)   NULL,
    CONSTRAINT pk_payment PRIMARY KEY (Payment_ID),
    CONSTRAINT uq_payment_booking UNIQUE (Booking_ID),
    CONSTRAINT uq_payment_rental UNIQUE (Rental_ID),
    CONSTRAINT uq_payment_txn UNIQUE (Transaction_ID),
    CONSTRAINT fk_payment_booking FOREIGN KEY (Booking_ID) REFERENCES Cab_Booking(Booking_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_payment_rental FOREIGN KEY (Rental_ID) REFERENCES Rental(Rental_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_payment_amount CHECK (Amount > 0),
    CONSTRAINT ck_payment_method CHECK (Payment_Method IN ('UPI','Card','Net Banking','Wallet','Cash')),
    CONSTRAINT ck_payment_status CHECK (Payment_Status IN ('Pending','Successful','Failed')),
    CONSTRAINT ck_payment_one_target CHECK ((Booking_ID IS NULL) <> (Rental_ID IS NULL))
);

-- 8. Charging_Session
CREATE TABLE Charging_Session (
    Session_ID     INT           NOT NULL AUTO_INCREMENT,
    Vehicle_ID     INT           NOT NULL,
    Station_ID     INT           NOT NULL,
    Start_Time     DATETIME      NOT NULL,
    End_Time       DATETIME      NULL,
    Energy_Used    DECIMAL(8,2)  NOT NULL DEFAULT 0,
    Charging_Cost  DECIMAL(10,2) NOT NULL DEFAULT 0,
    Session_Status VARCHAR(10)   NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_session PRIMARY KEY (Session_ID),
    CONSTRAINT fk_session_vehicle FOREIGN KEY (Vehicle_ID) REFERENCES Vehicle(Vehicle_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_session_station FOREIGN KEY (Station_ID) REFERENCES Charging_Station(Station_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_session_time CHECK (End_Time IS NULL OR End_Time >= Start_Time),
    CONSTRAINT ck_session_energy CHECK (Energy_Used >= 0),
    CONSTRAINT ck_session_cost CHECK (Charging_Cost >= 0),
    CONSTRAINT ck_session_status CHECK (Session_Status IN ('Active','Completed'))
);

-- 9. Rating
CREATE TABLE Rating (
    Rating_ID    INT          NOT NULL AUTO_INCREMENT,
    User_ID      INT          NOT NULL,
    Booking_ID   INT          NOT NULL,
    Rating_Value TINYINT      NOT NULL,
    Review       VARCHAR(500) NULL,
    Rating_Date  DATE         NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT pk_rating PRIMARY KEY (Rating_ID),
    CONSTRAINT uq_rating_booking UNIQUE (Booking_ID),
    CONSTRAINT fk_rating_user FOREIGN KEY (User_ID) REFERENCES Users(User_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_rating_booking FOREIGN KEY (Booking_ID) REFERENCES Cab_Booking(Booking_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_rating_value CHECK (Rating_Value BETWEEN 1 AND 5)
);

-- 10. Support_Request
CREATE TABLE Support_Request (
    Request_ID     INT           NOT NULL AUTO_INCREMENT,
    User_ID        INT           NOT NULL,
    Request_Date   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Issue_Type     VARCHAR(30)   NOT NULL,
    Description    VARCHAR(1000) NOT NULL,
    Request_Status VARCHAR(12)   NOT NULL DEFAULT 'Open',
    CONSTRAINT pk_request PRIMARY KEY (Request_ID),
    CONSTRAINT fk_request_user FOREIGN KEY (User_ID) REFERENCES Users(User_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_request_status CHECK (Request_Status IN ('Open','In Progress','Resolved'))
);

-- ============================================================================
-- PART 2: SAMPLE DATA INSERTION
-- ============================================================================

INSERT INTO Users (First_Name, Last_Name, Email, Phone, Registration_Date) VALUES
('Aarav','Sharma','aarav.sharma@email.com','9876543210','2025-01-15'),
('Priya','Patel','priya.patel@email.com','9876543211','2025-02-20'),
('Rohan','Mehta','rohan.mehta@email.com','9876543212','2025-03-10');

INSERT INTO Driver (Driver_Name, Phone, License_Number, Driver_Status, Verification_Status) VALUES
('Vikram Singh','9988776655','DL-0420110012345','Available','Verified'),
('Suresh Kumar','9988776656','DL-0420110012346','Busy','Verified'),
('Anil Yadav','9988776657','DL-0420110012347','Available','Pending');

INSERT INTO Vehicle (Vehicle_Number, Vehicle_Model, Vehicle_Type, Battery_Capacity, Vehicle_Status) VALUES
('DL01AB1234','Tata Nexon EV','Cab',30.20,'Available'),
('DL01CD5678','MG ZS EV','Cab',44.50,'Booked'),
('DL01EF9012','Ather 450X','E-Bike',2.90,'Available'),
('DL01GH3456','Ola S1 Pro','E-Bike',3.97,'Charging');

INSERT INTO Charging_Station (Station_Name, Location, Number_of_Ports, Station_Status) VALUES
('MargWay Hub CP','Connaught Place, New Delhi',8,'Active'),
('MargWay Hub Cyber City','DLF Cyber City, Gurugram',12,'Active'),
('MargWay Hub Noida','Sector 18, Noida',6,'Maintenance');

INSERT INTO Cab_Booking (User_ID, Driver_ID, Vehicle_ID, Booking_Date, Booking_Time,
    Pickup_Location, Drop_Location, Fare, Booking_Status) VALUES
(1,1,1,'2025-11-01','09:30:00','India Gate','Airport T3',450.00,'Completed'),
(2,2,2,'2025-11-05','14:00:00','Saket','Connaught Place',280.00,'Confirmed'),
(1,NULL,NULL,'2025-11-10','18:00:00','Hauz Khas','Nehru Place',0.00,'Pending');

INSERT INTO Rental (User_ID, Vehicle_ID, Start_Date_Time, End_Date_Time, Rental_Type, Rental_Cost, Rental_Status) VALUES
(3,3,'2025-11-02 10:00:00','2025-11-02 18:00:00','E-Bike',400.00,'Completed'),
(2,1,'2025-11-08 08:00:00','2025-11-09 08:00:00','EV Car',2500.00,'Active');

INSERT INTO Payment (Booking_ID, Rental_ID, Payment_Date, Amount, Payment_Method, Payment_Status, Transaction_ID) VALUES
(1,NULL,'2025-11-01 10:15:00',450.00,'UPI','Successful','TXN20251101001'),
(NULL,1,'2025-11-02 18:05:00',400.00,'Card','Successful','TXN20251102001'),
(2,NULL,'2025-11-05 14:10:00',280.00,'Wallet','Successful','TXN20251105001');

INSERT INTO Charging_Session (Vehicle_ID, Station_ID, Start_Time, End_Time, Energy_Used, Charging_Cost, Session_Status) VALUES
(4,1,'2025-11-03 07:00:00','2025-11-03 08:30:00',2.50,45.00,'Completed'),
(2,2,'2025-11-06 22:00:00',NULL,0.00,0.00,'Active');

INSERT INTO Rating (User_ID, Booking_ID, Rating_Value, Review, Rating_Date) VALUES
(1,1,5,'Smooth EV ride, driver was punctual.','2025-11-01');

INSERT INTO Support_Request (User_ID, Issue_Type, Description, Request_Status) VALUES
(2,'Payment','Refund not received for cancelled booking.','Open'),
(1,'Vehicle','App showed wrong battery percentage.','In Progress');

-- ============================================================================
-- PART 3: PHASE 3 VERIFICATION & JOIN QUERIES
-- ============================================================================

-- 9.1 List all tables
SHOW TABLES;

-- 9.2 Multi-table JOIN: Cab bookings with customer, driver & vehicle
SELECT b.Booking_ID, u.First_Name, u.Last_Name,
       d.Driver_Name, v.Vehicle_Number, v.Vehicle_Model,
       b.Pickup_Location, b.Drop_Location, b.Fare, b.Booking_Status
FROM Cab_Booking b
JOIN Users u ON b.User_ID = u.User_ID
LEFT JOIN Driver d ON b.Driver_ID = d.Driver_ID
LEFT JOIN Vehicle v ON b.Vehicle_ID = v.Vehicle_ID
ORDER BY b.Booking_ID;

-- 9.3 Rentals with user and vehicle
SELECT r.Rental_ID, u.First_Name, u.Last_Name,
       v.Vehicle_Number, v.Vehicle_Type, r.Rental_Type,
       r.Start_Date_Time, r.End_Date_Time, r.Rental_Cost, r.Rental_Status
FROM Rental r
JOIN Users u ON r.User_ID = u.User_ID
JOIN Vehicle v ON r.Vehicle_ID = v.Vehicle_ID;

-- 9.4 Payments linked to either a booking or a rental (COALESCE)
SELECT p.Payment_ID, u.First_Name, p.Amount, p.Payment_Method,
       p.Payment_Status, p.Booking_ID, p.Rental_ID, p.Transaction_ID
FROM Payment p
LEFT JOIN Cab_Booking b ON p.Booking_ID = b.Booking_ID
LEFT JOIN Rental r ON p.Rental_ID = r.Rental_ID
JOIN Users u ON u.User_ID = COALESCE(b.User_ID, r.User_ID)
ORDER BY p.Payment_ID;

-- 9.5 Charging sessions with vehicle and station (M:N resolution)
SELECT s.Session_ID, v.Vehicle_Number, st.Station_Name,
       s.Start_Time, s.End_Time, s.Energy_Used, s.Charging_Cost, s.Session_Status
FROM Charging_Session s
JOIN Vehicle v ON s.Vehicle_ID = v.Vehicle_ID
JOIN Charging_Station st ON s.Station_ID = st.Station_ID;

-- 9.6 Ratings joined to booking and user
SELECT r.Rating_ID, u.First_Name, b.Booking_ID, b.Pickup_Location,
       r.Rating_Value, r.Review, r.Rating_Date
FROM Rating r
JOIN Users u ON r.User_ID = u.User_ID
JOIN Cab_Booking b ON r.Booking_ID = b.Booking_ID;

-- 9.7 Lossless join: rebuilding one universal-relation row for Booking 1
SELECT b.Booking_ID, u.First_Name, d.Driver_Name, v.Vehicle_Model,
       b.Fare, p.Payment_Method, p.Transaction_ID, r.Rating_Value
FROM Cab_Booking b
JOIN Users u ON b.User_ID = u.User_ID
JOIN Driver d ON b.Driver_ID = d.Driver_ID
JOIN Vehicle v ON b.Vehicle_ID = v.Vehicle_ID
JOIN Payment p ON p.Booking_ID = b.Booking_ID
JOIN Rating r ON r.Booking_ID = b.Booking_ID
WHERE b.Booking_ID = 1;

-- 9.8 Row count of every table
SELECT 'Users' AS Table_Name, COUNT(*) AS Row_Count FROM Users
UNION ALL SELECT 'Driver', COUNT(*) FROM Driver
UNION ALL SELECT 'Vehicle', COUNT(*) FROM Vehicle
UNION ALL SELECT 'Charging_Station', COUNT(*) FROM Charging_Station
UNION ALL SELECT 'Cab_Booking', COUNT(*) FROM Cab_Booking
UNION ALL SELECT 'Rental', COUNT(*) FROM Rental
UNION ALL SELECT 'Payment', COUNT(*) FROM Payment
UNION ALL SELECT 'Charging_Session', COUNT(*) FROM Charging_Session
UNION ALL SELECT 'Rating', COUNT(*) FROM Rating
UNION ALL SELECT 'Support_Request', COUNT(*) FROM Support_Request;

-- 9.9 Constraint enforcement tests (Uncomment individually to show teacher they fail)
-- (a) FK violation:
-- INSERT INTO Cab_Booking (User_ID, Booking_Date, Booking_Time, Pickup_Location, Drop_Location, Fare, Booking_Status)
-- VALUES (999, '2025-11-12', '12:00:00', 'X', 'Y', 100, 'Pending');
-- (b) CHECK violation (rating > 5):
-- INSERT INTO Rating (User_ID, Booking_ID, Rating_Value) VALUES (1, 2, 7);
-- (c) UNIQUE violation (Booking 1 already rated):
-- INSERT INTO Rating (User_ID, Booking_ID, Rating_Value) VALUES (1, 1, 4);

-- ============================================================================
-- PART 4: ALL 8 APPLIED STORED PROGRAMS (CURSORS, PROCEDURES, FUNCTIONS, TRIGGERS)
-- ============================================================================

DROP PROCEDURE IF EXISTS cur_process_pending_bookings;
DROP PROCEDURE IF EXISTS cur_daily_rental_revenue;
DROP PROCEDURE IF EXISTS sp_complete_booking;
DROP PROCEDURE IF EXISTS sp_assign_driver_vehicle;
DROP FUNCTION  IF EXISTS fn_rental_duration_hours;
DROP FUNCTION  IF EXISTS fn_avg_driver_rating;
DROP TRIGGER   IF EXISTS trg_before_booking_insert;
DROP TRIGGER   IF EXISTS trg_after_vehicle_status;

-- 1. CURSOR: Process Pending Cab Bookings
DELIMITER $$
CREATE PROCEDURE cur_process_pending_bookings()
BEGIN
    DECLARE v_booking_id   INT;
    DECLARE v_user_id      INT;
    DECLARE v_pickup       VARCHAR(200);
    DECLARE v_booking_date DATE;
    DECLARE v_booking_time TIME;
    DECLARE v_minutes_wait INT;
    DECLARE v_done         INT DEFAULT 0;
    DECLARE v_count        INT DEFAULT 0;

    DECLARE cur_pending CURSOR FOR
        SELECT Booking_ID, User_ID, Pickup_Location, Booking_Date, Booking_Time
        FROM Cab_Booking
        WHERE Booking_Status = 'Pending'
          AND Booking_Date <= CURDATE()
        ORDER BY Booking_Date, Booking_Time;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 @err_msg = MESSAGE_TEXT;
        SELECT CONCAT('Error in cur_process_pending_bookings: ', @err_msg) AS Error_Message;
    END;

    OPEN cur_pending;

    read_loop: LOOP
        FETCH cur_pending INTO v_booking_id, v_user_id, v_pickup, v_booking_date, v_booking_time;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SET v_minutes_wait = TIMESTAMPDIFF(MINUTE, TIMESTAMP(v_booking_date, v_booking_time), NOW());
        SET v_count = v_count + 1;

        IF v_minutes_wait > 30 THEN
            SELECT CONCAT('ALERT: Booking #', v_booking_id, ' (User ', v_user_id, ') at ', v_pickup,
                          ' has waited ', v_minutes_wait, ' minutes - assign driver now.') AS Alert_Message;
        ELSE
            SELECT CONCAT('OK: Booking #', v_booking_id, ' waiting ', v_minutes_wait,
                          ' minutes (within SLA).') AS Status_Message;
        END IF;
    END LOOP;

    CLOSE cur_pending;
    SELECT CONCAT('Processed ', v_count, ' pending booking(s).') AS Summary;
END$$
DELIMITER ;

-- 2. CURSOR: Generate Daily Rental Revenue Report
DELIMITER $$
CREATE PROCEDURE cur_daily_rental_revenue(IN p_report_date DATE)
BEGIN
    DECLARE v_rental_id INT;
    DECLARE v_user_id   INT;
    DECLARE v_cost      DECIMAL(10,2);
    DECLARE v_type      VARCHAR(20);
    DECLARE v_done      INT DEFAULT 0;
    DECLARE v_total     DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_count     INT DEFAULT 0;

    DECLARE cur_rentals CURSOR FOR
        SELECT Rental_ID, User_ID, Rental_Cost, Rental_Type
        FROM Rental
        WHERE Rental_Status = 'Completed'
          AND DATE(End_Date_Time) = p_report_date
        ORDER BY Rental_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 @err_msg = MESSAGE_TEXT;
        SELECT CONCAT('Error in cur_daily_rental_revenue: ', @err_msg) AS Error_Message;
    END;

    IF p_report_date IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Report date cannot be NULL.';
    END IF;

    OPEN cur_rentals;

    read_loop: LOOP
        FETCH cur_rentals INTO v_rental_id, v_user_id, v_cost, v_type;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SET v_total = v_total + IFNULL(v_cost, 0);
        SET v_count = v_count + 1;

        SELECT v_rental_id AS Rental_ID,
               v_user_id   AS User_ID,
               v_type      AS Rental_Type,
               v_cost      AS Rental_Cost,
               v_total     AS Running_Total;
    END LOOP;

    CLOSE cur_rentals;

    SELECT p_report_date AS Report_Date,
           v_count       AS Rentals_Completed,
           v_total       AS Daily_Revenue;
END$$
DELIMITER ;

-- 3. STORED PROCEDURE: Complete Cab Booking & Generate Payment
DELIMITER $$
CREATE PROCEDURE sp_complete_booking(
    IN  p_booking_id     INT,
    IN  p_payment_method VARCHAR(30),
    OUT p_payment_id     INT,
    OUT p_message        VARCHAR(200)
)
BEGIN
    DECLARE v_fare         DECIMAL(10,2);
    DECLARE v_status       VARCHAR(20);
    DECLARE v_vehicle_id   INT;
    DECLARE v_driver_id    INT;
    DECLARE v_existing_pay INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 @err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_payment_id = NULL;
        SET p_message    = CONCAT('FAILED: ', @err_msg);
    END;

    START TRANSACTION;

    SELECT Fare, Booking_Status, Vehicle_ID, Driver_ID
    INTO v_fare, v_status, v_vehicle_id, v_driver_id
    FROM Cab_Booking
    WHERE Booking_ID = p_booking_id
    FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking not found.';
    END IF;

    IF v_status <> 'Confirmed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only Confirmed bookings can be completed.';
    END IF;

    IF v_fare IS NULL OR v_fare <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fare must be greater than zero.';
    END IF;

    SELECT COUNT(*) INTO v_existing_pay
    FROM Payment
    WHERE Booking_ID = p_booking_id;

    IF v_existing_pay > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment already exists for this booking.';
    END IF;

    UPDATE Cab_Booking
    SET Booking_Status = 'Completed'
    WHERE Booking_ID = p_booking_id;

    INSERT INTO Payment (Booking_ID, Rental_ID, Payment_Date, Amount, Payment_Method, Payment_Status, Transaction_ID)
    VALUES (p_booking_id, NULL, NOW(), v_fare, p_payment_method, 'Successful',
            CONCAT('TXN-BK-', p_booking_id, '-', UNIX_TIMESTAMP()));

    SET p_payment_id = LAST_INSERT_ID();

    IF v_vehicle_id IS NOT NULL THEN
        UPDATE Vehicle SET Vehicle_Status = 'Available' WHERE Vehicle_ID = v_vehicle_id;
    END IF;

    IF v_driver_id IS NOT NULL THEN
        UPDATE Driver SET Driver_Status = 'Available' WHERE Driver_ID = v_driver_id;
    END IF;

    COMMIT;
    SET p_message = CONCAT('Booking #', p_booking_id, ' completed. Payment #', p_payment_id, ' created.');
END$$
DELIMITER ;

-- 4. STORED PROCEDURE: Assign Available Driver and Vehicle
DELIMITER $$
CREATE PROCEDURE sp_assign_driver_vehicle(
    IN  p_booking_id INT,
    OUT p_driver_id  INT,
    OUT p_vehicle_id INT,
    OUT p_message    VARCHAR(250)
)
BEGIN
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 @err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_driver_id  = NULL;
        SET p_vehicle_id = NULL;
        SET p_message    = CONCAT('FAILED: ', @err_msg);
    END;

    START TRANSACTION;

    SELECT Booking_Status INTO v_status
    FROM Cab_Booking
    WHERE Booking_ID = p_booking_id
    FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking not found.';
    END IF;

    IF v_status <> 'Pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only Pending bookings can be assigned.';
    END IF;

    SELECT Driver_ID INTO p_driver_id
    FROM Driver
    WHERE Driver_Status = 'Available'
      AND Verification_Status = 'Verified'
    ORDER BY Driver_ID
    LIMIT 1
    FOR UPDATE;

    IF p_driver_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No available verified driver.';
    END IF;

    SELECT Vehicle_ID INTO p_vehicle_id
    FROM Vehicle
    WHERE Vehicle_Status = 'Available'
      AND Vehicle_Type = 'Cab'
    ORDER BY Vehicle_ID
    LIMIT 1
    FOR UPDATE;

    IF p_vehicle_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No available Cab vehicle.';
    END IF;

    UPDATE Cab_Booking
    SET Driver_ID = p_driver_id,
        Vehicle_ID = p_vehicle_id,
        Booking_Status = 'Confirmed'
    WHERE Booking_ID = p_booking_id;

    UPDATE Driver SET Driver_Status = 'Busy' WHERE Driver_ID = p_driver_id;
    UPDATE Vehicle SET Vehicle_Status = 'Booked' WHERE Vehicle_ID = p_vehicle_id;

    COMMIT;
    SET p_message = CONCAT('Booking #', p_booking_id, ' confirmed. Driver #', p_driver_id, ', Vehicle #', p_vehicle_id, ' assigned.');
END$$
DELIMITER ;

-- 5. FUNCTION: Calculate Rental Duration in Hours
DELIMITER $$
CREATE FUNCTION fn_rental_duration_hours(p_rental_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_start DATETIME;
    DECLARE v_end   DATETIME;
    DECLARE v_hours DECIMAL(10,2);

    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
        RETURN NULL;
    END;

    SELECT Start_Date_Time, End_Date_Time
    INTO v_start, v_end
    FROM Rental
    WHERE Rental_ID = p_rental_id;

    IF v_start IS NULL OR v_end IS NULL THEN
        RETURN NULL;
    END IF;

    IF v_end < v_start THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'End_Date_Time is earlier than Start_Date_Time.';
    END IF;

    SET v_hours = ROUND(TIMESTAMPDIFF(MINUTE, v_start, v_end) / 60.0, 2);
    RETURN v_hours;
END$$
DELIMITER ;

-- 6. FUNCTION: Get Average Driver Rating
DELIMITER $$
CREATE FUNCTION fn_avg_driver_rating(p_driver_id INT)
RETURNS DECIMAL(3,2)
READS SQL DATA
BEGIN
    DECLARE v_avg DECIMAL(3,2);

    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
        RETURN 0.00;
    END;

    IF NOT EXISTS (SELECT 1 FROM Driver WHERE Driver_ID = p_driver_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver_ID does not exist.';
    END IF;

    SELECT ROUND(AVG(r.Rating_Value), 2)
    INTO v_avg
    FROM Rating r
    JOIN Cab_Booking b ON b.Booking_ID = r.Booking_ID
    WHERE b.Driver_ID = p_driver_id
      AND b.Booking_Status = 'Completed';

    RETURN IFNULL(v_avg, 0.00);
END$$
DELIMITER ;

-- 7. TRIGGER: BEFORE INSERT on Cab_Booking
DELIMITER $$
CREATE TRIGGER trg_before_booking_insert
BEFORE INSERT ON Cab_Booking
FOR EACH ROW
BEGIN
    DECLARE v_drv_status VARCHAR(20);
    DECLARE v_drv_verif  VARCHAR(20);
    DECLARE v_veh_status VARCHAR(20);
    DECLARE v_veh_type   VARCHAR(20);

    IF NEW.Driver_ID IS NOT NULL THEN
        SELECT Driver_Status, Verification_Status
        INTO v_drv_status, v_drv_verif
        FROM Driver
        WHERE Driver_ID = NEW.Driver_ID;

        IF v_drv_status IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver_ID does not exist.';
        END IF;

        IF v_drv_verif <> 'Verified' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver must be Verified before assignment (BR5).';
        END IF;

        IF v_drv_status <> 'Available' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Driver is not Available (BR6).';
        END IF;
    END IF;

    IF NEW.Vehicle_ID IS NOT NULL THEN
        SELECT Vehicle_Status, Vehicle_Type
        INTO v_veh_status, v_veh_type
        FROM Vehicle
        WHERE Vehicle_ID = NEW.Vehicle_ID;

        IF v_veh_status IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle_ID does not exist.';
        END IF;

        IF v_veh_type <> 'Cab' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only Cab-type vehicles can be assigned (BR8).';
        END IF;

        IF v_veh_status IN ('Maintenance', 'Charging') THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle is under Maintenance or Charging - cannot assign.';
        END IF;

        IF v_veh_status <> 'Available' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle is not Available.';
        END IF;
    END IF;

    IF NEW.Fare IS NOT NULL AND NEW.Fare < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fare cannot be negative.';
    END IF;
END$$
DELIMITER ;

-- 8. TRIGGER: AFTER UPDATE on Vehicle
DELIMITER $$
CREATE TRIGGER trg_after_vehicle_status
AFTER UPDATE ON Vehicle
FOR EACH ROW
BEGIN
    DECLARE v_open_session    INT DEFAULT 0;
    DECLARE v_default_station INT;

    IF NOT (NEW.Vehicle_Status <=> OLD.Vehicle_Status) THEN
        -- Transition INTO Charging
        IF NEW.Vehicle_Status = 'Charging' THEN
            SELECT COUNT(*) INTO v_open_session
            FROM Charging_Session
            WHERE Vehicle_ID = NEW.Vehicle_ID
              AND Session_Status = 'Active';

            IF v_open_session = 0 THEN
                SELECT Station_ID INTO v_default_station
                FROM Charging_Station
                WHERE Station_Status = 'Active'
                ORDER BY Station_ID
                LIMIT 1;

                IF v_default_station IS NULL THEN
                    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No active charging station available.';
                END IF;

                INSERT INTO Charging_Session (Vehicle_ID, Station_ID, Start_Time, End_Time, Energy_Used, Charging_Cost, Session_Status)
                VALUES (NEW.Vehicle_ID, v_default_station, NOW(), NULL, 0, 0, 'Active');
            END IF;
        END IF;

        -- Transition OUT OF Charging
        IF OLD.Vehicle_Status = 'Charging' THEN
            UPDATE Charging_Session
            SET End_Time = NOW(),
                Session_Status = 'Completed'
            WHERE Vehicle_ID = NEW.Vehicle_ID
              AND Session_Status = 'Active';
        END IF;
    END IF;
END$$
DELIMITER ;

-- ============================================================================
-- PART 5: CORRECTED TEST & EXECUTION CALLS (MATCHING SAMPLE DATA)
-- ============================================================================

-- Test 1: Cursor 1 (Flags Pending Booking #3)
CALL cur_process_pending_bookings();

-- Test 2: Cursor 2 (Completed Rental #1 on 2025-11-02 + NULL error test)
CALL cur_daily_rental_revenue('2025-11-02');
CALL cur_daily_rental_revenue(NULL);

-- Test 3: Stored Procedure 2 (Assign Driver #1 & Vehicle #1 to Pending Booking #3)
CALL sp_assign_driver_vehicle(3, @drv, @veh, @msg);
SELECT @drv AS Driver_ID, @veh AS Vehicle_ID, @msg AS Result;
SELECT Booking_ID, Driver_ID, Vehicle_ID, Booking_Status FROM Cab_Booking WHERE Booking_ID = 3;
-- Repeat call to show exception handler:
CALL sp_assign_driver_vehicle(3, @drv, @veh, @msg);
SELECT @drv AS Driver_ID, @veh AS Vehicle_ID, @msg AS Result;

-- Test 4: Stored Procedure 1 (Complete Booking #3, generate Payment #4, free Driver #1 & Vehicle #1)
UPDATE Cab_Booking SET Fare = 350.00 WHERE Booking_ID = 3;
CALL sp_complete_booking(3, 'UPI', @pay_id, @msg);
SELECT @pay_id AS Payment_ID, @msg AS Result;
SELECT Booking_ID, Booking_Status FROM Cab_Booking WHERE Booking_ID = 3;
SELECT Payment_ID, Booking_ID, Amount, Payment_Method, Payment_Status FROM Payment WHERE Booking_ID = 3;
-- Repeat call & already-paid Booking #2 to show exception handlers:
CALL sp_complete_booking(3, 'UPI', @pay_id, @msg);
SELECT @pay_id AS Payment_ID, @msg AS Result;
CALL sp_complete_booking(2, 'Cash', @pay_id, @msg);
SELECT @pay_id AS Payment_ID, @msg AS Result;

-- Test 5: Function 1 (Rental Duration in Hours)
SELECT Rental_ID, Rental_Type, Rental_Cost,
       fn_rental_duration_hours(Rental_ID) AS Duration_Hours
FROM Rental
WHERE Rental_Status = 'Completed';
SELECT fn_rental_duration_hours(9999) AS Duration_Hours;

-- Test 6: Function 2 (Average Driver Rating)
SELECT Driver_ID, Driver_Name,
       fn_avg_driver_rating(Driver_ID) AS Avg_Rating
FROM Driver
WHERE Verification_Status = 'Verified'
ORDER BY Avg_Rating DESC;

-- Test 7: Trigger 1 (BEFORE INSERT on Cab_Booking - Valid insert succeeds)
-- Note: Driver #1 and Vehicle #1 are Available again after Test 4 completed Booking #3
INSERT INTO Cab_Booking (User_ID, Driver_ID, Vehicle_ID, Booking_Date, Booking_Time, Pickup_Location, Drop_Location, Fare, Booking_Status)
VALUES (1, 1, 1, CURDATE(), CURTIME(), 'Sector 15', 'Airport', 450.00, 'Confirmed');

-- Trigger 1 Failure Demos (Uncomment individually during viva to demonstrate SIGNAL errors):
-- Fails: Driver #3 is Pending (not Verified)
-- INSERT INTO Cab_Booking (User_ID, Driver_ID, Vehicle_ID, Booking_Date, Booking_Time, Pickup_Location, Drop_Location, Fare, Booking_Status)
-- VALUES (1, 3, 1, CURDATE(), CURTIME(), 'Sector 15', 'Airport', 450.00, 'Confirmed');
-- Fails: Driver #99 does not exist
-- INSERT INTO Cab_Booking (User_ID, Driver_ID, Vehicle_ID, Booking_Date, Booking_Time, Pickup_Location, Drop_Location, Fare, Booking_Status)
-- VALUES (1, 99, 1, CURDATE(), CURTIME(), 'Sector 15', 'Airport', 450.00, 'Confirmed');
-- Fails: Vehicle #3 is an E-Bike, not a Cab
-- INSERT INTO Cab_Booking (User_ID, Driver_ID, Vehicle_ID, Booking_Date, Booking_Time, Pickup_Location, Drop_Location, Fare, Booking_Status)
-- VALUES (1, 1, 3, CURDATE(), CURTIME(), 'Sector 15', 'Airport', 450.00, 'Confirmed');

-- Test 8: Trigger 2 (AFTER UPDATE on Vehicle - Auto-manage Charging_Session)
UPDATE Vehicle SET Vehicle_Status = 'Charging' WHERE Vehicle_ID = 3;
SELECT Session_ID, Vehicle_ID, Station_ID, Start_Time, End_Time, Session_Status
FROM Charging_Session WHERE Vehicle_ID = 3 AND Session_Status = 'Active';

UPDATE Vehicle SET Vehicle_Status = 'Available' WHERE Vehicle_ID = 3;
SELECT Session_ID, Vehicle_ID, Station_ID, Start_Time, End_Time, Session_Status
FROM Charging_Session WHERE Vehicle_ID = 3 ORDER BY Session_ID DESC LIMIT 1;