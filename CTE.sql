SELECT
  CategoryName, ROUND(AVG(UnitPrice),2) as ortalama_fiyat
FROM Categories JOIN Products
ON Categories.CategoryID = Products.CategoryID
GROUP BY CategoryName

-- Kategori bazýnda toplam satýþ:
-- CategoryName    Ciro
---------------------------
SELECT
  c.CategoryName, SUM(od.UnitPrice * od.Quantity) as Ciro
FROM Categories c JOIN Products p
ON c.CategoryId = p.CategoryID
JOIN [Order Details] od
ON od.ProductID = p.ProductID
GROUP BY c.CategoryName


-- ayný kategori altýndaki ürünlerin ne kadar satýldýðýný görmek istiyorum
SELECT
  p.ProductName, 
  p.UnitPrice,  
  od.UnitPrice * od.Quantity as UrunSatisi,
  SUM(od.UnitPrice * od.Quantity) OVER (PARTITION BY p.CategoryID) as KategoriToplamSatis

FROM Categories c JOIN Products p
ON c.CategoryId = p.CategoryID
JOIN [Order Details] od
ON od.ProductID = p.ProductID


-- Sýralama fonkisiyonlarý ile ürün kategorisinin satýþ içindeki pozisyonlarý
SELECT
  p.ProductName, 
  c.CategoryName,  
  SUM(od.UnitPrice * od.Quantity) AS ToplamSatis,
  ROW_NUMBER() OVER (PARTITION BY c.CategoryName ORDER BY SUM(od.UnitPrice * od.Quantity) DESC) RowNumber, -- Ayný olsa bile farklý sayýlar 
  RANK() OVER (PARTITION BY c.CategoryName ORDER BY SUM(od.UnitPrice * od.Quantity) DESC) 'Rank', -- Ayný deðerlere ayný sayýlar, bir sonrakine atlar
  DENSE_RANK()  OVER (PARTITION BY c.CategoryName ORDER BY SUM(od.UnitPrice * od.Quantity) DESC) 'Dense_Rank' -- Ayný deðerlere ayný sayýlar, bir sonrakine atlamaz  
FROM Categories c JOIN Products p
ON c.CategoryId = p.CategoryID
JOIN [Order Details] od
ON od.ProductID = p.ProductID
GROUP BY  p.ProductName, c.CategoryName

-- Kategori bazýnda kümülatif satýþ miktarý

SELECT
  c.CategoryName,
  o.OrderDate,
  od.Quantity,
  
  SUM(od.Quantity) OVER (
  PARTITION BY p.CategoryID 
  order by o.OrderDate
  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW 
  --UNBOUNDED PRECEDING: "EN BAÞTAN BAÞLA"
  --CURRENT ROW: "ÞU ANKÝ SATIRDA DUR"
  --Bu satýrýn anlamlý olmasý için ORDER BY zorunludur
  ) as KumulatifMiktar

FROM Categories c JOIN Products p
ON c.CategoryId = p.CategoryID
JOIN [Order Details] od
ON od.ProductID = p.ProductID
JOIN Orders o 
ON o.OrderID = od.OrderID
WHERE YEAR(OrderDate)=1996 AND MONTH(OrderDate)=7

--NTILE:
--Müþterileri toplam sipariþlerine (ödeme) göre 4 dilime ayýralým:
SELECT c.CompanyName,
SUM(od.Quantity * od.UnitPrice) as ToplamTutar,
NTILE(10) OVER (ORDER BY SUM(od.Quantity * od.UnitPrice) DESC ) as Dilim

FROM Customers c JOIN Orders o
ON c.CustomerID = o.CustomerID
JOIN [Order Details] od
ON od.OrderID = o.OrderId
GROUP BY c.CompanyName
ORDER BY ToplamTutar DESC

--- Common Table Expressions (CTE)
-- Ürün kategorisi bazýnda en yüksek satýþlý 3 ürünü bulmak istiyoruz.
--1. Adým: Kaynak result set'i oluþtur (Geçerli sipariþ detaylarý: Quantity > 0 olanlar!):
--2. Adým: Bu kaynaktan TotalSales, kategori adý ve ürün adýný al.
--3. Adým: 2. Adýmdaki kaynaðý rn sütununu filtreleyin.
SELECT
  CategoryName, ProductName, TotalSales
FROM
(
  SELECT 
  c.CategoryName,
  p.ProductName,
  SUM(od.Quantity * od.UnitPrice) AS TotalSales,
  ROW_NUMBER() OVER (PARTITION BY c.CategoryName ORDER BY  SUM(od.Quantity * od.UnitPrice) DESC) as rn
FROM
   (
  SELECT ProductID, Quantity,UnitPrice
  FROM [Order Details] WHERE Quantity > 0
   ) as od
JOIN Products p ON od.ProductId = p.ProductID
JOIN Categories c ON c.CategoryID = p.CategoryID
GROUP BY c.CategoryName, p.ProductName
) as ranked
WHERE rn <=3
ORDER BY CategoryName, TotalSales DESC


