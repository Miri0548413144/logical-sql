
SELECT * FROM SalesPerson;                        
SELECT * FROM Items;
SELECT * FROM SalesHeader;
SELECT * FROM SalesLine;
--INDEX
SET STATISTICS IO, TIME ON;
GO
CREATE NONCLUSTERED INDEX IX_SalesLine_ItemCode_Agg
ON dbo.SalesLine (ItemCode)
INCLUDE (Qty, LineSum, DocNum)
WITH (DROP_EXISTING = ON, ONLINE = ON);

CREATE NONCLUSTERED INDEX IX_SalesLine_ItemCode_DocNum
ON dbo.SalesLine (ItemCode, DocNum);

CREATE NONCLUSTERED INDEX IX_SalesHeader_SalesPerson_Doc
ON dbo.SalesHeader (SalesPersonCode, DocNum);

CREATE NONCLUSTERED INDEX IX_SalesLine_Doc_Item
ON dbo.SalesLine (DocNum, ItemCode);

CREATE NONCLUSTERED INDEX IX_SalesLine_Doc_Item_Qty
ON dbo.SalesLine (DocNum, ItemCode)
INCLUDE (Qty);

CREATE NONCLUSTERED INDEX IX_SalesHeader_SalesPerson_DocDate
ON dbo.SalesHeader (SalesPersonCode, DocNum)
INCLUDE (DocDate);

CREATE NONCLUSTERED INDEX IX_SalesLine_Doc_LineSum
ON dbo.SalesLine (DocNum)
INCLUDE (LineSum);

CREATE NONCLUSTERED INDEX IX_SalesHeader_SalesPerson_Doc_Discount
ON dbo.SalesHeader (SalesPersonCode, DocNum)
INCLUDE (DocDiscount);

CREATE NONCLUSTERED INDEX IX_SalesLine_Doc_LineSum2
ON dbo.SalesLine (DocNum)
INCLUDE (LineSum);

--1
SELECT [ItemCode], SUM([Qty]) as TotalQty, SUM([LineSum]) as TotalLineSum, count([DocNum]) as CountDocNum
FROM [dbo].[SalesLine]
GROUP BY [ItemCode]
--2 אחרי שקיבצנו לפי חשבונית, בודקים האם כמות הפעמים שהערך מופיע לאחר ביטול כפילויות  שווה 2 
SELECT [DocNum]
FROM [dbo].[SalesLine] 
WHERE [ItemCode] IN (3611010,3611600)
GROUP BY [DocNum]
HAVING COUNT(DISTINCT [ItemCode]) =2
--3 השוואה בין כמות המוצרים שמכר כל סוכן לבין כמות המוצרים הללית בטבלה
SELECT SP.[SalesPersonName]
FROM [dbo].[SalesHeader] SH JOIN [dbo].[SalesLine] SL ON SH.[DocNum] = SL.[DocNum]
      JOIN [dbo].[SalesPerson] SP ON SH.[SalesPersonCode]=SP.[SalesPersonCode]
GROUP BY SP.[SalesPersonName]
HAVING COUNT(DISTINCT SL.[ItemCode]) = (SELECT COUNT(*) FROM [dbo].[Items])
--4
--הפריטים שנמכרו אצל מי שמכר הכי מגוון
;
WITH SalesCountItem AS
	(SELECT TOP 1 SH.[SalesPersonCode]
       FROM [dbo].[SalesHeader] SH JOIN [dbo].[SalesLine] SL ON SH.[DocNum] = SL.[DocNum]
	   GROUP BY  SH.[SalesPersonCode]
	   ORDER BY COUNT(DISTINCT SL.[ItemCode]) DESC),
 SCI AS
(SELECT DISTINCT [ItemCode]
FROM [dbo].[SalesLine] SL JOIN [dbo].[SalesHeader] SH ON SH.[DocNum] = SL.[DocNum]
     JOIN SalesCountItem SCI ON SCI.[SalesPersonCode]=SH.[SalesPersonCode]),
--הפריטים שנמכרו אצל מי שמכר הכי הרבה
 SalesCount AS
	(SELECT TOP 1 SH.[SalesPersonCode]
       FROM [dbo].[SalesHeader] SH JOIN [dbo].[SalesLine] SL ON SH.[DocNum] = SL.[DocNum]
	   GROUP BY  SH.[SalesPersonCode]
	   ORDER BY COUNT( SL.[ItemCode]) DESC),
 SC AS
