-- name: retention_30d
with delivered as (select * from orders
where order_status = 'delivered'),
first_order as(select customer_unique_id, order_purchase_timestamp, date_trunc('month',order_purchase_timestamp)::date as cohort from (
select customer_unique_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from delivered d
join customers c on c.customer_id=d.customer_id)
where order_rank=1),
retention as (select cohort, count(*)::numeric as returned from first_order fo
where customer_unique_id in (select customer_unique_id from delivered d
join customers c on c.customer_id=d.customer_id
where d.order_purchase_timestamp>fo.order_purchase_timestamp
and d.order_purchase_timestamp<=fo.order_purchase_timestamp+interval '30 days')
group by cohort),
total_count as (select cohort, count(*)::numeric as orders_count from first_order
group by cohort)
select t.cohort, round((coalesce(returned,0)/orders_count)*100,2) from retention r
right join total_count t on t.cohort=r.cohort
order by cohort

-- name: retention_30d_without_same_day
with delivered as (select * from orders
where order_status = 'delivered'),
first_order as(select customer_unique_id, order_purchase_timestamp, date_trunc('month',order_purchase_timestamp)::date as cohort from (
select customer_unique_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from delivered d
join customers c on c.customer_id=d.customer_id)
where order_rank=1),
retention as (select cohort, count(*)::numeric as returned from first_order fo
where customer_unique_id in (select customer_unique_id from delivered d
join customers c on c.customer_id=d.customer_id
where d.order_purchase_timestamp::date>fo.order_purchase_timestamp::date
and d.order_purchase_timestamp<=fo.order_purchase_timestamp+interval '30 days')
group by cohort),
total_count as (select cohort, count(*)::numeric as orders_count from first_order
group by cohort)
select t.cohort, round((coalesce(returned,0)/orders_count)*100,2) from retention r
right join total_count t on t.cohort=r.cohort
order by cohort

-- name: avg_time
with dated as (select c.customer_unique_id, order_purchase_timestamp::date, date_trunc('month',o.order_purchase_timestamp)::date as cohort, row_number() over(partition by customer_unique_id
order by order_purchase_timestamp) as num from orders o
join customers c on c.customer_id =o.customer_id
where customer_unique_id in (select customer_unique_id from customers
group by customer_unique_id
having count(customer_id)>1)
and order_status='delivered'
order by c.customer_unique_id, num)
select cohort, round(avg(diff),2) as diff from (select a.customer_unique_id, a.cohort, b.order_purchase_timestamp-a.order_purchase_timestamp as diff from dated a
join dated b on a.customer_unique_id =b.customer_unique_id and b.num=a.num+1
where a.num=1
and b.order_purchase_timestamp<=a.order_purchase_timestamp+interval '30 days')
group by cohort
order by cohort

-- name: avg_time_without_same_day
with dated as (select c.customer_unique_id, order_purchase_timestamp::date, date_trunc('month',o.order_purchase_timestamp)::date as cohort, row_number() over(partition by customer_unique_id
order by order_purchase_timestamp) as num from orders o
join customers c on c.customer_id =o.customer_id
where customer_unique_id in (select customer_unique_id from customers
group by customer_unique_id
having count(customer_id)>1)
and order_status='delivered'
order by c.customer_unique_id, num),
ret as (select a.customer_unique_id, a.cohort, min(b.order_purchase_timestamp-a.order_purchase_timestamp) as diff from dated a
join dated b on a.customer_unique_id =b.customer_unique_id
where a.num=1
and b.order_purchase_timestamp>a.order_purchase_timestamp
and b.order_purchase_timestamp<=a.order_purchase_timestamp+interval '30 days'
group by a.customer_unique_id, a.cohort)
select cohort, round(avg(diff),2) as diff from ret
group by cohort
order by cohort

-- name: retention_windows
with delivered as (select * from orders
where order_status = 'delivered'),
first_order as(select customer_unique_id, order_purchase_timestamp, date_trunc('month',order_purchase_timestamp)::date as cohort from (
select customer_unique_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from delivered d
join customers c on c.customer_id=d.customer_id)
where order_rank=1),
retention as (select cohort, count(*)::numeric as returned from first_order fo
where customer_unique_id in (select customer_unique_id from delivered d
join customers c on c.customer_id=d.customer_id
where d.order_purchase_timestamp::date> fo.order_purchase_timestamp::date
and d.order_purchase_timestamp<=fo.order_purchase_timestamp+interval '%s days')
group by cohort),
total_count as (select cohort, count(*)::numeric as orders_count from first_order
group by cohort)
select t.cohort, round((coalesce(returned,0)/orders_count)*100,2) from retention r
right join total_count t on t.cohort=r.cohort
order by cohort

