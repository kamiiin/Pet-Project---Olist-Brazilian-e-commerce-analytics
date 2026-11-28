# Pet-Project---Olist-Brazilian-e-commerce-analytics
Целью пет-проекта является изучение конверсии пользователей в повторные покупки и факторов, связанных с ее увеличением или снижением. Для этого рассматриваются покупаемые товары и их продавцы, доставка и региональная принадлежность и отзывы.

Начнем с изучения пропусков для корректного объединения таблиц. 
Таблица customers - пропусков нет
geolocation - пропусков нет
order_items - пропусков нет
order_payments - пропусков нет
reviews - review_comment_title (87656), review_comment_message (58247)
products - product_category_name (610)

## Retention

![Retention по когортам](images/retention.png)

![Heatmap](images/retention_heatmap.png)

![Категории без повторной покупки](images/unlucky_orders.png)
![Категории с повторной покупкой](images/lucky_orders.png)
![Среднее время](images/avg_time.png)