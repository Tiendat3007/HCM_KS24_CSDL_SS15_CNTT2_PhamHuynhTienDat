/*
 * DATABASE SETUP - SESSION 15 EXAM
 * Database: StudentManagement
 */

DROP DATABASE IF EXISTS StudentManagement;
CREATE DATABASE StudentManagement;
USE StudentManagement;

-- =============================================
-- 1. TABLE STRUCTURE
-- =============================================

-- Table: Students
CREATE TABLE Students (
    StudentID CHAR(5) PRIMARY KEY,
    FullName VARCHAR(50) NOT NULL,
    TotalDebt DECIMAL(10,2) DEFAULT 0
);

-- Table: Subjects
CREATE TABLE Subjects (
    SubjectID CHAR(5) PRIMARY KEY,
    SubjectName VARCHAR(50) NOT NULL,
    Credits INT CHECK (Credits > 0)
);

-- Table: Grades
CREATE TABLE Grades (
    StudentID CHAR(5),
    SubjectID CHAR(5),
    Score DECIMAL(4,2) ,
    PRIMARY KEY (StudentID, SubjectID),
    CONSTRAINT FK_Grades_Students FOREIGN KEY (StudentID) REFERENCES Students(StudentID),
    CONSTRAINT FK_Grades_Subjects FOREIGN KEY (SubjectID) REFERENCES Subjects(SubjectID)
);

-- Table: GradeLog
CREATE TABLE GradeLog (
    LogID INT PRIMARY KEY AUTO_INCREMENT,
    StudentID CHAR(5),
    OldScore DECIMAL(4,2),
    NewScore DECIMAL(4,2),
    ChangeDate DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- =============================================
-- 2. SEED DATA
-- =============================================

-- Insert Students
INSERT INTO Students (StudentID, FullName, TotalDebt) VALUES 
('SV01', 'Ho Khanh Linh', 5000000),
('SV03', 'Tran Thi Khanh Huyen', 0);

-- Insert Subjects
INSERT INTO Subjects (SubjectID, SubjectName, Credits) VALUES 
('SB01', 'Co so du lieu', 3),
('SB02', 'Lap trinh Java', 4),
('SB03', 'Lap trinh C', 3);

-- Insert Grades
INSERT INTO Grades (StudentID, SubjectID, Score) VALUES 
('SV01', 'SB01', 8.5), -- Passed
('SV03', 'SB02', 3.0); -- Failed

-- End of File

-- cau 1

delimiter $$
create trigger tg_CheckScore
before insert on Grades
for each row
begin
	if NEW.Score < 0 then 
    set NEW.Score =0;
    elseif NEW.Score >10 then
    set NEW.Score =10;
    end if;
end $$
delimiter ;

INSERT INTO Grades (StudentID, SubjectID, Score) VALUES 
('SV01', 'SB02', -1);

-- cai 2
START TRANSACTION;
INSERT INTO Students (StudentID, FullName, TotalDebt)
VALUES ('SV02', 'Ha Bich Ngoc', 0);

UPDATE Students
SET TotalDebt = 5000000
WHERE StudentID = 'SV02';
COMMIT;
-- cau 3
delimiter $$
create trigger tg_LogGradeUpdate
after update on Grades
for each row
begin
	if OLD.Score <> NEW.Score then
    insert into GradeLog( StudentID,OldScore,NewScore ,ChangeDate)
    values (OLD.StudentID,OLD.Score,NEW.Score,now());
    end if;
end $$
delimiter ;
update Grades 
set Score =5
where studentID = 'SV01' AND subjectID = 'SB01'

-- cau 4
delimiter $$
create procedure sp_PayTuition()
begin
    declare v_debt int;

    -- handler để rollback khi có lỗi
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    -- bắt đầu transaction
    start transaction;

    -- lấy số nợ hiện tại của SV01
    select TotalDebt into v_debt
    from Students
    where StudentID = 'SV01';

    -- trừ 2,000,000
    set v_debt = v_debt - 2000000;

    -- kiểm tra logic
    if v_debt < 0 then
        rollback;
        signal sqlstate '45000'
        set message_text = 'lỗi: số tiền đóng vượt quá số nợ!';
    else
        update Students
        set TotalDebt = v_debt
        where StudentID = 'SV01';

        commit;
    end if;
end$$
delimiter ;
call sp_PayTuition();

-- cau 5
delimiter $$
create trigger tg_PreventPassUpdate
before update on Grades
for each row
begin
	if OLD.Score >=4 then
    signal sqlstate '45000'
    set message_text = ' sinh vien >=4.0 khong duoc sua diem';
    end if;
end $$
delimiter ;

update Grades 
set Score =5
where studentID = 'SV01' AND subjectID = 'SB01'
-- cau 6

delimiter $$
create procedure sp_DeleteStudentGrade(
    in p_StudentID varchar(10),
    in p_SubjectID varchar(10)
)
begin
    declare v_score int;
    
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;
    select Score into v_score
    from Grades
    where StudentID = p_StudentID and SubjectID = p_SubjectID;
    
    insert into GradeLog(StudentID, SubjectID, OldScore, NewScore, LogTime)
    values(p_StudentID, p_SubjectID, v_score, null, now());

    delete from Grades
    where StudentID = p_StudentID and SubjectID = p_SubjectID;

    if row_count() = 0 then
        rollback;
        signal sqlstate '45000'
        set message_text = 'lỗi: không tìm thấy dữ liệu để xóa!';
    else
        commit;
    end if;
end$$

delimiter ;



