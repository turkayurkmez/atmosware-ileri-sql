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
