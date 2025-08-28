------------------------------------------------------------
-- SQL SCRIPT: Варіант 14 - Нотаріальна контора (Lab 4)
-- Цей файл містить:
--   • створення бази даних
--   • створення таблиць
--   • додавання тестових даних
--   • створення збережених процедур
--   • тестові виклики для перевірки
------------------------------------------------------------

------------------------------------------------------------
-- 1) СТВОРЕННЯ БАЗИ ДАНИХ
------------------------------------------------------------
-- Якщо база вже існує – видаляємо її, щоб уникнути конфліктів
IF DB_ID('NotaryDB') IS NOT NULL
BEGIN
    ALTER DATABASE NotaryDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE; -- завершуємо активні сесії
    DROP DATABASE NotaryDB; -- видаляємо існуючу БД
END
GO

-- Створюємо нову базу даних NotaryDB
CREATE DATABASE NotaryDB;
GO

-- Переходимо у створену базу
USE NotaryDB;
GO

------------------------------------------------------------
-- 2) СТВОРЕННЯ ТАБЛИЦЬ
------------------------------------------------------------

-- Таблиця Clients: інформація про клієнтів
CREATE TABLE Clients (
    ClientID INT IDENTITY(1,1) PRIMARY KEY, -- унікальний ідентифікатор клієнта
    Name NVARCHAR(200) NOT NULL,            -- назва/ПІБ клієнта
    ActivityType NVARCHAR(150),             -- вид діяльності
    Address NVARCHAR(250),                  -- адреса
    Phone NVARCHAR(50)                      -- телефон
);
GO

-- Таблиця Services: перелік послуг
CREATE TABLE Services (
    ServiceID INT IDENTITY(1,1) PRIMARY KEY, -- унікальний код послуги
    Title NVARCHAR(200) NOT NULL,            -- назва послуги
    Description NVARCHAR(500)                -- опис послуги
);
GO

-- Таблиця Deals: факти надання послуг клієнтам
CREATE TABLE Deals (
    DealID INT IDENTITY(1,1) PRIMARY KEY,    -- унікальний номер угоди
    ClientID INT NOT NULL REFERENCES Clients(ClientID),    -- клієнт (зовнішній ключ)
    ServiceID INT NOT NULL REFERENCES Services(ServiceID), -- послуга (зовнішній ключ)
    Amount DECIMAL(12,2) NOT NULL,           -- сума угоди
    Commission DECIMAL(12,2) NOT NULL,       -- комісійні (дохід контори)
    Description NVARCHAR(500)                -- опис угоди
);
GO

------------------------------------------------------------
-- 3) ДОДАЄМО ТЕСТОВІ ДАНІ
------------------------------------------------------------

-- Додаємо клієнтів
INSERT INTO Clients (Name, ActivityType, Address, Phone) VALUES
(N'ТОВ "БудСервіс"', N'Будівництво', N'м. Дніпро, вул. Центральна, 15', N'380501234567'),
(N'ФОП Петренко О.В.', N'Юридичні консультації', N'м. Київ, вул. Хрещатик, 20', N'380671112233'),
(N'ТОВ "АгроТех"', N'Сільське господарство', N'м. Харків, вул. Полякова, 33', N'380931234567');
GO

-- Додаємо послуги
INSERT INTO Services (Title, Description) VALUES
(N'Реєстрація договору', N'Нотаріальне оформлення договорів'),
(N'Посвідчення підпису', N'Юридичне посвідчення справжності підпису'),
(N'Завірення копій', N'Завірення копій документів нотаріусом');
GO

-- Додаємо угоди
INSERT INTO Deals (ClientID, ServiceID, Amount, Commission, Description) VALUES
(1, 1, 10000, 500, N'Реєстрація договору підряду'),
(2, 2, 2000, 200, N'Посвідчення підпису на заяві'),
(3, 3, 500, 100, N'Завірення копій статуту');
GO

------------------------------------------------------------
-- 4) СТВОРЕННЯ ЗБЕРЕЖЕНИХ ПРОЦЕДУР
------------------------------------------------------------

