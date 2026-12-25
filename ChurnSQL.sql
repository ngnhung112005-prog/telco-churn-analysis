
--================================
-- 1. ktra dữ liệu
--================================
-- ktra xem dl có bị trùng kh
SELECT
    *,COUNT(*) AS dup_count
FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn]
GROUP BY
   [customerID], gender, [SeniorCitizen], [Partner],[Dependents], [tenure],[PhoneService], 
   [MultipleLines], [InternetService],[OnlineSecurity],[OnlineBackup],[DeviceProtection],[TechSupport],
   [StreamingTV], [StreamingMovies], [Contract], [PaperlessBilling], [PaymentMethod], [MonthlyCharges], 
   [TotalCharges], [Churn]
HAVING COUNT(*) > 1;
--hoặc
WITH ranked_rows AS (
    SELECT
        *, ROW_NUMBER() OVER (PARTITION BY customerid ORDER BY customerid) AS rn
    FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn])
SELECT *
FROM ranked_rows
WHERE rn > 1;
-- => dl kh trùng
-- Ktra xem dl có mising kh
DECLARE @sql NVARCHAR(MAX) = N'SELECT COUNT(*) AS total_rows';
SELECT @sql += N', SUM(CASE WHEN ' + QUOTENAME(COLUMN_NAME) + N' IS NULL THEN 1 ELSE 0 END) AS ' + QUOTENAME(COLUMN_NAME + '_null')
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'WA_Fn-UseC_-Telco-Customer-Churn'

SET @sql += N' FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn];'
EXEC sp_executesql @sql;
-- => chỉ có TotalCharges missing 11 
select *
from [dbo].[WA_Fn-UseC_-Telco-Customer-Churn]
where [TotalCharges] is null
-- thấy những vị trí TotalCharges null thì thường có Tenure =0 
-- kiểm tra lại xem tenure mà bằng 0 thì TotalCharges có giá trị không
SELECT COUNT(*) FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn]
WHERE tenure = '0' AND [TotalCharges] is not null;
/*
thấy vs những quan sát có totalcharges bằng 0 thì tenure cx bằng 0 và ngược lại -> tức là thời gian gắn bó chưa nổi 1 tháng nên ch tính đc tổng chi trả
-> xử lý null thành 0
*/
-- ktra xem cột phân loại các nhãn có thống nhất kh (xem ở excel cho dễ)
SELECT Churn, COUNT(*) FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn] GROUP BY Churn -- group theo nhóm r xem
-- ktra xem cột số có ép kiểu đc kh
SELECT customerID, TotalCharges FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn] WHERE TRY_CAST(TotalCharges AS DECIMAL(10,2)) IS NULL;
SELECT customerID, tenure FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn] WHERE TRY_CAST(tenure AS INT) IS NULL;
SELECT customerID, MonthlyCharges FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn] WHERE TRY_CAST(MonthlyCharges AS DECIMAL(10,2)) IS NULL;

select totalCharges, customerID
from [dbo].[WA_Fn-UseC_-Telco-Customer-Churn]
where [TotalCharges] is null and customerID in (SELECT customerID FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn] WHERE TRY_CAST(TotalCharges AS DECIMAL(10,2)) IS NULL) 
--=> các gtri kh ép kiểu đc chính là các gtri null đã xđ ở trên
-- ktra khoảng gtri
SELECT MIN(TRY_CAST(tenure AS INT)) AS min_t, MAX(TRY_CAST(tenure AS INT)) AS max_t,
       MIN(TRY_CAST(MonthlyCharges AS DECIMAL(10,2))) AS min_m, MAX(TRY_CAST(MonthlyCharges AS DECIMAL(10,2))) AS max_m,
       MIN(TRY_CAST(TotalCharges AS DECIMAL(10,2))) AS min_tc, MAX(TRY_CAST(TotalCharges AS DECIMAL(10,2))) AS max_tc
FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn]
--===========================================
--2 xử lý, làm sạch dl
--===========================================
--ép kiểu các biến sang số để tính toán, xử lý mising ở cột totalCharges thành 0 và chia tgian gắn bó thành các nhóm
IF OBJECT_ID('dbo.churn_clean', 'U') IS NOT NULL
    DROP TABLE dbo.churn_clean;
GO

SELECT
    customerID,
    gender,
    CAST(SeniorCitizen AS INT)              AS SeniorCitizen,
    Partner,
    Dependents,
    CAST(tenure AS INT)                     AS tenure,
    PhoneService,
    MultipleLines,
    InternetService,
    OnlineSecurity,
    OnlineBackup,
    DeviceProtection,
    TechSupport,
    StreamingTV,
    StreamingMovies,
    Contract,
    PaperlessBilling,
    PaymentMethod,
    CAST(MonthlyCharges AS DECIMAL(10,2))   AS MonthlyCharges,
    ISNULL(TRY_CAST(NULLIF(LTRIM(RTRIM(TotalCharges)), '') AS DECIMAL(10,2)), 0) AS TotalCharges,
    CASE WHEN Churn = 'Yes' THEN 1 ELSE 0 END AS ChurnFlag,
    CASE WHEN CAST(tenure AS INT) <= 12 THEN '1. 0-12'
         WHEN CAST(tenure AS INT) <= 24 THEN '2. 13-24'
         WHEN CAST(tenure AS INT) <= 48 THEN '3. 25-48'
         ELSE '4. 49+' END                  AS TenureGroup
