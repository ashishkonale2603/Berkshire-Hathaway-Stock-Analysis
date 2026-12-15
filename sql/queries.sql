create database BerkshireHathawayStockData;

select * from dbo.stock_data;

EXEC sp_rename 'stock_data.Date', 'stock_date', 'COLUMN';
EXEC sp_rename 'stock_data.Adj_Close', 'adj_close', 'COLUMN';
EXEC sp_rename 'stock_data.Close', 'close_price', 'COLUMN';
EXEC sp_rename 'stock_data.High', 'high_price', 'COLUMN';
EXEC sp_rename 'stock_data.Low', 'low_price', 'COLUMN';
EXEC sp_rename 'stock_data.Open', 'open_price', 'COLUMN';
EXEC sp_rename 'stock_data.Volume', 'volume', 'COLUMN';


select count(*) as total_days from dbo.stock_data;

select count(*) as null_val from dbo.stock_data where high_price is null;
select count(*) as null_val from dbo.stock_data where low_price is null;
select count(*) as null_val from dbo.stock_data where close_price is null;
select count(*) as null_val from dbo.stock_data where open_price is null;

select
	YEAR(stock_date) as yr,
	MAX(high_price) as year_high,
	MIN(low_price) as year_low,
	ROUND(AVG(close_price),2) as avg_close,
	SUM(Volume) as total_volume
from dbo.stock_data
group by YEAR(Date)
order by yr;

SELECT 
    stock_date,
    close_price,
    ROUND(((close_price - LAG(close_price) OVER (ORDER BY stock_date)) 
        / LAG(close_price) OVER (ORDER BY stock_date)) * 100, 2) AS daily_return_pct,
    ROUND(AVG(close_price) OVER (
        ORDER BY stock_date ROWS BETWEEN 49 PRECEDING AND CURRENT ROW
    ), 2) AS ma_50
FROM stock_data;