-- Якщо вже існують процедури – видаляємо
IF OBJECT_ID('AddClient', 'P') IS NOT NULL DROP PROCEDURE AddClient;
IF OBJECT_ID('GetAllServices', 'P') IS NOT NULL DROP PROCEDURE GetAllServices;
IF OBJECT_ID('AddDeal', 'P') IS NOT NULL DROP PROCEDURE AddDeal;
IF OBJECT_ID('GetDealsByClient', 'P') IS NOT NULL DROP PROCEDURE GetDealsByClient;
IF OBJECT_ID('GetTotalCommission', 'P') IS NOT NULL DROP PROCEDURE GetTotalCommission;
GO

------------------------------------------------------------
-- 4.1 Додати нового клієнта
-- Вхід: дані клієнта
-- Вихід: ID нового клієнта (OUTPUT)
------------------------------------------------------------
CREATE PROCEDURE AddClient
    @Name NVARCHAR(200),
    @ActivityType NVARCHAR(150),
    @Address NVARCHAR(250),
    @Phone NVARCHAR(50),
    @NewClientID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Clients (Name, ActivityType, Address, Phone)
    VALUES (@Name, @ActivityType, @Address, @Phone);

    -- Повертаємо ID нового клієнта
    SET @NewClientID = SCOPE_IDENTITY();
END;
GO

------------------------------------------------------------
-- 4.2 Отримати всі послуги
-- Повертає ServiceID, Title, Description
------------------------------------------------------------
CREATE PROCEDURE GetAllServices
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ServiceID, Title, Description FROM Services;
END;
GO

------------------------------------------------------------
-- 4.3 Додати нову угоду
-- Вхід: ClientID, ServiceID, сума, комісія, опис
-- Вихід: ID нової угоди (OUTPUT)
------------------------------------------------------------
CREATE PROCEDURE AddDeal
    @ClientID INT,
    @ServiceID INT,
    @Amount DECIMAL(12,2),
    @Commission DECIMAL(12,2),
    @Description NVARCHAR(500),
    @NewDealID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Deals (ClientID, ServiceID, Amount, Commission, Description)
    VALUES (@ClientID, @ServiceID, @Amount, @Commission, @Description);

    -- Повертаємо номер угоди
    SET @NewDealID = SCOPE_IDENTITY();
END;
GO

------------------------------------------------------------
-- 4.4 Отримати всі угоди конкретного клієнта
-- Вхід: ClientID
-- Повертає список угод (послуга, сума, комісія, опис)
------------------------------------------------------------
CREATE PROCEDURE GetDealsByClient
    @ClientID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.DealID, s.Title AS Service, d.Amount, d.Commission, d.Description
    FROM Deals d
    JOIN Services s ON d.ServiceID = s.ServiceID
    WHERE d.ClientID = @ClientID;
END;
GO

------------------------------------------------------------
-- 4.5 Обчислити сумарний дохід контори (по комісійних)
-- Вхід: немає
-- Вихід: одна цифра – TotalIncome
------------------------------------------------------------
CREATE PROCEDURE GetTotalCommission
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SUM(Commission) AS TotalIncome FROM Deals;
END;
GO

------------------------------------------------------------
-- 5) ПРИКЛАДИ ВИКЛИКІВ ПРОЦЕДУР (ТЕСТУВАННЯ)
------------------------------------------------------------

-- Перегляд клієнтів
SELECT * FROM Clients;

-- Перегляд послуг
SELECT * FROM Services;

-- Перегляд угод
SELECT * FROM Deals;

-- Виклик: всі послуги
EXEC GetAllServices;

-- Виклик: додати клієнта
DECLARE @cid INT;
EXEC AddClient 
    @Name = N'ТОВ "МегаБуд"', 
    @ActivityType = N'Будівництво', 
    @Address = N'м. Львів, вул. Личаківська, 7', 
    @Phone = N'380501112233', 
    @NewClientID = @cid OUTPUT;
SELECT @cid AS NewClientID;

-- Виклик: додати угоду
DECLARE @did INT;
EXEC AddDeal 
    @ClientID = 1, 
    @ServiceID = 2, 
    @Amount = 1500, 
    @Commission = 150, 
    @Description = N'Посвідчення підпису на договорі',
    @NewDealID = @did OUTPUT;
SELECT @did AS NewDealID;

-- Виклик: угоди клієнта №1
EXEC GetDealsByClient 1;

-- Виклик: сумарний дохід
EXEC GetTotalCommission;
