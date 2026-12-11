# Протокол тестирования

Схема: `vasileva_food`  
Роль: `inspector`

## Подготовка и восстановление (FOOD-109, FOOD-110)

```bash
pg_dump -U postgres -d <database_name> -n vasileva_food -Fc -O -x -f db/foodexpress_vasileva.backup
pg_restore -U postgres -d <database_name> db/foodexpress_vasileva.backup
psql -U postgres -d <database_name> -f db/schema/grants.sql
psql -U inspector -d <database_name>
```

```sql
SET search_path TO vasileva_food, exts;
```

## Проверка прав доступа (FOOD-109)

```sql
SELECT table_name FROM information_schema.tables WHERE table_schema = 'vasileva_food';
```

Результат (12 таблиц + 1 представление `how_much_money`):
`product_category`, `product`, `client`, `client_address`, `address`, `restaurant`, `courier`, `courier_pay`, `payment`, `review`, `order`, `order_structure`, `how_much_money`.

- `SELECT tablename FROM pg_catalog.pg_tables WHERE schemaname = 'vasileva_food';` — **OK**
- `SELECT exts.uuid_generate_v4();` — **OK**

## Проверка процедур, функций, триггера и представления

### 1. FOOD-103 (`erase_test_data`)
```sql
CALL erase_test_data();
CALL erase_test_data();
```
- Оба вызова выполнены без ошибок (**OK**), все таблицы очищены (0 строк), повторный вызов не вызывает ошибок.

### 2. FOOD-102 (`insert_test_data`)
```sql
CALL insert_test_data(10);
```
- Вызов выполнен без ошибок (**OK**).
- Распределение строк строго соответствует BR-11.7 (`value = 10`):

| Таблица | Ожидаемо по BR-11.7 | Фактически |
| :--- | :--- | :--- |
| `client` | `value * 1` (10) | 10 |
| `courier` | `value * 1` (10) | 10 |
| `restaurant` | `value * 1` (10) | 10 |
| `product_category` | `value * 1` (10) | 10 |
| `address` | `value * 5` (50) | 50 |
| `product` | `value * 5` (50) | 50 |
| `"order"` | `value * 5` (50) | 50 |
| `payment` | `>= value * 5` (1..3 попытки на заказ, ровно 1 `'успех'`) | 87 |
| `review` | `value * 5` (50) | 50 |

```sql
DO $$
BEGIN
    FOR i IN 1..10 LOOP
        CALL insert_test_data(10);
    END LOOP;
END
$$ LANGUAGE plpgsql;
```
- Цикл из 10 последовательных вызовов без предварительной очистки выполнен без ошибок, конфликтов уникальности и нарушений внешних ключей (**OK**).

### 3. FOOD-104 (`add_product`)
```sql
DO $$
DECLARE
    v_rest_id uuid := (SELECT restaurant_id FROM restaurant LIMIT 1);
    v_cat_id  uuid := (SELECT product_category_id FROM product_category LIMIT 1);
BEGIN
    CALL add_product(v_rest_id, v_cat_id, 'Тестовое блюдо', 500, 'Описание блюда');
END $$;
```
- Вызов выполнен успешно, новая позиция добавлена в таблицу `product` (**OK**).

### 4. FOOD-105 (`trg_rating_change` / `rating_change`)
- Вставка 3 отзывов на блюдо с оценками `3`, `4`, `5` → `product.rating = 4.00` (**OK**).
- Обновление оценки `rating` у существующего отзыва → пересчёт среднего рейтинга за один проход триггера (**OK**).
- Попытка изменить оцениваемый объект (`entity_type` или `entity_id`) при `UPDATE` → прерывается ошибкой `RAISE EXCEPTION` (**OK**).
- Удаление одного отзыва → `product.rating = 4.50`; удаление всех отзывов → `product.rating IS NULL` (**OK**).
- Отзыв с `entity_type = 'заказ'` → агрегированные рейтинги блюд и ресторанов не изменяются (**OK**).

### 5. FOOD-106 (`get_statistic`)
```sql
SELECT * FROM get_statistic() LIMIT 5;
```

| restaurant_name | best_product_name | total_amount | avg_amount | best_user |
| :--- | :--- | :--- | :--- | :--- |
| `абвгдеё` | `абвабв` | 14504.87 | 4834.956666666667 | `6a6af17426cfacb3ae5047` |
| `абвгдеёзиабвгдеёжзиабвгдеёжзи` | `абвгдеёжийклмнопрстуфхцабвгдеёжийклмнопрстуфхц` | 19258.82 | 6419.606666666667 | `e050e` |
| `абвгдеёжзийклмнопрстуфхцчшщъыабвгдеёжзийклмнопрстуфхцчшщъыабвгдеёжзийклмнопрстуфхцчшщъы` | `абвгдеёжзийклмнопрстуфхц` | 4440.15 | 4440.15 | `a85f4e58a` |
| `абвгдеёжзийклмнопрстуфхцабвгдеёжзийклмнопрстуфхц` | `абвгдеёжзийклмнопрстуфхцчшщ` | 13212.07 | 6606.035 | `8944b5fe` |
| `абвгдеёжзийклмнопрстуфхцчшщъыьэюя` | `абвгдеёжзийклмнопрстуфхцчшщъ` | 24936.88 | 4987.376 | `062add27a6a91d1` |

### 6. FOOD-107 (`courier_salary`)
```sql
CALL courier_salary();
CALL courier_salary();
```
- Выплаты рассчитаны по формуле `coefficient × SUM(commission)`, повторный вызов обновляет существующие записи без создания дубликатов, коэффициенты уволенных курьеров не изменяются (**OK**).

### 7. FOOD-108 (`how_much_money`)
```sql
SELECT * FROM how_much_money;
```

| year_month | sum_no_commission | sum_with_commission | commission | prev_commission | commission_diff | courier_pay | net_profit |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `2026-06` | 9032.51 | 9935.76 | 903.25 | `NULL` | `NULL` | 0 | 903.25 |
| `2026-07` | 32521.78 | 35773.96 | 3252.18 | 903.25 | 2348.93 | 325.22 | 2926.96 |
| `2026-08` | 35808.84 | 39389.72 | 3580.88 | 3252.18 | 328.7 | 358.09 | 3222.79 |
| `2026-09` | 40858.05 | 44943.86 | 4085.81 | 3580.88 | 504.93 | 408.58 | 3677.23 |
| `2026-10` | 25049.85 | 27554.83 | 2504.98 | 4085.81 | -1580.83 | 250.5 | 2254.48 |
| `2026-11` | 29734.05 | 32707.45 | 2973.4 | 2504.98 | 468.42 | 297.33 | 2676.07 |
| `2026-12` | 14852.76 | 16338.03 | 1485.27 | 2973.4 | -1488.13 | 148.53 | 1336.74 |
