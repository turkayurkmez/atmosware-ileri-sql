SELECT 
   wait_type,
   wait_time_ms,
   waiting_tasks_count,
   ROUND(wait_time_ms * 1.0 / waiting_tasks_count ,2) as avg_wait_ms
FROM sys.dm_os_wait_stats
WHERE wait_time_ms > 0 
     AND wait_type NOT IN ('CLR_SEMAPHORE', 'LAZYWRITER', 'RESOURCE_QUEUE')

ORDER BY wait_time_ms DESC

GO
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
-- Query Store
SELECT
 qt.query_sql_text, rs.avg_duration, rs.avg_cpu_time, rs.avg_logical_io_reads, qp.plan_id, qp.is_forced_plan
FROM sys.query_store_query_text qt 
JOIN sys.query_store_query q  ON qt.query_text_id = q.query_text_id
JOIN sys.query_store_plan qp ON q.query_id = qp.query_id
JOIN sys.query_store_runtime_stats rs ON qp.plan_id = rs.plan_id

-- Parameter Sniffing:

CREATE OR ALTER PROC GetOrdersByCustomer
  @CustomerId nchar(5)
 WITH RECOMPILE -- Parametre deðeri deðiþirse, Recompile et
AS
  SELECT OrderID, OrderDate, ShipCountry FROM Orders
  WHERE CustomerID = @CustomerId


GetOrdersByCustomer 'BERGS'
GO
GetOrdersByCustomer 'ALFKI'

SELECT session_id,
       SUM(user_objects_alloc_page_count) as user_pages,
	   SUM(internal_objects_alloc_page_count) as internal_pages
	   
FROM sys.dm_db_session_space_usage
WHERE session_id > 50
GROUP BY session_id
ORDER BY internal_pages DESC









