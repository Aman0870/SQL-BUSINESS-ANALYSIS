 -- =========================================
-- SQL BUSINESS ANALYSIS PROJECT
-- Tool: MySQL
-- Total Business Questions: 9
-- =========================================
 
 -- Q1.total orders, delivered orders, revenue and AOV for October 2026
 
select count(*) as total_orders,
 sum(order_status = "Delivered") as delivered_orders,
 sum(case when order_status = "Delivered"
     then order_value end) as revenue, 
     round(avg(case when order_status = "Delivered"
					then order_value end),2) as aov 
from orders
 where order_datetime >= '2026-10-01'
  and order_datetime < '2026-11-01';


-- Q2. Top 10 cities by order count and percentage share

select cities.city_name,
count(order_id) as total_orders,
concat(round(count(order_id)/SUM(COUNT(order_id)) OVER()*100,2),"%") AS PERCENTAGE
from customers join cities
on customers.city_id = cities.city_id
join orders
on customers.customer_id = orders.customer_id
group by cities.city_name
order by total_orders desc
LIMIT 10;

-- Q3.Express delivery orders taking more than 60 minutes, by city

with cte1 as (select cities.city_name ,orders.order_id,timestampdiff(minute,orders.order_datetime,orders.delivered_datetime) minute_taken
from cities join customers
using (city_id)
join orders
using (customer_id)
where orders.delivery_type = "Express"
and orders.delivered_datetime is not null)


select city_name,
count(minute_taken) as express_order,
sum(minute_taken > 60) late_order,
round((sum(minute_taken > 60)/count(minute_taken))*100,2) percentage_late_exp_order
from cte1
group by city_name
order by percentage_late_exp_order desc ; 


-- Q4.Fever & Cold sales comparison: Sep–Oct 2026 vs Sep–Oct 2025, by region

with cte1 as (select cities.region,
orders.order_datetime,
order_items.quantity * order_items.unit_price as sales
from cities join customers
using (city_id)
join orders 
using(customer_id)
join order_items
using(order_id)
join products
using(product_id)
where order_items.item_status = "Fulfilled"
and orders.order_status = "Delivered"
and products.category = "Fever & Cold"
),

cte_2025 as (select region , sum(sales) as sales_2025
from cte1
where order_datetime >= "2025-09-01" and order_datetime <= "2025-10-31"
group by region),


cte_2026 as (select region , sum(sales) as sales_2026
from cte1
where order_datetime >= "2026-09-01" and order_datetime <= "2026-10-31"
group by region)

select cte_2025.region, cte_2025.sales_2025, cte_2026.sales_2026,
concat(round(((cte_2026.sales_2026 - cte_2025.sales_2025) / (cte_2025.sales_2025)*100),2),"%") YOY_Growth
from cte_2025 join cte_2026
using (region)
order by YOY_Growth desc;


-- Q5.Pune Express: Which delivery hours have the highest average delivery time?

select hour(delivered_datetime) as delivery_hours ,
 avg(timestampdiff(minute , order_datetime , delivered_datetime)) as avg_del_time
 from cities
join customers
using(city_id)
join orders
using(customer_id)
where orders.delivery_type = "Express" and cities.city_name = "Pune" AND delivered_datetime IS NOT NULL
group by hour(delivered_datetime)
order by avg_del_time desc;
-- Answer: orders delivered between 1:00 and 1:59 AM have the highest average time, about 64 minutes.


-- Q6.Which acquisition channel brings customers with the highest average order value?

select acquisition_channel,
avg(order_value) as avg_order_value,
count(acquisition_channel)  as total_orders,
count(distinct(customer_id)) as customers
from customers join orders 
using (customer_id)
group by acquisition_channel
order by avg(order_value) desc;



-- Q7.Which lab test has the biggest share of missed or rescheduled collections?

select test_name,
count(*) as total_test,
sum(case when collection_status in ("Missed","Rescheduled")
then 1 else 0 end) as problem,
round(sum(case when collection_status in ("Missed","Rescheduled")
then 1 else 0 end )/ count(*)*100,2) as share_per
from lab_tests join lab_bookings
using(test_id)
group by(test_name)
order by share_per desc;

-- Malaria Antigen has the biggest share of missed or rescheduled collections: 41 out of 252 (16.27%).


-- Q8.Are COD orders cancelled more often than UPI or card orders?

select payment_mode,count(order_status),
sum(case when order_status in("Cancelled")
then 1 else 0 end )as cancel_orders,
round(sum(case when order_status in ('Cancelled') then 1 else 0 end) / count(order_status)*100,2) as percentage
from orders 
group by payment_mode
order by percentage desc;
 -- Wallet has the highest cancellation, 5.22%.

-- Q9.Customers who bought Diabetes medicine 3+ times but placed no orders in October 2026

with diabetes as (select  customer_name, customer_id, count(distinct order_id)
from order_items 
join products using (product_id)
join orders using (order_id) 
join customers  using (customer_id)
where category = "Diabetes" and order_status <> "Cancelled"
group by customer_id,customer_name
having count(distinct order_id) >= 3)

select  customer_name ,customer_id
from diabetes d
where customer_id not IN (
      SELECT  customer_id 
      FROM orders 
      WHERE order_datetime >= '2026-10-01' 
        AND order_datetime < '2026-11-01'
        );
