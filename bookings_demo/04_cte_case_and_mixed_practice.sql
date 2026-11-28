-- Задача 1. Найти маршруты (аэропорт вылета и аэропорт прилёта), суммарная выручка
-- от проданных билетов по которым строго превышает среднюю выручку по всем маршрутам с продажами.
WITH route_revenue AS (
    SELECT
        f.departure_airport,
        f.arrival_airport,
        SUM(tf.amount) AS total_revenue
    FROM bookings.flights AS f
    INNER JOIN bookings.ticket_flights AS tf
        ON f.flight_id = tf.flight_id
    GROUP BY f.departure_airport, f.arrival_airport
)
SELECT
    departure_airport,
    arrival_airport,
    total_revenue
FROM route_revenue
WHERE total_revenue > (
    SELECT AVG(total_revenue)
    FROM route_revenue
)
ORDER BY total_revenue DESC
LIMIT 15;


-- Задача 2. Разделить бронирования на три ценовых сегмента по total_amount,
-- посчитать количество бронирований и средний чек в каждом сегменте.
SELECT
    CASE
        WHEN b.total_amount < 30000 THEN 'Эконом-чек'
        WHEN b.total_amount BETWEEN 30000 AND 100000 THEN 'Средний чек'
        ELSE 'Премиум-чек'
    END AS price_segment,
    COUNT(*) AS bookings_count,
    ROUND(AVG(b.total_amount)::numeric, 2) AS avg_bill
FROM bookings.bookings AS b
WHERE b.total_amount IS NOT NULL
GROUP BY price_segment
ORDER BY avg_bill ASC;


-- Задача 3. Для каждой модели самолёта из справочника посчитать уникальных пассажиров
-- и количество прилетевших рейсов (Arrived), сохранив модели с нулём рейсов.
SELECT
    a.model,
    COUNT(DISTINCT t.passenger_id) AS unique_passengers_count,
    COUNT(DISTINCT f.flight_id) AS arrived_flights_count
FROM bookings.aircrafts AS a
LEFT JOIN bookings.flights AS f
    ON a.aircraft_code = f.aircraft_code
    AND f.status = 'Arrived'
LEFT JOIN bookings.ticket_flights AS tf
    ON f.flight_id = tf.flight_id
LEFT JOIN bookings.tickets AS t
    ON tf.ticket_no = t.ticket_no
GROUP BY a.aircraft_code, a.model
ORDER BY unique_passengers_count DESC;


-- Задача 4. Найти уникальных пассажиров, совершивших хотя бы один прилетевший рейс
-- в сентябре 2016 года (по расписанию), но ни разу не летавших классом 'Business'.
SELECT DISTINCT ON (t1.passenger_id)
    t1.passenger_id,
    t1.passenger_name
FROM bookings.tickets AS t1
INNER JOIN bookings.ticket_flights AS tf1
    ON t1.ticket_no = tf1.ticket_no
INNER JOIN bookings.flights AS f
    ON tf1.flight_id = f.flight_id
WHERE f.status = 'Arrived'
  AND f.scheduled_departure >= '2016-09-01'
  AND f.scheduled_departure < '2016-10-01'
  AND NOT EXISTS (
      SELECT 1
      FROM bookings.tickets AS t2
      INNER JOIN bookings.ticket_flights AS tf2
          ON t2.ticket_no = tf2.ticket_no
      WHERE t2.passenger_id = t1.passenger_id
        AND tf2.fare_conditions = 'Business'
  )
ORDER BY t1.passenger_id ASC, t1.ticket_no DESC
LIMIT 15;


-- Задача 5. Вывести топ-10 самых загруженных аэропортов по общему пассажиропотоку
-- (вылет + прилёт) на прилетевших рейсах (Arrived).
WITH route_passengers AS (
    SELECT
        f.departure_airport,
        f.arrival_airport,
        COUNT(tf.ticket_no) AS cnt
    FROM bookings.flights AS f
    INNER JOIN bookings.ticket_flights AS tf
        ON f.flight_id = tf.flight_id
    WHERE f.status = 'Arrived'
    GROUP BY f.departure_airport, f.arrival_airport
),
airport_flows AS (
    SELECT departure_airport AS airport_code, SUM(cnt) AS passengers_cnt
    FROM route_passengers
    GROUP BY departure_airport
    UNION ALL
    SELECT arrival_airport AS airport_code, SUM(cnt) AS passengers_cnt
    FROM route_passengers
    GROUP BY arrival_airport
)
SELECT
    a.airport_code,
    a.city,
    SUM(af.passengers_cnt) AS total_passengers
FROM bookings.airports AS a
INNER JOIN airport_flows AS af
    ON a.airport_code = af.airport_code
GROUP BY a.airport_code, a.city
ORDER BY total_passengers DESC
LIMIT 10;