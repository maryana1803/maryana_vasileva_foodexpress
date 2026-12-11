# Обоснование ограничений

Схема: `vasileva_food`

## Enum-типы

Соответствуют бизнес-требованиям: `restaurant_status` (BR-4.3), `product_status` (BR-5.5), `courier_status` (BR-6.2), `order_status` (BR-7.7), `order_pay_status` (BR-7.9), `payment_status` (BR-8.2), `payment_type` (BR-8.1), `review_entity_type` (BR-9.1).

## `client`

- `client_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор клиента (BR-2.1, BR-11.1).
- `login varchar(50) NOT NULL UNIQUE` — обязательный уникальный логин для входа (BR-2.2, BR-11.4).
- `password char(32) NOT NULL` — обязательный хэш пароля в формате MD5 длиной 32 символа (BR-2.3).
- `phone_number char(11) NOT NULL UNIQUE` — обязательный уникальный номер телефона клиента в формате 11 цифр без `+` (BR-2.2, BR-11.4).

## `address`

- `address_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор адреса (BR-3.1, BR-11.1).
- `street varchar(100) NOT NULL`, `house_number varchar(20) NOT NULL` — обязательные улица и номер дома (BR-3.1, BR-11.3).
- `apartment_office varchar(20)` — допускает `NULL` для частных домов или зданий без деления на квартиры/офисы (BR-3.2).

## `client_address`

- `PRIMARY KEY (client_id, address_id)` — один и тот же адрес не привязывается к одному клиенту повторно (BR-2.5).
- `client_id uuid NOT NULL REFERENCES client(client_id)` — связь с клиентом (BR-2.4).
- `address_id uuid NOT NULL REFERENCES address(address_id)` — связь с адресом доставки (BR-3.4).

## `restaurant`

- `restaurant_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор ресторана (BR-4.1, BR-11.1).
- `restaurant_name varchar(100) NOT NULL`, `description text NOT NULL` — обязательные название и описание ресторана (BR-4.1, BR-11.3).
- `address_id uuid NOT NULL UNIQUE REFERENCES address(address_id)` — у каждого ресторана один уникальный физический адрес, два ресторана не делят один адрес (BR-3.3, BR-3.4).
- `work_start time NOT NULL`, `work_end time NOT NULL`, `CHECK (work_end > work_start)` — время закрытия строго позже времени открытия (BR-4.4).
- `inn varchar(12) NOT NULL UNIQUE`, `ogrn varchar(15) NOT NULL UNIQUE`, `checking_account char(20) NOT NULL` — атомарные реквизиты организации в соответствии с 1НФ (BR-4.5).
- `rating numeric(3,2) CHECK (rating IS NULL OR rating BETWEEN 0 AND 5)` — расчётный рейтинг в диапазоне 0..5 либо `NULL` при отсутствии отзывов (BR-4.2, BR-9.7).
- `status restaurant_status NOT NULL` — обязательный статус активности ресторана (BR-4.3).

## `product_category`

- `product_category_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор категории (BR-5.7, BR-11.1).
- `product_category_name varchar(50) NOT NULL UNIQUE` — уникальное наименование категории меню (BR-5.7, BR-11.4).

## `product`

