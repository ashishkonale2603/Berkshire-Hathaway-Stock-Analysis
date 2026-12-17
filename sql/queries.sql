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



SELECT
    COUNT(*) AS total_rows,
    MIN([stock_date]) AS start_date,
    MAX([stock_date]) AS end_date,
    SUM(CASE WHEN [low_price] > [open_price] OR [low_price] > [close_price] OR [high_price] < [open_price] OR [high_price] < [close_price] THEN 1 ELSE 0 END) AS ohlc_violations,
    SUM(CASE WHEN [Volume] = 0 THEN 1 ELSE 0 END) AS zero_volume_days,
    SUM(CASE WHEN [close_price] <> [adj_close] THEN 1 ELSE 0 END) AS adj_close_diff_rows
FROM dbo.stock_data;


CREATE OR ALTER VIEW vw_stock_analytics AS
WITH base_returns AS (
    SELECT
        [stock_date],
        [open_price], [high_price], [low_price], [close_price], [adj_close], [Volume],
        LAG([adj_close]) OVER (ORDER BY [stock_date]) AS prev_adj_close,
        ([adj_close] / NULLIF(LAG([adj_close]) OVER (ORDER BY [stock_date]), 0)) - 1 AS daily_return,
        ([high_price] - [low_price]) AS daily_range,
        ([high_price] - [low_price]) / NULLIF([open_price], 0) AS daily_range_pct,
        MAX([adj_close]) OVER (ORDER BY [stock_date] ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_peak
    FROM dbo.stock_data
),
rolling_metrics AS (
    SELECT
        *,
        ([adj_close] / NULLIF(running_peak, 0)) - 1 AS drawdown,
        STDEV(daily_return) OVER (ORDER BY [stock_date] ROWS BETWEEN 29 PRECEDING AND CURRENT ROW) * SQRT(252) AS vol_30d_ann,
        STDEV(daily_return) OVER (ORDER BY [stock_date] ROWS BETWEEN 89 PRECEDING AND CURRENT ROW) * SQRT(252) AS vol_90d_ann,
        AVG(CAST([volume] AS FLOAT)) OVER (ORDER BY [stock_date] ROWS BETWEEN 19 PRECEDING AND CURRENT ROW) AS vol_ma_20d
    FROM base_returns
)
SELECT
    *,
    CASE WHEN vol_ma_20d > 0 THEN [volume] / vol_ma_20d ELSE NULL END AS volume_multiple,
    CASE WHEN [volume] >= 2.0 * vol_ma_20d THEN 1 ELSE 0 END AS is_volume_spike_2x
FROM rolling_metrics;

