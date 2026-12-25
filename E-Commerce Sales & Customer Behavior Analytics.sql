CREATE DATABASE ecommerce_analytics;
USE ecommerce_analytics;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    gender VARCHAR(10),
    age INT,
    city VARCHAR(50),
    state VARCHAR(50),
    signup_date DATE
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50),
    brand VARCHAR(50),
    price DECIMAL(10,2),
    cost_price DECIMAL(10,2)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_date DATETIME,
    expected_delivery_date DATE,
    delivery_date DATE,
    order_status VARCHAR(30),

    FOREIGN KEY (customer_id)
    REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    item_id INT PRIMARY KEY,
    order_id INT,
    product_id INT,
    quantity INT,
    unit_price DECIMAL(10,2),

    FOREIGN KEY (order_id)
    REFERENCES orders(order_id),

    FOREIGN KEY (product_id)
    REFERENCES products(product_id)
);

CREATE TABLE payments (
    payment_id INT PRIMARY KEY,
    order_id INT,
    payment_date DATETIME,
    payment_method VARCHAR(30),
    payment_amount DECIMAL(10,2),
    payment_status VARCHAR(30),

    FOREIGN KEY (order_id)
    REFERENCES orders(order_id)
);

CREATE TABLE returns (
    return_id INT PRIMARY KEY,
    order_id INT,
    product_id INT,
    return_date DATE,
    return_quantity INT,
    return_reason VARCHAR(100),

    FOREIGN KEY (order_id)
    REFERENCES orders(order_id),

    FOREIGN KEY (product_id)
    REFERENCES products(product_id)
);

SHOW TABLES;

DESC customers;
DESC products;
DESC orders;
DESC order_items;
DESC payments;
DESC returns;


SELECT * FROM customers;
SELECT * FROM products;
SELECT * FROM orders;
SELECT * FROM order_items;
SELECT * FROM payments;
SELECT * FROM returns;


----------------------------------------------------------------------------------------------------------------
                                            # Customers Analysis
----------------------------------------------------------------------------------------------------------------

---------------------------------------------- Analysis 1 ---------------------------------------------------
# Count customers in each city and rank cities by customer count

SELECT
    city,
    COUNT(customer_id) AS total_customers,
    DENSE_RANK() OVER(
        ORDER BY COUNT(customer_id) DESC
    ) AS city_rank
FROM customers
GROUP BY city
ORDER BY total_customers DESC;

---------------------------------------------- Analysis 2 ---------------------------------------------------
#Identify states with the highest number of registered customers.

SELECT
    state,
    COUNT(customer_id) AS total_customers,
    DENSE_RANK() OVER(
        ORDER BY COUNT(customer_id) DESC
    ) AS state_rank
FROM customers
GROUP BY state
ORDER BY total_customers DESC;

---------------------------------------------- Analysis 3 ---------------------------------------------------
# Calculate total sales, total quantity sold, and total profit for each product using multiple JOINs.

SELECT
    p.product_id,
    p.product_name,

    SUM(oi.quantity) AS total_quantity_sold,

    SUM(oi.quantity * oi.unit_price) AS total_sales,

    SUM(
        oi.quantity * (oi.unit_price - p.cost_price)
    ) AS total_profit

FROM products p

INNER JOIN order_items oi
    ON p.product_id = oi.product_id

INNER JOIN orders o
    ON oi.order_id = o.order_id

WHERE o.order_status = 'Delivered'

GROUP BY
    p.product_id,
    p.product_name

ORDER BY total_sales DESC;

---------------------------------------------- Analysis 4 ---------------------------------------------------
# Calculate monthly customer registrations and identify the month with highest registrations.

WITH monthly_registrations AS (
    SELECT
        YEAR(signup_date) AS signup_year,
        MONTH(signup_date) AS signup_month,
        COUNT(customer_id) AS total_registrations
    FROM customers
    GROUP BY
        YEAR(signup_date),
        MONTH(signup_date)
)
SELECT
    signup_year,
    signup_month,
    total_registrations,
    DENSE_RANK() OVER(
        ORDER BY total_registrations DESC
    ) AS registration_rank
FROM monthly_registrations
ORDER BY total_registrations DESC;