- `product_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор блюда (BR-5.1, BR-11.1).
- `product_name varchar(100) NOT NULL`, `description text NOT NULL` — обязательные наименование и описание блюда (BR-5.2, BR-11.3).
- `product_category_id uuid NOT NULL REFERENCES product_category(product_category_id)` — принадлежность блюда к категории (BR-5.1).
- `restaurant_id uuid NOT NULL REFERENCES restaurant(restaurant_id)` — принадлежность блюда к меню конкретного ресторана (BR-5.1).
- `price numeric(7,2) NOT NULL CHECK (price >= 0)` — неотрицательная цена блюда в реалистичном диапазоне до 99 999.99 ₽ (BR-5.3).
- `photo_url text` — необязательная ссылка на фотографию блюда (BR-5.6).
- `rating numeric(3,2) CHECK (rating IS NULL OR rating BETWEEN 0 AND 5)` — средний рейтинг блюда в диапазоне 0..5 или `NULL` до первого отзыва (BR-5.4, BR-9.7).
- `status product_status NOT NULL` — обязательный статус доступности позиции (BR-5.5).

## `courier`

- `courier_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор курьера (BR-6.1, BR-11.1).
- `last_name varchar(50) NOT NULL`, `first_name varchar(50) NOT NULL`, `middle_name varchar(50)` — ФИО курьера разделено на атомарные атрибуты по 1НФ; отчество может отсутствовать (BR-6.1, BR-11.3).
- `phone_number char(11) NOT NULL UNIQUE` — уникальный контактный телефон курьера (BR-6.1, BR-11.4).
- `status courier_status NOT NULL` — текущий рабочий статус курьера (BR-6.2).
- `hire_date date NOT NULL`, `dismissal_date date` — дата найма обязательна; дата увольнения заполняется только при увольнении (BR-6.3, BR-11.3).
- `CHECK ((status = 'уволен' AND dismissal_date IS NOT NULL) OR (status <> 'уволен'))` — контроль согласованности статуса и даты увольнения (BR-6.3).
- `CHECK (dismissal_date IS NULL OR dismissal_date >= hire_date)` — дата увольнения не может предшествовать дате найма (BR-6.3).
- `coefficient numeric(3,2) NOT NULL DEFAULT 0.1 CHECK (coefficient BETWEEN 0.1 AND 0.5)` — коэффициент расчёта вознаграждения курьера от 10% до 50% (BR-6.4, BR-6.5).

## `courier_pay`

- `PRIMARY KEY (year, month, courier_id)` — не более одной расчётной записи на курьера за каждый календарный месяц (BR-10.3).
- `year int NOT NULL` — обязательный календарный год расчётного периода (BR-10.2, BR-11.3).
- `month int NOT NULL CHECK (month BETWEEN 1 AND 12)` — корректный номер календарного месяца (BR-10.2).
- `courier_id uuid NOT NULL REFERENCES courier(courier_id)` — привязка выплаты к курьеру (BR-10.1).
- `amount numeric(9,2) NOT NULL CHECK (amount >= 0)` — неотрицательная сумма месячной выплаты без риска переполнения на больших объёмах заказов (BR-10.4).
- `coefficient_used numeric(3,2) NOT NULL CHECK (coefficient_used BETWEEN 0.1 AND 0.5)` — зафиксированный коэффициент расчёта за период (BR-10.2).

## `"order"`