(SELECT DISTINCT [ItemCode]
FROM [dbo].[SalesLine] SL JOIN [dbo].[SalesHeader] SH ON SH.[DocNum] = SL.[DocNum]
     JOIN SalesCount SC ON SC.[SalesPersonCode]=SH.[SalesPersonCode]),
-- הפריטים שנמכרו אצל מי שהמגוון נמוך ביותר
 SalesMinCount AS
		(SELECT TOP 1 SH.[SalesPersonCode]
       FROM [dbo].[SalesHeader] SH JOIN [dbo].[SalesLine] SL ON SH.[DocNum] = SL.[DocNum]
	   GROUP BY  SH.[SalesPersonCode]
	   ORDER BY COUNT(DISTINCT SL.[ItemCode])),
 SMC AS
 (SELECT DISTINCT [ItemCode]
FROM [dbo].[SalesLine] SL JOIN [dbo].[SalesHeader] SH ON SH.[DocNum] = SL.[DocNum]
     JOIN SalesMinCount SMC ON SMC.[SalesPersonCode]=SH.[SalesPersonCode])
SELECT I.[ItemCode]
FROM [dbo].[Items] I
WHERE I.[ItemCode] IN (SELECT [ItemCode] FROM SCI)
AND I.[ItemCode] IN (SELECT [ItemCode] FROM SC)
AND I.[ItemCode]NOT IN (SELECT [ItemCode] FROM SMC);

--5 ממוצע מכירות לפריט אצל איש מכירות
; 
WITH SalesAvgItem AS
(SELECT [SalesPersonCode],COUNT(DISTINCT[ItemCode]) AS ItemsCount,SUM([Qty]) AS TotalQty,SUM([Qty])*1.0/COUNT(DISTINCT[ItemCode]) AS AvgSalesAmount
FROM [dbo].[SalesLine] SL JOIN [dbo].[SalesHeader] SH ON SH.[DocNum] = SL.[DocNum]
GROUP BY [SalesPersonCode])

SELECT SH.[SalesPersonCode],SL.[ItemCode],SUM(SL.[Qty]),SAI.AvgSalesAmount
FROM [dbo].[SalesLine] SL JOIN [dbo].[SalesHeader] SH ON SH.[DocNum] = SL.[DocNum]
JOIN SalesAvgItem SAI ON SH.[SalesPersonCode]= SAI.[SalesPersonCode]
GROUP BY SH.[SalesPersonCode],SL.[ItemCode],SAI.AvgSalesAmount
HAVING SUM(SL.[Qty])< SAI.AvgSalesAmount

--6

;WITH Sales AS (
    SELECT 
        SH.SalesPersonCode,
        SUM(SL.LineSum) AS TotalSales,
        SUM(SL.LineSum) * 100.0 / (SELECT SUM(LineSum) FROM dbo.SalesLine) AS Perc
    FROM dbo.SalesLine SL
    JOIN dbo.SalesHeader SH ON SH.DocNum = SL.DocNum
    GROUP BY SH.SalesPersonCode
),
SumPerc AS (
    SELECT *,
           SUM(Perc) OVER (ORDER BY TotalSales DESC) AS SumP
    FROM Sales
),
TopSellers AS (
    SELECT SalesPersonCode
    FROM SumPerc
    WHERE SumP <= 88
)
SELECT 
    SH.SalesPersonCode,
    SL.LineSum,
    SH.DocNum,
    SH.DocDate
FROM dbo.SalesLine SL
JOIN dbo.SalesHeader SH ON SH.DocNum = SL.DocNum
JOIN TopSellers TS ON TS.SalesPersonCode = SH.SalesPersonCode
ORDER BY SH.SalesPersonCode, SH.DocDate;

--7
SELECT SH.[SalesPersonCode], SUM(SL.[LineSum]-SH.[DocDiscount]),
	(SELECT  SUM(SL2.[LineSum]-SH2.[DocDiscount])*1.0/COUNT(DISTINCT SH2.[DocNum])
	FROM [dbo].[SalesHeader] SH2 JOIN [dbo].[SalesLine] SL2 ON SH2.[DocNum] = SL2.[DocNum]
	WHERE SH2.[SalesPersonCode]=SH.[SalesPersonCode])
FROM [dbo].[SalesHeader] SH JOIN [dbo].[SalesLine] SL ON SH.[DocNum] = SL.[DocNum]
GROUP BY SH.[SalesPersonCode]