---------------------------------------------- Analysis 5 ---------------------------------------------------
# Segment customers into age groups & Count customers in each age group.
# Conditions:
# - Young: 18–25
# - Adult: 26–40
# - Middle-aged: 41–60
# - Senior: Above 60.

SELECT
    CASE
        WHEN age BETWEEN 18 AND 25 THEN 'Young'
        WHEN age BETWEEN 26 AND 40 THEN 'Adult'
        WHEN age BETWEEN 41 AND 60 THEN 'Middle-aged'
        WHEN age > 60 THEN 'Senior'
        ELSE 'Invalid Age'
    END AS age_group,
    COUNT(*) AS total_customers
FROM customers
GROUP BY age_group
ORDER BY total_customers DESC;


----------------------------------------------------------------------------------------------------------------
                                            # Products Analysis
----------------------------------------------------------------------------------------------------------------

---------------------------------------------- Analysis 6 ---------------------------------------------------
# Calculate the average product price for each category.

SELECT
    category,
    ROUND(AVG(price), 2) AS average_price
FROM products
GROUP BY category
ORDER BY average_price DESC;

---------------------------------------------- Analysis 7 ---------------------------------------------------
# Calculate the estimated profit per product using price - cost_price.

SELECT
    product_id,
    product_name,
    category,
    brand,
    price,
    cost_price,
    (price - cost_price) AS estimated_profit
FROM products
ORDER BY estimated_profit DESC;

---------------------------------------------- Analysis 8 ---------------------------------------------------
# Rank products by profit margin within each category.

SELECT
    product_id,
    product_name,
    category,
    price,
    cost_price,
    ROUND(
        ((price - cost_price) / NULLIF(price, 0)) * 100,
        2
    ) AS profit_margin,
    DENSE_RANK() OVER (
        PARTITION BY category
        ORDER BY
            ((price - cost_price) / NULLIF(price, 0)) DESC
    ) AS profit_rank
FROM products;

---------------------------------------------- Analysis 9 ---------------------------------------------------
# Identify the top 10 customers who have placed the highest number of orders.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS total_orders,
    DENSE_RANK() OVER (
        ORDER BY COUNT(o.order_id) DESC
    ) AS customer_rank
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY
    c.customer_id,
    c.customer_name
ORDER BY total_orders DESC
LIMIT 10;

---------------------------------------------- Analysis 10 ---------------------------------------------------
# Calculate total revenue, total quantity sold, and total profit for each product.

SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(oi.quantity * oi.unit_price) AS total_revenue,
    SUM(oi.quantity) AS total_quantity_sold,
    SUM(
        oi.quantity * (oi.unit_price - p.cost_price)
    ) AS total_profit
FROM products p
INNER JOIN order_items oi
    ON p.product_id = oi.product_id
GROUP BY
    p.product_id,
    p.product_name,
    p.category
ORDER BY total_profit DESC;


----------------------------------------------------------------------------------------------------------------
                                            # Order_items Analysis
----------------------------------------------------------------------------------------------------------------

---------------------------------------------- Analysis 11 ---------------------------------------------------
# Calculate the total quantity sold for each product.

SELECT
    p.product_id,
    p.product_name,
    SUM(oi.quantity) AS total_quantity_sold
FROM products p
INNER JOIN order_items oi
    ON p.product_id = oi.product_id
GROUP BY
    p.product_id,
    p.product_name
ORDER BY total_quantity_sold DESC;

---------------------------------------------- Analysis 12 ---------------------------------------------------
# Calculate the percentage of repeat customers.

WITH customer_orders AS (
    SELECT
        c.customer_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customers c
    LEFT JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_id
)
SELECT
    ROUND(
        SUM(CASE WHEN total_orders > 1 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*),
        2
    ) AS repeat_customer_percentage
FROM customer_orders;
---------------------------------------------- Analysis 13 ---------------------------------------------------
# Identify orders containing products from at least three different categories.

SELECT
    o.order_id,
    COUNT(DISTINCT p.category) AS total_categories
FROM orders o
INNER JOIN order_items oi
    ON o.order_id = oi.order_id
INNER JOIN products p
    ON oi.product_id = p.product_id
