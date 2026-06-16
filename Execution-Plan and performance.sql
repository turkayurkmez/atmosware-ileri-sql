SELECT
   CompanyName, Country
FROM Customers WHERE CustomerID = 'ALFKI'
-- Bir SQL Sorgusunun yolculuðu
-- 1. Parse
-- 2. Algebrize 
-- 3. Optimize
-- 4. Execute

SET STATISTICS IO ON
SET STATISTICS TIME ON
SELECT CustomerId, OrderDate,Freight FROM Orders WHERE CustomerID = 'ALFKI'

SET STATISTICS IO ON
SET STATISTICS TIME ON
SELECT CustomerId, OrderDate,Freight FROM Orders WHERE OrderDate > '1997-01-01'

SET STATISTICS IO ON
SET STATISTICS TIME ON
SELECT CustomerId, OrderDate,Freight FROM Orders WHERE ShipCountry = 'Germany'

SET STATISTICS IO ON
SET STATISTICS TIME ON
SELECT CustomerId, OrderDate,Freight FROM Orders WHERE ShipCity = 'Berlin'

SELECT CustomerId, OrderDate,Freight FROM Orders WHERE CustomerID = 'ALFKI'

--JOIN Algoritmalarý
-- Nested Loop
-- Hash Match
-- Merge Join 

-- 1997 yýlýnda hangi müþteri hangi tarihte ne kadar ödemiþ?
SELECT 
   c.CompanyName, OrderDate, Freight
FROM Customers c JOIN Orders o
ON o.CustomerID = c.CustomerID
WHERE o.OrderDate > '1997-01-01'

-- Hangi müþteri, toplam kaç adet sipariþ vermiþ ve toplam ne kadar kargo ödemesi yapmýþ?

SELECT 
   c.CompanyName, COUNT(o.OrderID) AS OrderCount, SUM(Freight) AS TotalFright
FROM Customers c JOIN Orders o
ON o.CustomerID = c.CustomerID
GROUP BY c.CompanyName
ORDER BY TotalFright DESC

SELECT * FROM Orders
WHERE CustomerId = 'VINET' 

-- 100 dolardan fazla tutan kargolarý
-- Hangi çalýþan, hangi sipariþi onaylamýþ, bu sipariþte ne kargo ücreti almýþ ve hangi müþteri sipariþ vermiþ?
SELECT
   e.FirstName, e.LastName,
   o.OrderID,o.OrderDate,
   c.CompanyName
FROM Employees e JOIN Orders o
ON e.EmployeeID = o.EmployeeID
JOIN Customers as c
ON o.CustomerID = c.CustomerId
WHERE o.Freight > 100
ORDER BY o.Freight DESC
-------
SELECT
   e.FirstName, e.LastName,
   o.OrderID,o.OrderDate,
   c.CompanyName
FROM Employees e JOIN Orders o
ON e.EmployeeID = o.EmployeeID
JOIN Customers as c
ON o.CustomerID = c.CustomerId
WHERE o.Freight > 1
ORDER BY o.Freight DESC, o.OrderID ASC

SET STATISTICS IO ON
SELECT OrderDate, ShipCity, OrderID, CustomerID -- INCLUDE
FROM Orders WHERE CustomerID='ALFKI' -- Clustered Index
-- Include'a eklemeden önce 14 logical reads
CREATE NONCLUSTERED INDEX IX_Orders_CustomerId_Covering
ON Orders (CustomerId)
INCLUDE (OrderDate, ShipCity)

CREATE NONCLUSTERED INDEX IX_Orders_CustomerId_OrderDate
ON ORDERS (CustomerID, OrderDate) 

-- 1: Tam prefix:
SELECT OrderID
FROM Orders WHERE CustomerID = 'ALFKI' AND OrderDate > '1997-01-01'


-- 2: Sol prefix eksik:
SELECT OrderID
FROM Orders WHERE  OrderDate > '1997-01-01'

SELECT
   i.name as index_name,
   ips.index_type_desc,
   ips.avg_fragmentation_in_percent,
   ips.page_count
FROM sys.dm_db_index_physical_stats(DB_ID('Northwind'),OBJECT_ID('Orders'),NULL,NULL,'LIMITED') AS ips
JOIN sys.indexes AS i
ON ips.object_id = i.object_id
AND ips.index_id = i.index_id
WHERE ips.page_count > 10 -- küçük tablolar için anlamsýz
ORDER BY ips.avg_fragmentation_in_percent DESC
/*
%0 - 5 -> Müdahaleye gerek yok!
%5 - 30   -> DEFRAG edebilirsin
%30+ -> INDEX'i kaldýr yeniden tasarla
*/

DBCC INDEXDEFRAG (Northwind, 'Orders', PK_Orders);
GO

DECLARE @count int
SET @count = 1
WHILE @count < 1000  
  BEGIN 
    INSERT into Orders(CustomerID,EmployeeID, OrderDate) VALUES ('ALFKI',1, GetDate())
	SET @count = @count + 1

  END

  SELECT * FROM Orders

  SELECT ProductName, CategoryID FROM Products
  ORDER BY CategoryID


  --Yýl bazlý satýþ toplamý:
  SET STATISTICS TIME ON;
  SET STATISTICS IO ON;

  -- Yil      Ciro
  -- 1997     250000
  -- 1998     375000
  
  SELECT
    YEAR(o.OrderDate) as Yil , SUM(od.UnitPrice * od.Quantity) as Ciro
  FROM [Orders] o JOIN [Order Details] od
  ON o.OrderID = od.OrderID
  GROUP BY  YEAR(o.OrderDate)
  ORDER BY Yil

  CREATE NONCLUSTERED COLUMNSTORE INDEX CCI_OrderDetails
  ON [Order Details](OrderId, ProductID, UnitPrice, Quantity) 

  -- Kullanýlmayan Index'leri nasýl bulurum?

  CREATE VIEW IX_Usage_Report
  AS
  SELECT
    OBJECT_NAME(i.object_id) as tabloAdi,
	i.name as IndexAdi,
	i.type_desc as TipAciklamasi,
	ISNULL(us.user_seeks,0) as seekSayisi,
	ISNULL(us.user_scans,0) as scanSayisi,
	ISNULL(us.user_lookups,0) as lookupSayisi,
	ISNULL(us.user_updates,0) as guncelleme_maaliyeti,
	us.last_user_seek,
	us.last_user_scan

  FROM sys.indexes i LEFT JOIN sys.dm_db_index_usage_stats us
  ON i.object_id = us.object_id 
     AND i.index_id = us.index_id
	 AND us.database_id = DB_ID()
  JOIN sys.objects o
  ON i.object_id = o.object_id
  WHERE i.is_primary_key = 0 
       AND i.type >0 
	   AND i.auto_created = 0
	   AND OBJECTPROPERTY(i.object_id, 'IsUserTable') = 1


SELECT * FROM IX_Usage_Report ORDER BY guncelleme_maaliyeti DESC

