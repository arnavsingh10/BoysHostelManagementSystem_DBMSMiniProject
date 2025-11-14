-- Drop and recreate the Mark_Bulk_Attendance procedure with fixed ID generation
DELIMITER //

DROP PROCEDURE IF EXISTS Mark_Bulk_Attendance//

CREATE PROCEDURE Mark_Bulk_Attendance(
    IN p_date DATE,
    IN p_status VARCHAR(20)
)
BEGIN
    DECLARE v_srn VARCHAR(15);
    DECLARE v_room_no VARCHAR(10);
    DECLARE v_counter INT DEFAULT 1;
    DECLARE done INT DEFAULT FALSE;
    
    -- Cursor for students without attendance on given date
    DECLARE student_cursor CURSOR FOR
        SELECT s.srn, ra.room_no
        FROM students s
        LEFT JOIN room_allocations ra ON s.srn = ra.srn
        WHERE s.srn NOT IN (
            SELECT srn FROM attendance WHERE date = p_date
        );
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    -- Get the current max attendance ID number
    SET @max_id := COALESCE((
        SELECT MAX(CAST(SUBSTRING(attendance_id, 4) AS UNSIGNED))
        FROM attendance
    ), 0);
    
    OPEN student_cursor;
    
    attendance_loop: LOOP
        FETCH student_cursor INTO v_srn, v_room_no;
        IF done THEN
            LEAVE attendance_loop;
        END IF;
        
        -- Generate new attendance ID
        SET @new_id := CONCAT('ATT', LPAD(@max_id + v_counter, 4, '0'));
        
        -- Insert attendance record
        INSERT INTO attendance (attendance_id, srn, date, status, room_no)
        VALUES (@new_id, v_srn, p_date, p_status, v_room_no);
        
        SET v_counter := v_counter + 1;
    END LOOP;
    
    CLOSE student_cursor;
    
    SELECT CONCAT(v_counter - 1, ' students marked ', p_status, ' for ', p_date) AS message;
END//

DELIMITER ;