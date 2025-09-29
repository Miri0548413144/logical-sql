CREATE NONCLUSTERED INDEX IX_A_val ON dbo.A(val);

-- בדיקה
SELECT * FROM A;
DECLARE @X INT=32;
--סעיף א
SELECT A1.[val] AS num1,A2.[val] AS num2,A3.[val] AS num3
FROM [dbo].[A] A1 JOIN [dbo].[A] A2 ON A1.[val]<>A2.[val] 
JOIN [dbo].[A] A3 ON A1.[val]<>A3.[val] AND A2.[val]<>A3.[val]
WHERE A1.[val]+A2.[val]+A3.[val]=@X
--סעיף ב
SELECT A1.[val] AS num1,A2.[val] AS num2,A3.[val] AS num3
FROM [dbo].[A] A1 JOIN [dbo].[A] A2 ON A1.[val]<A2.[val] 
JOIN [dbo].[A] A3 ON A1.[val]<A3.[val] AND A2.[val]<A3.[val]
WHERE A1.[val]+A2.[val]+A3.[val]=@X
--סעיף ג
;WITH temp_table AS(
SELECT A1.[val] AS num1,A2.[val] AS num2,A3.[val] AS num3
FROM [dbo].[A] A1 JOIN [dbo].[A] A2 ON A1.[val]<A2.[val] 
JOIN [dbo].[A] A3 ON A1.[val]<A3.[val] AND A2.[val]<A3.[val]
WHERE A1.[val]+A2.[val]+A3.[val]=@X)

SELECT TOP 1 num1,num2,num3 
FROM temp_table
ORDER BY num1*num2*num3 DESC

CREATE FUNCTION dbo.MyReverse(@str NVARCHAR(MAX))
RETURNS NVARCHAR(MAX)
AS 
BEGIN

IF @str IS NULL
RETURN NULL
DECLARE @i INT=LEN(@str);
DECLARE @ReversString NVARCHAR(MAX)=N'';
WHILE @i>0
BEGIN
SET @ReversString=@ReversString+SUBSTRING(@str,@i,1);
SET @i=@i-1;
END
RETURN @ReversString
END
GO

SELECT dbo.MyReverse('LOGICAL') AS ReversedString
