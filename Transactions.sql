/*
  ACID ilkesi
  1. Atomicity: Ya hepsi ya hiçbiri 
  2. Consistency: Transaction bitene kadar, ihlal edilen, durumu bozan kurallar düzelmiþ olmalýdýr.
  3. Isolation: Ayný anda çalýþan iki transaction, birbirlerinin tamamlanmamýþ iþerini görmemeli
  4. Durability: Commit edildi ama kayboldu diye bir þey yok!
*/

--Hatalý Transaction:

BEGIN TRANSACTION
   INSERT into Orders(CustomerID, EmployeeID,OrderDate) 
            values   ('ALFKI',1,GETDATE())
   INSERT into [Order Details] (OrderID, ProductID,Quantity,UnitPrice)
            values   (SCOPE_IDENTITY(), 100,10,500) -- ProductID 100 yok! 
COMMIT TRANSACTION

SELECT @@TranCount AS AcikTransactionSayisi
SELECT TOP 1 * from Orders ORDER BY OrderID DESC


BEGIN TRY
   BEGIN TRAN CreateOrder
       INSERT into Orders(CustomerID, EmployeeID,OrderDate) 
            values   ('ALFKI',1,GETDATE())

		--SAVE TRAN OrderCreated

       BEGIN TRAN CreateDetails 
			INSERT into [Order Details] (OrderID, ProductID,Quantity,UnitPrice)
			values   (SCOPE_IDENTITY(), 100,10,500) -- ProductID 100 yok! 
	   COMMIT TRAN CreateDetails
   COMMIT TRAN CreateOrder
END TRY

BEGIN CATCH
  --IF XACT_STATE() = -1 -- Bu fonksiyonun üç deðeri olabilir. -1 [Transcation açýk rollback ok] , 0 [Açýk tran. yok], 1 [tran açýk ve commit olabilir]   
	 ROLLBACK TRANSACTION
  --ELSE IF XACT_STATE()=1
    -- COMMIT TRAN

  SELECT XACT_STATE() as TransactionDurumu,
         Error_Message() as Hata
END CATCH


CREATE OR ALTER PROC createOrderForOneProduct
  @customerId nchar(5),
  @productId int,
  @quantity int
AS
 BEGIN TRY
   BEGIN TRAN T1
      INSERT into Orders (CustomerID,OrderDate) values (@customerId, GETDATE())
	  BEGIN TRAN T2
	    Declare @price money
		SELECT @price = UnitPrice FROM Products WHERE ProductID = @productId
	    INSERT into [Order Details](OrderID,ProductID,Quantity,UnitPrice)
		      values(SCOPE_IDENTITY(), @productId,@quantity, @price)
		BEGIN TRAN T3
			UPDATE Products SET UnitsInStock = UnitsInStock - @quantity
			WHERE ProductId = @productId
		COMMIT TRAN
	  COMMIT TRAN
   COMMIT TRAN 
 END TRY

 BEGIN CATCH
   ROLLBACK TRAN 
 END CATCH




SELECT TOP 1 * FROM Orders WHERE CustomerID = 'BERGS' ORDER BY OrderDate DESC

createOrderForOneProduct 'BERGS',18,6

SELECT UnitsInStock FROM Products WHERE ProductID = 18


-- Concurrenncy ve Isolation
--Anomaliler:
/*
1. Dirty Read: Commit edilmemiþ veriyi okumak. 
2. Non-Repetable Read: Ayný transaction içinde ayný sorgu iki kez çalýþtýrýldýðýnda farklý deðer dönüyorsa
3. Phantom Read: 2. Anomaliden tek farký satýr sayýsýnýn farklý olmasýdýr.

Isolation Levels:

      |--READ UNCOMMITED -- READ COMMITED -- REPEATABLE READ -- SERIALIZABLE     |
Hýzlý ve Riskli                                                          Yavaþ ve Güvenli

-- Lock Türleri
-- S: Shared -> Okuma içindir. Yazma için uygun deðil
-- X: Exclusive -> Yazma için, baþka hiçbir lock türüyle uygun deðil.
-- U: Update -> Update gerçekleþmeden hemen önce çalýþýr. Deadlock riskini azaltýr.
-- I: Intent -> Tablo'da ne tür bir lock, satýrda nasýl bekleneceðini belirler


*/

SELECT CustomerID, COUNT(OrderID) FROM Orders
GROUP BY customerId

BEGIN TRAN
UPDATE Orders SET Freight = Freight + 1 WHERE OrderId = 10248

