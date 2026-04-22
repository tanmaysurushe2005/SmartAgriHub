CREATE DATABASE CompanyDB;
USE CompanyDB;

-- =========================================
-- TABLES
-- =========================================

CREATE TABLE Departments (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(50)
);

CREATE TABLE Employees (
    emp_id INT PRIMARY KEY,
    name VARCHAR(50),
    department_id INT,
    salary INT,
    FOREIGN KEY (department_id) REFERENCES Departments(department_id)
);

-- =========================================
-- INSERT DATA
-- =========================================

INSERT INTO Departments (department_id, department_name) VALUES
(101, 'HR'),
(102, 'IT'),
(103, 'Finance');

INSERT INTO Employees (emp_id, name, department_id, salary) VALUES
(1, 'Tanmay', 101, 50000),
(2, 'Amit', 102, 60000),
(3, 'Riya', 101, 55000),
(4, 'Neha', 103, 70000);

-- =========================================
-- SIMPLE VIEW (UPDATABLE)
-- =========================================

CREATE OR REPLACE VIEW HighSalaryEmployees AS
SELECT emp_id, name, salary
FROM Employees
WHERE salary > 55000;

SELECT * FROM HighSalaryEmployees;

-- =========================================
-- UPDATE USING VIEW
-- =========================================

SET SQL_SAFE_UPDATES = 0;

UPDATE HighSalaryEmployees
SET salary = 65000
WHERE emp_id = 2;

SELECT * FROM Employees;

-- =========================================
-- MULTI-TABLE VIEW (NON-UPDATABLE)
-- =========================================

CREATE OR REPLACE VIEW EmployeeDepartment AS
SELECT e.emp_id, e.name, d.department_name, e.salary
FROM Employees e
JOIN Departments d
ON e.department_id = d.department_id;

SELECT * FROM EmployeeDepartment;