-- name: orders_with_same_cat_same_day
with first_order as(select customer_unique_id, t.order_purchase_timestamp, product_category_name_english from(
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp, order_id) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered') t
join orders o on o.customer_id =t.customer_id 
join order_items oi on oi.order_id=o.order_id
join products p on p.product_id=oi.product_id 
left join product_category_name_translation pcnt on pcnt.product_category_name =p.product_category_name 
where order_rank=1
and t.order_purchase_timestamp + interval '30 days'<=date '2018-10-17'),
second_order as (select customer_unique_id, t.order_purchase_timestamp, product_category_name_english from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp, order_id) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered') t
join orders o on o.customer_id =t.customer_id 
join order_items oi on oi.order_id=o.order_id
join products p on p.product_id=oi.product_id 
left join product_category_name_translation pcnt on pcnt.product_category_name =p.product_category_name 
where order_rank=2)
select fo.product_category_name_english, count( distinct fo.customer_unique_id) as num from first_order  fo
join second_order s_o on s_o.customer_unique_id=fo.customer_unique_id and fo.order_purchase_timestamp::date =s_o.order_purchase_timestamp::date
where fo.product_category_name_english=s_o.product_category_name_english
group by fo.product_category_name_english
order by num desc

-- name: lucky_categories_same_day
with first_order as(select customer_unique_id, customer_id, order_purchase_timestamp, date_trunc('month',order_purchase_timestamp)::date as cohort from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered')
where order_rank=1
and order_purchase_timestamp + interval '30 days'<=date '2018-10-17'),
returned as(select fo.customer_unique_id, order_purchase_timestamp, fo.customer_id  from first_order fo
where customer_unique_id in (select customer_unique_id from orders o
join customers c on c.customer_id=o.customer_id
where o.order_purchase_timestamp>fo.order_purchase_timestamp
and o.order_purchase_timestamp::date=fo.order_purchase_timestamp::date
and order_status='delivered')),
lucky_orders as (select re.customer_unique_id, product_category_name_english, o.order_purchase_timestamp from returned re
join orders o on o.customer_id=re.customer_id
join order_items oi on oi.order_id=o.order_id
join products p on p.product_id=oi.product_id
left join product_category_name_translation pcnt on pcnt.product_category_name =p.product_category_name )
select product_category_name_english as category, count(distinct customer_unique_id) as amount from lucky_orders
group by product_category_name_english
order by amount desc

-- name: lucky_categories_without_same_day
with first_order as(select customer_unique_id, customer_id, order_purchase_timestamp, date_trunc('month',order_purchase_timestamp)::date as cohort from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered')
where order_rank=1
and order_purchase_timestamp + interval '30 days'<=date '2018-10-17'),
returned as(select fo.customer_unique_id, order_purchase_timestamp, fo.customer_id  from first_order fo
where customer_unique_id in (select customer_unique_id from orders o
join customers c on c.customer_id=o.customer_id
where o.order_purchase_timestamp::date> fo.order_purchase_timestamp::date
and o.order_purchase_timestamp<=fo.order_purchase_timestamp+interval '30 days'
and order_status='delivered')),
lucky_orders as (select re.customer_unique_id, product_category_name_english, o.order_purchase_timestamp from returned re
join orders o on o.customer_id=re.customer_id
join order_items oi on oi.order_id=o.order_id
join products p on p.product_id=oi.product_id
left join product_category_name_translation pcnt on pcnt.product_category_name =p.product_category_name )
select product_category_name_english as category, count(distinct customer_unique_id) as amount from lucky_orders
group by product_category_name_english
order by amount desc

-- name: category_rankage
with first_order as(select customer_unique_id, customer_id, order_purchase_timestamp from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered')
where order_rank=1
and order_purchase_timestamp + interval '30 days'<=date '2018-10-17')
select product_category_name_english as category, count(distinct customer_unique_id) as amount from first_order fo
join orders o on o.customer_id=fo.customer_id
join order_items oi on oi.order_id=o.order_id
join products p on p.product_id=oi.product_id
left join product_category_name_translation pcnt on pcnt.product_category_name =p.product_category_name
group by product_category_name_english
order by amount desc