GROUP BY o.order_id
HAVING COUNT(DISTINCT p.category) >= 2
ORDER BY total_categories DESC;

---------------------------------------------- Analysis 14 ---------------------------------------------------
# Calculate total revenue and estimated profit for each order.

SELECT
    o.order_id,
    o.order_date,
    SUM(oi.quantity * oi.unit_price) AS total_revenue,
    SUM(
        oi.quantity * (oi.unit_price - p.cost_price)
    ) AS estimated_profit
FROM orders o
INNER JOIN order_items oi
    ON o.order_id = oi.order_id
INNER JOIN products p
    ON oi.product_id = p.product_id
GROUP BY
    o.order_id,
    o.order_date
ORDER BY total_revenue DESC;

---------------------------------------------- Analysis 15 ---------------------------------------------------
# Calculate the total orders and total spending for each customer.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COALESCE(
        SUM(oi.quantity * oi.unit_price), 0
    ) AS total_spending
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
LEFT JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    c.customer_id,
    c.customer_name
ORDER BY total_spending DESC;

----------------------------------------------------------------------------------------------------------------
                                            # Orders Analysis
----------------------------------------------------------------------------------------------------------------
---------------------------------------------- Analysis 16 ---------------------------------------------------

# Identify the customers who placed the highest number of orders.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS total_orders
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY
    c.customer_id,
    c.customer_name
ORDER BY total_orders DESC
LIMIT 10;

---------------------------------------------- Analysis 17 ---------------------------------------------------
# Calculate monthly order growth compared with the previous month using LAG().

WITH monthly_orders AS (
    SELECT
        DATE_FORMAT(order_date, '%Y-%m') AS order_month,
        COUNT(order_id) AS total_orders
    FROM orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
),
previous_month AS (
    SELECT
        order_month,
        total_orders,
        LAG(total_orders) OVER (
            ORDER BY order_month
        ) AS previous_month_orders
    FROM monthly_orders
)
SELECT
    order_month,
    total_orders,
    previous_month_orders,
    total_orders - previous_month_orders AS order_growth
FROM previous_month
ORDER BY order_month;

---------------------------------------------- Analysis 18 ---------------------------------------------------
# Calculate the delivery delay in days for each delivered order.

SELECT
    order_id,
    customer_id,
    order_date,
    expected_delivery_date,
    delivery_date,
    DATEDIFF(
        delivery_date,
        expected_delivery_date
    ) AS delivery_delay_days
FROM orders
WHERE order_status = 'Delivered';

---------------------------------------------- Analysis 19 ---------------------------------------------------
# Rank customers based on their total number of orders using DENSE_RANK().

WITH customer_orders AS (
    SELECT
        c.customer_id,
        c.customer_name,
        COUNT(o.order_id) AS total_orders
    FROM customers c
    LEFT JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY
        c.customer_id,
        c.customer_name
)
SELECT
    customer_id,
    customer_name,
    total_orders,
    DENSE_RANK() OVER (
        ORDER BY total_orders DESC
    ) AS customer_rank
FROM customer_orders
ORDER BY customer_rank;

---------------------------------------------- Analysis 20 ---------------------------------------------------
# Calculate the total number of orders, total quantity sold, total sales revenue, and total profit for each customer using multiple JOINs.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity) AS total_quantity,
    SUM(oi.quantity * oi.unit_price) AS total_revenue,
    SUM(oi.quantity * (oi.unit_price - p.cost_price)) AS total_profit
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
INNER JOIN order_items oi
    ON o.order_id = oi.order_id
INNER JOIN products p
    ON oi.product_id = p.product_id
GROUP BY
    c.customer_id,
    c.customer_name
ORDER BY total_revenue DESC;

----------------------------------------------------------------------------------------------------------------
                                             # Products Analysis
----------------------------------------------------------------------------------------------------------------
---------------------------------------------- Analysis 21 ---------------------------------------------------
# Calculate successful and failed payment for each payment method.

SELECT
    payment_method,
    COUNT(*) AS total_transactions,

    SUM(CASE
        WHEN payment_status = 'Success' THEN 1
        ELSE 0
    END) AS successful_payments,

    SUM(CASE
        WHEN payment_status = 'Failed' THEN 1
        ELSE 0
    END) AS failed_payments