- Имя таблицы взято в двойные кавычки, так как `order` является зарезервированным словом в PostgreSQL (BR-13.1).
- `order_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор заказа (BR-7.1, BR-11.1).
- `courier_id uuid REFERENCES courier(courier_id)` — допускает `NULL` при создании заказа до момента назначения курьера (BR-7.5, BR-11.3).
- `client_id uuid NOT NULL REFERENCES client(client_id)` — клиент, оформивший заказ (BR-7.2).
- `restaurant_id uuid NOT NULL REFERENCES restaurant(restaurant_id)` — ресторан, выполняющий заказ (BR-7.3).
- `address_id uuid NOT NULL REFERENCES address(address_id)` — адрес доставки заказа (BR-7.4).
- `FOREIGN KEY (client_id, address_id) REFERENCES client_address(client_id, address_id)` — гарантирует на уровне схемы, что заказ оформляется только на один из адресов данного клиента (BR-7.4).
- `order_timestamp timestamp NOT NULL DEFAULT localtimestamp` — время оформления заказа в часовом поясе сервера (BR-7.1, BR-11.2).
- `delivery_timestamp timestamp`, `CHECK (delivery_timestamp IS NULL OR delivery_timestamp >= order_timestamp)` — время доставки пустое до завершения заказа и не может быть раньше времени создания (BR-7.12, BR-7.13).
- `order_amount numeric(10,2) NOT NULL CHECK (order_amount >= 0)` — стоимость позиций заказа без учёта комиссии (BR-7.10).
- `commission numeric(10,2) NOT NULL CHECK (commission >= 0)`, `CHECK (round(order_amount * 0.10, 2) = commission)` — комиссия сервиса 10% от суммы заказа (BR-1.4, BR-7.10).
- `total_amount numeric(10,2) NOT NULL CHECK (total_amount >= 1000)`, `CHECK (round(order_amount + commission, 2) = total_amount)` — итоговая сумма заказа с комиссией и минимальный порог заказа 1000 ₽ (BR-1.8, BR-7.10, BR-7.11).
- `status order_status NOT NULL`, `pay_status order_pay_status NOT NULL` — обязательные статусы выполнения и оплаты заказа (BR-7.6, BR-7.7, BR-7.8, BR-7.9).
- `description text` — необязательный комментарий клиента к заказу (BR-11.3).

## `order_structure`

- `PRIMARY KEY (order_id, product_id)` — уникальность позиции блюда в составе одного заказа (BR-7.16).
- `order_id uuid NOT NULL REFERENCES "order"(order_id)` — ссылка на заказ (BR-7.14).
- `product_id uuid NOT NULL REFERENCES product(product_id)` — ссылка на блюдо (BR-7.14).
- `quantity numeric(6,3) NOT NULL CHECK (quantity > 0)` — строго положительное количество позиции в заказе, допускающее дробные значения (BR-7.15).

## `payment`

- `payment_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор транзакции оплаты (BR-8.1, BR-11.1).
- `order_id uuid NOT NULL REFERENCES "order"(order_id)` — привязка платежа к заказу (BR-8.1).
- `payment_type payment_type NOT NULL`, `status payment_status NOT NULL` — способ и статус платежа (BR-8.2, BR-8.6).
- `amount numeric(10,2) NOT NULL CHECK (amount >= 1000)` — сумма платежа соответствует минимальной сумме заказа (BR-8.4).
- `transaction_id varchar(100) NOT NULL UNIQUE` — уникальный внешний идентификатор банковской транзакции (BR-8.3, BR-8.5).
- `transaction_time timestamp NOT NULL` — время проведения транзакции (BR-8.2, BR-11.2).

## `review`

- `review_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4()` — уникальный идентификатор отзыва (BR-9.1, BR-11.1).
- `client_id uuid NOT NULL REFERENCES client(client_id)` — автор отзыва (BR-9.2).
- `review_timestamp timestamp NOT NULL DEFAULT localtimestamp` — обязательная дата и время создания отзыва в часовом поясе сервера (BR-9.3, BR-11.2, BR-11.3).
- `order_id uuid NOT NULL REFERENCES "order"(order_id)` — заказ, по которому оставлен отзыв (BR-9.2).
- `entity_id uuid NOT NULL`, `entity_type review_entity_type NOT NULL` — полиморфная ссылка на оцениваемый объект (`блюдо`, `ресторан`, `заказ`) без дублирования столбцов (BR-9.1, BR-9.6).
- `UNIQUE (order_id, entity_type, entity_id)` — не более одного отзыва на один объект в рамках одного заказа (BR-9.5).
- `rating numeric(2,1) NOT NULL CHECK (rating BETWEEN 1 AND 5)` — оценка от 1 до 5 баллов (BR-9.4).
- `description text`, `photo_url text` — необязательные текст и фотография в отзыве (BR-9.3).

## Нормализация и осознанная денормализация

- **1НФ:** реквизиты ресторана разбиты на `inn`, `ogrn`, `checking_account`; ФИО курьера разбито на `last_name`, `first_name`, `middle_name`.
- **2НФ и 3НФ:** все неключевые атрибуты зависят исключительно от полного первичного ключа своей таблицы; транзитивные зависимости устранены.
- **Осознанная денормализация:** поля `product.rating` и `restaurant.rating` хранят предагрегированный средний рейтинг для ускорения выдачи каталога (BR-9.6) и поддерживаются в актуальном состоянии триггером `trg_rating_change` (BR-9.7).
