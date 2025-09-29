SELECT * FROM [dbo].[Documents];
SELECT * FROM [dbo].[Requests];
SELECT * FROM [dbo].[Users];
--INDEX
CREATE NONCLUSTERED INDEX IX_Requests_UserID_RequestTime
ON dbo.Requests (UserID, RequestTime);

CREATE NONCLUSTERED INDEX IX_Requests_ExpirationTime_Priority
ON dbo.Requests (ExpirationTime, Priority)
INCLUDE (RequestID, RequestTime);

CREATE NONCLUSTERED INDEX IX_Requests_RequestTime
ON dbo.Requests (RequestTime);

--בעיה א
--אני אקח בקשה כR1 
--ואז אני אספור את כל הבקשות
--R2 של אותו משתמש
--ובJOIN אני אבדוק שזמן השליחה הוא
--בחלון זמן שמלפני 5 דקות ועד הבקשה הנוכחית
--הבדיקה תתבצע עבור כל אחת מהבקשות
--אני אציג רק את המשתמשים שהערך גדול מ10

/*SELECT R1.UserID, R1.RequestTime, COUNT(R2.RequestID) AS CountInWindow
FROM dbo.Requests R1
JOIN dbo.Requests R2
  ON R1.UserID = R2.UserID
 AND R2.RequestTime BETWEEN DATEADD(MINUTE, -5, R1.RequestTime) AND R1.RequestTime
GROUP BY R1.UserID, R1.RequestTime
HAVING COUNT(R2.RequestID) > 10
ORDER BY  R1.UserID , R1.RequestTime;
*/
--ניסיתי התצאה נכונה אבל הערכים כפולים והסדר גודל  משמעותי
--בפתרון הסופי השתמשתי בLAG
--ניגש לשורה לפני 10 שורות (אם קיימת)
--ואז משווה את ערך הזמן שלה עם ערך הזמן של הבקשה הנוכחית
--אם ההפרש קטן או שווה ל5 דקות
--הוא מחזיר את המשתמש ומציג אותו כמשתמש תובעני
;WITH OrderedRequests AS (
    SELECT
        RequestID,
        UserID,
        RequestTime,
        LAG(RequestTime, 10) OVER (PARTITION BY UserID ORDER BY RequestTime) AS P10
    FROM dbo.Requests
)
SELECT
    O.UserID
FROM OrderedRequests O
WHERE O.P10 IS NOT NULL
  AND O.RequestTime <= DATEADD(MINUTE, 5, O.P10) 
GROUP BY O.UserID
--בעיה ב
--אני אציג את הבקשות ממוינות לפי העדיפות שלהן ואחר כך לפי תאריך תפוגה
--כדי שאם יש כמה אם אותה עדיפות תבחר מי שתאריך התפוגה שלה הוא הקרוב ביותר
--ואחר כך לפי תאריך שליחה כדי שאם 2 הפרמטרים הראשונים זהים תבחר מי שנשלחה קודם
--ובכל מצב אני אבדוק שתאריך התפוגה לא עבר

SELECT [RequestID],[Priority],[ExpirationTime],[RequestTime]
FROM [dbo].[Requests]
WHERE [ExpirationTime]> GETDATE()
ORDER BY [Priority] DESC ,[ExpirationTime] ASC ,[RequestTime] ASC

--בעיה ג
--בהנחה שפרק זמן הוא באורך של שעה
--לכל בקשה אני אבדוק עם DATEDIFF
--את זמן ההמתנה - ההפרש בין זמן השליחה לזמן התגובה
--אקבץ לפי שעה ואחשב ממוצע
--אמיין לפי הממוצע ואחזיר את הממוצע הגבוה ביותר

SELECT TOP 1 DATEPART(HOUR,[RequestTime] ) AS RequestHour, AVG(DATEDIFF(SECOND,[RequestTime],[ResponseTime]))AS Avg_
FROM [dbo].[Requests]
GROUP BY  DATEPART(HOUR,[RequestTime] )
ORDER BY Avg_ DESC