-- name: delivery_returned_categories
with first_order as(select customer_unique_id, customer_id, order_purchase_timestamp, date_trunc('month',order_purchase_timestamp)::date as cohort from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered')
where order_rank=1
and order_purchase_timestamp + interval '30 days'<=date '2018-10-17'),
returned as(select fo.customer_unique_id, order_purchase_timestamp, fo.customer_id  from first_order fo
where customer_unique_id in (select customer_unique_id from orders o
join customers c on c.customer_id=o.customer_id
where o.order_purchase_timestamp::date> fo.order_purchase_timestamp::date
and o.order_purchase_timestamp<=fo.order_purchase_timestamp+interval '30 days'
and order_status='delivered')),
lucky_orders as (select distinct re.customer_unique_id, product_category_name_english, o.order_purchase_timestamp, o.order_delivered_customer_date, o.order_estimated_delivery_date  from returned re
join orders o on o.customer_id=re.customer_id
join order_items oi on oi.order_id=o.order_id
join products p on p.product_id=oi.product_id
left join product_category_name_translation pcnt on pcnt.product_category_name =p.product_category_name )
select product_category_name_english as category, round(avg(order_delivered_customer_date::date-order_purchase_timestamp::date),2) as avg_deliv_time, count(case when order_estimated_delivery_date::date<order_delivered_customer_date::date then 1 end) as delay,
round(100*avg(case when order_delivered_customer_date is null then null
when order_estimated_delivery_date::date<order_delivered_customer_date::date then 1 
else 0 end),2) as delay_perc from lucky_orders
group by product_category_name_english
order by avg_deliv_time

-- name: delivery_categories
with first_order as(select customer_unique_id, customer_id, order_purchase_timestamp, order_delivered_customer_date, order_estimated_delivery_date from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, order_delivered_customer_date, order_estimated_delivery_date, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered')
where order_rank=1
and order_purchase_timestamp + interval '30 days'<=date '2018-10-17'),
cat_deliv as (select distinct customer_unique_id, product_category_name_english, fo.order_purchase_timestamp, fo.order_delivered_customer_date, fo.order_estimated_delivery_date  from first_order fo
join orders o on o.customer_id=fo.customer_id
join order_items oi on oi.order_id=o.order_id
join products p on p.product_id=oi.product_id
left join product_category_name_translation pcnt on pcnt.product_category_name =p.product_category_name)
select product_category_name_english as category, round(avg(order_delivered_customer_date::date-order_purchase_timestamp::date),2) as avg_deliv_time, count(case when order_estimated_delivery_date::date<order_delivered_customer_date::date then 1 end) as delay, 
round(100*avg(case when order_delivered_customer_date is null then null
when order_estimated_delivery_date::date<order_delivered_customer_date::date then 1 
else 0 end),2) as delay_perc from cat_deliv
group by product_category_name_english
order by avg_deliv_time

-- name: lucky_sellers
with first_order as(select customer_unique_id, customer_id, order_purchase_timestamp, date_trunc('month',order_purchase_timestamp)::date as cohort from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered')
where order_rank=1
and order_purchase_timestamp + interval '30 days'<=date '2018-10-17'),
returned as(select fo.customer_unique_id, order_purchase_timestamp, fo.customer_id  from first_order fo
where customer_unique_id in (select customer_unique_id from orders o
join customers c on c.customer_id=o.customer_id
where o.order_purchase_timestamp> fo.order_purchase_timestamp
and o.order_purchase_timestamp<=fo.order_purchase_timestamp+interval '30 days'
and order_status='delivered')),
lucky_orders as (select re.customer_unique_id, s.seller_id,s.seller_city,orv.review_score, o.order_purchase_timestamp from reterned re
join orders o on o.customer_id=re.customer_id 
join order_items oi on oi.order_id=o.order_id 
join sellers s on s.seller_id=oi.seller_id 
left join order_reviews orv on orv.order_id=o.order_id )
select seller_city, count(*) as amount from lucky_orders 
group by seller_city
order by amount desc

-- name: sellers_cities
with first_order as(select customer_unique_id, customer_id, order_purchase_timestamp from (
select customer_unique_id, c.customer_id, order_purchase_timestamp, row_number() over(partition by customer_unique_id order by order_purchase_timestamp) as order_rank from orders o
join customers c on c.customer_id=o.customer_id
where order_status='delivered')
where order_rank=1
and order_purchase_timestamp + interval '30 days'<=date '2018-10-17')
select seller_city, count(*) as amount from first_order fo
join orders o on o.customer_id=fo.customer_id
join order_items oi on oi.order_id=o.order_id
join sellers s on s.seller_id=oi.seller_id
group by seller_city
order by amount desc