FROM payments
GROUP BY payment_method;

---------------------------------------------- Analysis 22 ---------------------------------------------------
# Calculate monthly successful payment revenue.

SELECT
    DATE_FORMAT(payment_date, '%Y-%m') AS payment_month,
    SUM(payment_amount) AS successful_payment_revenue
FROM payments
WHERE payment_status = 'Paid'
GROUP BY DATE_FORMAT(payment_date, '%Y-%m')
ORDER BY payment_month;

---------------------------------------------- Analysis 23 ---------------------------------------------------
# Rank payment methods based on their total successful transaction amounts using DENSE_RANK().

WITH payment_summary AS (
    SELECT
        payment_method,
        SUM(payment_amount) AS total_successful_amount
    FROM payments
    WHERE payment_status = 'paid'
    GROUP BY payment_method
)
SELECT
    payment_method,
    total_successful_amount,
    DENSE_RANK() OVER (
        ORDER BY total_successful_amount DESC
    ) AS payment_rank
FROM payment_summary
ORDER BY payment_rank;

---------------------------------------------- Analysis 24 ---------------------------------------------------

# Identify all customers, including those who have never placed an order. Calculate their total number of orders and total spending. Display 0 instead of NULL for customers without orders.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_spending
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
LEFT JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    c.customer_id,
    c.customer_name
ORDER BY total_spending DESC;

---------------------------------------------- Analysis 25 ---------------------------------------------------
# Identify customers whose total spending is greater than the average spending of all customers.

SELECT
    c.customer_id,
    c.customer_name,
    SUM(oi.quantity * oi.unit_price) AS total_spending
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
INNER JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    c.customer_id,
    c.customer_name
HAVING SUM(oi.quantity * oi.unit_price) > (
    SELECT AVG(customer_spending)
    FROM (
        SELECT
            SUM(oi2.quantity * oi2.unit_price) AS customer_spending
        FROM orders o2
        INNER JOIN order_items oi2
            ON o2.order_id = oi2.order_id
        GROUP BY o2.customer_id
    ) AS avg_spending
)
ORDER BY total_spending DESC;


----------------------------------------------------------------------------------------------------------------
                                             # Returns Analysis
----------------------------------------------------------------------------------------------------------------
---------------------------------------------- Analysis 26 ---------------------------------------------------
# Calculate the total returned quantity for each product.

SELECT
    p.product_id,
    p.product_name,
    SUM(r.return_quantity) AS total_returned_quantity
FROM products p
INNER JOIN returns r
    ON p.product_id = r.product_id
GROUP BY
    p.product_id,
    p.product_name
ORDER BY total_returned_quantity DESC;

---------------------------------------------- Analysis 27 ---------------------------------------------------
# Calculate monthly return quantities and compare them with the previous month using LAG().

WITH monthly_returns AS (
    SELECT
        DATE_FORMAT(return_date, '%Y-%m') AS return_month,
        SUM(return_quantity) AS total_returned_quantity
    FROM returns
    GROUP BY DATE_FORMAT(return_date, '%Y-%m')
)
SELECT
    return_month,
    total_returned_quantity,
    LAG(total_returned_quantity) OVER (
        ORDER BY return_month
    ) AS previous_month_quantity,
    total_returned_quantity -
    LAG(total_returned_quantity) OVER (
        ORDER BY return_month
    ) AS monthly_change
FROM monthly_returns
ORDER BY return_month;

---------------------------------------------- Analysis 28 ---------------------------------------------------
# : Identify the top 5 product categories based on total sales revenue. Calculate total quantity sold, total revenue, and total profit for each category.

SELECT
    p.category,
    SUM(oi.quantity) AS total_quantity_sold,

    SUM(oi.quantity * oi.unit_price) AS total_revenue,

    SUM(
        oi.quantity * (oi.unit_price - p.cost_price)
    ) AS total_profit

FROM products p

INNER JOIN order_items oi
    ON p.product_id = oi.product_id

INNER JOIN orders o
    ON oi.order_id = o.order_id

WHERE o.order_status = 'Delivered'

GROUP BY p.category

ORDER BY total_revenue DESC

LIMIT 5;