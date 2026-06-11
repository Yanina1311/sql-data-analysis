SELECT *
FROM cohort_users_raw
LIMIT 10;

SELECT *
FROM cohort_events_raw
LIMIT 10;

     --CTE з cohort_users_raw
WITH users_parsed AS(
SELECT user_id,
       promo_signup_flag,
       signup_datetime,
       --Конвертуємо signup_datetime у DATE (є різні формати)
       CASE
            WHEN signup_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD.MM.YY')
            WHEN signup_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN signup_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS signup_ts
FROM cohort_users_raw)
SELECT *
FROM users_parsed;

     --CTE з cohort_events_raw 
WITH events_parsed AS(
SELECT user_id,
       event_type,
       event_datetime,
     -- Конвертуємо event_datetime у DATE (є різні формати)
       CASE
            WHEN event_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD.MM.YY')
            WHEN event_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN event_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS event_ts
FROM cohort_events_raw)
SELECT * 
FROM events_parsed;

     --Об'єднання двох CTE використавши JOIN
WITH users_parsed AS(
SELECT user_id,
       promo_signup_flag,
       signup_datetime,
       CASE
            WHEN signup_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD.MM.YY')
            WHEN signup_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN signup_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS signup_ts
FROM cohort_users_raw),
events_parsed AS(
SELECT user_id,
       event_type,
       event_datetime,
       CASE
            WHEN event_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD.MM.YY')
            WHEN event_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN event_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS event_ts
FROM cohort_events_raw)
SELECT u.user_id,
       e.event_type
FROM users_parsed AS u
JOIN events_parsed AS e
ON u.user_id = e.user_id;

---Об'єднання очищених таблиць. Фільтрація данних.
WITH users_parsed AS(
SELECT user_id,
       promo_signup_flag,
       signup_datetime,
       CASE
            WHEN signup_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD.MM.YY')
            WHEN signup_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN signup_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS signup_ts
FROM cohort_users_raw),
events_parsed AS(
SELECT user_id,
       event_type,
       event_datetime,
       CASE
            WHEN event_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD.MM.YY')
            WHEN event_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN event_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS event_ts
FROM cohort_events_raw)
SELECT
  u.user_id,
  DATE_TRUNC('month', u.signup_ts) AS cohort_month,
  DATE_TRUNC('month', e.event_ts) AS activity_month,
  EXTRACT(
    MONTH FROM age(
      DATE_TRUNC('month', e.event_ts),
      DATE_TRUNC('month', u.signup_ts))) AS month_offset
FROM users_parsed u
JOIN events_parsed e
  ON u.user_id = e.user_id
WHERE u.signup_ts IS NOT NULL
  AND e.event_ts IS NOT NULL
  AND e.event_type IS NOT NULL
  AND e.event_type <>'test_event'
  AND e.event_ts >= DATE '2025-01-01'
  AND e.event_ts < DATE '2025-07-01';

--Фінальна агрегація
WITH users_parsed AS(
SELECT user_id,
       promo_signup_flag,
       signup_datetime,
       CASE
            WHEN signup_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD.MM.YY')
            WHEN signup_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN signup_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(signup_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS signup_ts
FROM cohort_users_raw),
events_parsed AS(
SELECT user_id,
       event_type,
       event_datetime,
       CASE
            WHEN event_datetime LIKE '%.%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD.MM.YY')
            WHEN event_datetime LIKE '%/%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD/MM/YYYY')
            WHEN event_datetime LIKE '%-%' THEN
                TO_DATE(SPLIT_PART(event_datetime, ' ', 1), 'DD-MM-YYYY')
        end AS event_ts
FROM cohort_events_raw),
user_activity AS (
SELECT
  u.user_id,
  u.promo_signup_flag,
  DATE_TRUNC('month', u.signup_ts)::DATE AS cohort_month,
  DATE_TRUNC('month', e.event_ts) AS activity_month,
  EXTRACT(
    MONTH FROM age(
      DATE_TRUNC('month', e.event_ts),
      DATE_TRUNC('month', u.signup_ts))) AS month_offset
FROM users_parsed u
JOIN events_parsed e
  ON u.user_id = e.user_id
WHERE u.signup_ts IS NOT NULL
  AND e.event_ts IS NOT NULL
  AND e.event_type IS NOT NULL
  AND e.event_type <>'test_event'
  AND e.event_ts >= DATE '2025-01-01'
  AND e.event_ts < DATE '2025-07-01')
  select promo_signup_flag,
         cohort_month,
         month_offset,
         COUNT(DISTINCT user_id) AS users_total
FROM user_activity 
WHERE 
    activity_month >= DATE '2025-01-01'
    AND activity_month < DATE '2025-07-01'
    GROUP BY promo_signup_flag,
         cohort_month,
         month_offset
    ORDER BY promo_signup_flag,
         cohort_month,
         month_offset;
        