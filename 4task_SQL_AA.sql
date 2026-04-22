/*
 SELECT table_name 
 FROM information_schema.tables 
 WHERE table_schema = 'public';
 */
--1. Output the number of movies in each category, sorted descending.
SELECT
    c.name AS category_name,
    count(f.film_id) movie_count
FROM
    film_category fc
    JOIN film f ON f.film_id = fc.film_id
    JOIN category c ON c.category_id = fc.category_id
GROUP BY
    c.name
ORDER BY
    movie_count DESC;

-- 2. Output the 10 actors whose movies rented the most,
-- sorted in descending order.
SELECT
    a.first_name,
    a.last_name
FROM
    rental r
    JOIN inventory i ON i.inventory_id = r.inventory_id
    JOIN film f ON f.film_id = i.film_id
    JOIN film_actor fa ON fa.film_id = f.film_id
    JOIN actor a ON a.actor_id = fa.actor_id
GROUP BY
    first_name,
    last_name
ORDER BY
    count(r.rental_id) DESC
LIMIT
    10;

--3. Output the category of movies on which
-- the most money was spent.
SELECT
    c.name AS category_name
FROM
    payment p
    JOIN rental r ON p.rental_id = r.rental_id
    JOIN inventory i ON i.inventory_id = r.inventory_id
    JOIN film f ON f.film_id = i.film_id
    JOIN film_category fc ON fc.film_id = f.film_id
    JOIN category c ON c.category_id = fc.category_id
GROUP BY
    c.name
ORDER BY
    sum(p.amount) DESC
LIMIT
    1;

--4. Print the names of movies that are not in the inventory.
-- Write a query without using the IN operator.
SELECT
    f.title movie_name
FROM
    film f
WHERE
    NOT EXISTS (
        SELECT
            *
        FROM
            inventory i
        WHERE
            i.film_id = f.film_id
    );

--5. Output the top 3 actors who have appeared
-- the most in movies in the “Children” category.
-- If several actors have the same number of movies,
-- output all of them.
SELECT
    first_name,
    last_name
FROM
    (
        SELECT
            a.first_name,
            a.last_name,
            rank() over (
                ORDER BY
                    count(a.*) DESC
            ) rank
        FROM
            film_category fc
            JOIN film f ON f.film_id = fc.film_id
            JOIN category c ON c.category_id = fc.category_id
            JOIN film_actor fa ON fa.film_id = f.film_id
            JOIN actor a ON a.actor_id = fa.actor_id
        WHERE
            c.name = 'Children'
        GROUP BY
            a.first_name,
            a.last_name
    )
WHERE
    rank < 4;

--6. Output cities with the number of active and
-- inactive customers (active - customer.active = 1).
-- Sort by the number of inactive customers in descending order.
SELECT
    ci.city,
    sum(COALESCE(c.active, 0)) active_customer,
    sum(
        CASE
            WHEN c.active = 0 THEN 1
            ELSE 0
        END
    ) inactive_ccustomer
FROM
    customer c
    JOIN store s ON s.store_id = c.store_id
    JOIN address a ON a.address_id = s.address_id
    RIGHT JOIN city ci ON ci.city_id = a.city_id
GROUP BY
    ci.city
ORDER BY
    inactive_ccustomer DESC;

--7. Output the category of movies that have the highest 
--number of total rental hours in the city
-- (customer.address_id in this city) and that start
-- with the letter “a”. Do the same for cities that
-- have a “-” in them. Write everything in one query.
WITH t AS (
    SELECT
        c.city,
        cat.name category_name,
        f.title,
        round(
            EXTRACT(
                EPOCH
                FROM
                    (coalesce (r.return_date, NOW()) - r.rental_date)
            ) / 3600,
            2
        ) rental_hours
    FROM
        customer cus
        JOIN address a ON cus.address_id = a.address_id
        JOIN city c ON c.city_id = a.city_id
        JOIN rental r ON r.customer_id = cus.customer_id
        JOIN inventory i ON i.inventory_id = r.inventory_id
        JOIN film f ON f.film_id = i.film_id
        JOIN film_category fc ON fc.film_id = f.film_id
        JOIN category cat ON cat.category_id = fc.category_id
),
CityGroupping AS (
    SELECT
        city,
        category_name,
        sum(rental_hours) rental_hours,
        'category starts with a' city_type
    FROM
        t
    WHERE
        category_name ilike 'a%'
    GROUP BY
        city,
        category_name
    UNION
    ALL
    SELECT
        city,
        category_name,
        sum(rental_hours) rental_hours,
        'City contains -' city_type
    FROM
        t
    WHERE
        city LIKE '%-%'
    GROUP BY
        city,
        category_name
)
SELECT
    *
FROM
    (
        SELECT
            cg.city,
            cg.category_name,
            cg.rental_hours,
            city_type,
            rank() over (
                PARTITION by cg.city_type
                ORDER BY
                    cg.rental_hours DESC
            ) rank
        FROM
            CityGroupping cg
    ) res
WHERE
    rank = 1;

-- checking that there are no records in rental for stores in cities like '%-%'
-- SELECT
--     DISTINCT c.city
-- FROM
--     city c
--     JOIN address a ON c.city_id = a.city_id
--     JOIN store s ON s.address_id = a.address_id
--     JOIN inventory i ON i.store_id = s.store_id 
-- WHERE
--     c.city LIKE '%-%'