INTO dbo.churn_clean
FROM [dbo].[WA_Fn-UseC_-Telco-Customer-Churn]

-- ktra lại dl sau khi làm sạch
 
DECLARE @sql NVARCHAR(MAX) = N'SELECT COUNT(*) AS total_rows';
SELECT @sql += N', SUM(CASE WHEN ' + QUOTENAME(COLUMN_NAME) + N' IS NULL THEN 1 ELSE 0 END) AS ' + QUOTENAME(COLUMN_NAME + '_null')
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'churn_clean';

SET @sql += N' FROM [dbo].[churn_clean];';
EXEC sp_executesql @sql;
--===============================
--4 phân tích
--===============================
--a) Tính toán tỷ lệ khách hàng rời bỏ hợp đồng theo loại hợp đồng và thời hạn hợp đồng 
select count(customerID) as total_customer
from churn_clean
-- churn chung
select  count(*) total_customer, sum(ChurnFlag) customer_churned, round(cast(sum(ChurnFlag) as float)*100/count(*),2) churn_rate
from  churn_clean
-- churn theo hợp đồng
select contract, count(*) customer_per_contract, sum(ChurnFlag) churned_per_contract, round(cast(sum(ChurnFlag) as float)*100/count(*),2) churn_rate_contract
from churn_clean
group by Contract
-- churn theo thời gian găn bó
select TenureGroup, count(*) customer_per_tenure, sum(ChurnFlag) churned_per_tenure, round(cast(sum(ChurnFlag) as float)*100/count(*),2) churn_rate_tenure
from churn_clean
group by TenureGroup
-- churn kết theo hợp đồng và thời gian gắn bó
select contract,TenureGroup, count(*) customer_per_tenure, sum(ChurnFlag) churned_per_tenure, round(cast(sum(ChurnFlag) as float)*100/count(*),2) churn_rate_tenure
from churn_clean
group by contract,TenureGroup
order by contract,TenureGroup

--b) Dịch vụ bổ sung và churn, kiểm soát tenure
select [TenureGroup],[DeviceProtection], count(*) customers, sum(ChurnFlag) churned,
round(cast(sum(ChurnFlag) as float)*100/count(*),2) churn_rate
from churn_clean
where [InternetService] <> 'NO'
group by [TenureGroup], [DeviceProtection]
order by [TenureGroup], [DeviceProtection]

--hoặc làm cả 6 dvu
SELECT v.Service, c.TenureGroup, v.Status,
       COUNT(*)                                        AS Customers,
       ROUND(cast(SUM(c.ChurnFlag)as float)*100 / COUNT(*), 2)   AS ChurnRate
FROM dbo.churn_clean AS c
CROSS APPLY (VALUES
    ('OnlineSecurity',   c.OnlineSecurity),
    ('OnlineBackup',     c.OnlineBackup),
    ('DeviceProtection', c.DeviceProtection),
    ('TechSupport',      c.TechSupport),
    ('StreamingTV',      c.StreamingTV),
    ('StreamingMovies',  c.StreamingMovies)
) AS v(Service, Status)
WHERE c.InternetService <> 'No'
GROUP BY v.Service, c.TenureGroup, v.Status
ORDER BY v.Service, c.TenureGroup, v.Status;
-- Chênh lệch churn giữa "không có" và "có" dịch vụ, theo từng nhóm tenure
WITH t AS (
    SELECT v.Service, c.TenureGroup, v.Status,
          round(cast(SUM(c.ChurnFlag) as float),2)*100 / COUNT(*) AS ChurnRate
    FROM dbo.churn_clean AS c
    CROSS APPLY (VALUES
        ('OnlineSecurity',   c.OnlineSecurity),
        ('OnlineBackup',     c.OnlineBackup),
        ('DeviceProtection', c.DeviceProtection),
        ('TechSupport',      c.TechSupport),
        ('StreamingTV',      c.StreamingTV),
        ('StreamingMovies',  c.StreamingMovies)
    ) AS v(Service, Status)
    WHERE c.InternetService <> 'No'
    GROUP BY v.Service, c.TenureGroup, v.Status
)
SELECT Service, TenureGroup,
       ROUND(MAX(CASE WHEN Status = 'No'  THEN ChurnRate END), 2) AS ChurnRate_No,
       ROUND(MAX(CASE WHEN Status = 'Yes' THEN ChurnRate END), 2) AS ChurnRate_Yes,
       ROUND(MAX(CASE WHEN Status = 'No'  THEN ChurnRate END)
           - MAX(CASE WHEN Status = 'Yes' THEN ChurnRate END), 2) AS Chenh_lech_Rate
FROM t
GROUP BY Service, TenureGroup
ORDER BY Service, TenureGroup