--1. Adým: Kaynak result set'i oluþtur (Geçerli sipariþ detaylarý: Quantity > 0 olanlar!):
WITH ValidOrderDetails AS 
(
  SELECT ProductID,Quantity,UnitPrice FROM [Order Details] WHERE Quantity > 0
),
--2. Adým: Bu kaynaktan TotalSales, kategori adý ve ürün adýný al.
ProductSales AS
(
   SELECT 
      c.CategoryName,
	  p.ProductName,
	  SUM(ValidOrderDetails.Quantity * ValidOrderDetails.UnitPrice) AS TotalSales
   FROM ValidOrderDetails JOIN Products p
        ON p.ProductID = ValidOrderDetails.ProductID
   JOIN Categories c
        ON c.CategoryID = p.CategoryID
   GROUP BY  c.CategoryName, p.ProductName
),
--3. Adým: Her kategori içinde sýrala
RankedProducts AS
(
   SELECT 
     CategoryName,
	 ProductName,
	 TotalSales,
	 ROW_NUMBER() OVER (Partition by CategoryName ORDER BY TotalSales DESC) AS rn
   FROM ProductSales
)

--Son adým: sadece ilk 3'ü al:
SELECT 
   CategoryName, ProductName, TotalSales
FROM RankedProducts WHERE rn <=3
ORDER BY CategoryName, TotalSales DESC

-- Müþterileri sipariþ toplamýna göre 'YÜKSEK','ORTA','DÜÞÜK' gibi segmentlere ayýrmak istiyoruz.

--1. Kaynak: Her müþterinin, ne kadar tutarýnda toplam alýþ yaptýðýný bul:
WITH CustomerTotals 
as
(
  SELECT
  o.CustomerID,
  SUM(od.Quantity * od.UnitPrice) as TotalRevenue
FROM Orders o JOIN [Order Details] od
ON o.OrderID = od.OrderID
GROUP BY o.CustomerID
),

CustomersSegments as
(
  SELECT
    CustomerID, TotalRevenue,
	CASE 
	   WHEN TotalRevenue >= 10000 THEN 'Yüksek'
	   WHEN TotalRevenue >= 5000 THEN 'orta'
	   ELSE 'Düþük'
	END as Segment
  FROM CustomerTotals
)

SELECT
 Segment,
 COUNT(*) as CustomersCount,
 SUM(TotalRevenue) as SegmentTotal,
 AVG(TotalRevenue) as SegmentAvg
FROM CustomersSegments
GROUP BY Segment
ORDER BY SegmentTotal DESC

-- Para bazýnda en çok kazandýran Satýþ danýþmanlarým kimler ve en çok hangi müþterilere satýþ yapmýþlar?



SELECT FirstName, EmployeeID, ReportsTo FROM Employees
--RECURSIVE CTE

WITH EmployeeHierarchy as 
(
  --1. Anchor 
  SELECT EmployeeID, FirstName, LastName, ReportsTo,0 AS 'LEVEL'
  FROM Employees WHERE EmployeeID = 2

  UNION ALL
  --2. Recursive
  SELECT e.EmployeeID, e.FirstName, e.LastName, e.ReportsTo, eh.LEVEL + 1
  FROM Employees e JOIN EmployeeHierarchy eh
  ON e.ReportsTo = eh.EmployeeID
)

SELECT FirstName, LastName, REPLICATE('-----',LEVEL) + FirstName AS 'Girintili Ýsim' FROM EmployeeHierarchy
ORDER BY LEVEL 
OPTION (MAXRECURSION 2) --En fazla 2 kez dönebilirsin!


-- CTE OLMADAN:
SELECT
   Calisan.FirstName, Calisan.LastName, Müdür.FirstName + ' ' + Müdür.LastName as 'Md'
FROM Employees as Calisan LEFT JOIN Employees as Müdür
ON Calisan.ReportsTo = Müdür.EmployeeId

SELECT
 *
FROM sys.query_store_query_text qt 
JOIN sys.query_store_query q  ON qt.query_text_id = q.query_text_id
JOIN sys.query_store_plan qp ON q.query_id = qp.query_id
JOIN sys.query_store_runtime_stats rs ON qp.plan_id = rs.plan_id


USE master
GO
ALTER DATABASE Northwind
SET QUERY_STORE = ON
    (
      OPERATION_MODE = READ_WRITE,
      CLEANUP_POLICY = ( STALE_QUERY_THRESHOLD_DAYS = 90 ),
      DATA_FLUSH_INTERVAL_SECONDS = 900,
      MAX_STORAGE_SIZE_MB = 1000,
      INTERVAL_LENGTH_MINUTES = 60,
      SIZE_BASED_CLEANUP_MODE = AUTO,
      QUERY_CAPTURE_MODE = CUSTOM,
      QUERY_CAPTURE_POLICY = (
        STALE_CAPTURE_POLICY_THRESHOLD = 24 HOURS,
        EXECUTION_COUNT = 30,
        TOTAL_COMPILE_CPU_TIME_MS = 1000,
        TOTAL_EXECUTION_CPU_TIME_MS = 100
      )
    );

