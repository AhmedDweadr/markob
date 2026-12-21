# Database Design: Unified Transportation Booking Platform

> نسخة نصية من `docs/requirements/Database_Design_Report.pdf` (21 صفحة). **أي قرار بيغيّر الجداول بيتكتب هنا في نفس اليوم** (قرارك 2026-12-20)، ومعلّم بـ «**اتعدّل**» وتاريخه، ومجمّع في قسم 11. اللي لسه بنتناقش فيه مش مكتوب هنا.

## 1. Database Overview

المشروع عبارة عن منصة موحدة بتجمع أكتر من شركة نقل. كل شركة تقدر تدير الفروع والرحلات والسائقين والحجوزات الخاصة بيها. والعميل يقدر يشوف الرحلات ويحجز مقعد أو أكتر، والـ Platform Admin مسؤول عن إدارة المنصة ومتابعة الشكاوى.

| Item | Value |
|---|---|
| Database Engine | MySQL 8.0+ |
| Storage Engine | InnoDB |
| Character Set | utf8mb4 |
| Number of tables (MVP) | 19 |
| Relationships | 27 |

### 1.1 System Roles

الـ System فيه أربعة Roles. كل حساب في `USERS` له Role واحد فقط، ومفيش جدول `USER_ROLES`.

| role_id | role_name |
|---|---|
| 1 | CUSTOMER |
| 2 | COMPANY_ADMIN |
| 3 | PLATFORM_ADMIN |
| 4 | DRIVER |

### 1.2 أهم القرارات المعتمدة في التصميم

- حذف `company_id` من `USERS` تمامًا.
- ربط الـ Company Admin من خلال جدول `COMPANY_ADMINS`.
- ربط الـ Driver من خلال جدول `DRIVER_MANAGEMENT`.
- إضافة `DRIVER` إلى `ROLES`.
- حذف `description` و`address` و`company_status` من `COMPANIES`.
- بيانات الفروع وعناوينها تكون في `COMPANY_BRANCHES`.
- حذف `is_active` من `GOVERNORATES` و`CENTERS`.
- **اتعدّل 2026-12-20:** `VEHICLE_TYPES` فيه الـ ID والاسم و`is_active`، وكل نوع ليه خريطة واحدة بس، والمقاعد مربوطة بيه على طول.
- **اتعدّل 2026-12-20:** جدول `SEAT_MAPS` اتشال.
- عدد المقاعد مش متخزن في أي جدول: بيتحسب من `SEAT_MAP_SEATS`.
- **اتضاف 2026-12-20:** الرحلة ليها مسار بمحطات مرتّبة في `TRIP_STOPS`، واتشال `origin_center_id`/`destination_center_id` من `TRIPS` (البداية/النهاية = أول/آخر محطة).
- **اتعدّل 2026-12-21:** الرحلة ممكن يكون تحتها **أكتر من عربية** (نسخ من أنواع مركبات)، كل عربية صف في `TRIP_VEHICLES` بترتيب `position`. العربيات تمتلي بالترتيب (عربية 1 تخلص قبل ما 2 تفتح). عشان كده المقاعد اتربطت بالعربية (`trip_vehicle_id`) مش بالرحلة: `TRIP_CONFIGURATIONS` بقى `TRIP_VEHICLES`، و`TRIP_ACTIVE_SEATS` و`TRIP_BLOCKED_SEATS` و`BOOKINGS` بيشيروا لـ `trip_vehicle_id`. (ده توسيع نطاق مقصود، كان في `plan.md` خارج النطاق.) لسه «مفيش مركبات بلوحات» — دي نسخ من نوع مركبة بس.
- حذف `TRIP_SEATS`، وعدم إنشاء جدول `SEAT_RESERVATIONS` في التصميم الحالي.
- `BOOKING_SEATS` يستخدم `seat_map_seat_id` مباشرة، ولا يستخدم `trip_seat_id` أو `seat_price`.
- عدم وضع `seat_map_seat_id` في جدولين مختلفين لتسجيل الحجز.
- الشكاوى موجودة في نظام Customer Support، ولا نحتاج Payment Messages أو Complaint Messages منفصلة.

## 2. Tables and Attributes

### Accounts & Roles

#### 2.1 ROLES
الجدول المسؤول عن تعريف أنواع الحسابات في النظام.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `role_id` | BIGINT | PK | Unique role ID |
| `role_name` | VARCHAR(40) | UNIQUE, NOT NULL | Role name |

القيم الأساسية: 1 CUSTOMER · 2 COMPANY_ADMIN · 3 PLATFORM_ADMIN · 4 DRIVER

**Relationships:** `ROLES (1) → (M) USERS`. Role واحد ممكن يكون مرتبط بعدد كبير من المستخدمين، لكن كل User له Role واحد فقط.

#### 2.2 USERS
ده الجدول الأساسي لكل الحسابات في النظام.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `user_id` | BIGINT | PK | Unique user ID |
| `role_id` | BIGINT | FK | User role |
| `full_name` | VARCHAR(150) | NOT NULL | Full name |
| `mobile_number` | VARCHAR(20) | UNIQUE | Login mobile number |
| `password_hash` | VARCHAR(255) | NOT NULL | Hashed password |
| `account_status` | VARCHAR(20) | NOT NULL | Account status |
| `created_at` | DATETIME | NOT NULL | Account creation |
| `updated_at` | DATETIME | NOT NULL | Last update |

- مفيش `company_id` هنا نهائيًا.
- كل الحسابات بتتسجل في نفس الجدول، ونوع الحساب بيتحدد من `role_id`.
- رقم الموبايل Unique.
- كلمة المرور تتحفظ كـ Hash مش Plain Text.

**Relationships**
```
ROLES (1) → (M) USERS
USERS (1) → (0..1) COMPANY_ADMINS
USERS (1) → (0..1) DRIVER_MANAGEMENT
```
كل User ممكن يكون له سجل إضافي في `COMPANY_ADMINS` أو `DRIVER_MANAGEMENT` حسب دوره.

#### 2.5 COMPANY_ADMINS
الجدول ده بيربط حسابات الـ Company Admin بالشركات اللي بيديروها.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `company_admin_id` | BIGINT | PK | Mapping ID |
| `user_id` | BIGINT | FK, UNIQUE | Admin user |
| `company_id` | BIGINT | FK | Managed company |

لأننا شيلنا `company_id` من `USERS`، لازم يكون فيه جدول يحدد الـ Admin تابع لأنهي شركة.

**Relationships**
```
USERS (1) → (0..1) COMPANY_ADMINS
COMPANIES (1) → (M) COMPANY_ADMINS
```
الشركة ممكن يكون عندها أكتر من Admin، وكل Admin مربوط بحساب User واحد.

#### 2.6 DRIVER_MANAGEMENT
الجدول المسؤول عن إدارة السائقين وربط كل سائق بالشركة التابع ليها.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `driver_id` | BIGINT | PK | Driver ID |
| `user_id` | BIGINT | FK, UNIQUE | Driver user account |
| `company_id` | BIGINT | FK | Driver's company |

**Relationships**
```
USERS (1) → (0..1) DRIVER_MANAGEMENT
COMPANIES (1) → (M) DRIVER_MANAGEMENT
DRIVER_MANAGEMENT (1) → (M) TRIP_DRIVER_ASSIGNMENTS
```
السائق له User Account، وبيكون تابع لشركة واحدة في التصميم الحالي.

### Company & Locations

#### 2.3 COMPANIES
ده الجدول الأساسي للشركات الموجودة على المنصة.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `company_id` | BIGINT | PK | Unique company ID |
| `company_name` | VARCHAR(150) | NOT NULL | Company name |
| `contact_mobile` | VARCHAR(20) | NULL | Main contact number |
| `contact_email` | VARCHAR(254) | NULL | Main contact email |
| `created_at` | DATETIME | NOT NULL | Creation date |
| `updated_at` | DATETIME | NOT NULL | Last update |

> **معتمد:** تم حذف `description` و`address` و`company_status`. الشركة ممكن يكون لها أكتر من فرع، فالعناوين مكانها الطبيعي في جدول الفروع.

**Relationships**
```
COMPANIES (1) → (M) COMPANY_BRANCHES
COMPANIES (1) → (M) COMPANY_ADMINS
COMPANIES (1) → (M) DRIVER_MANAGEMENT
COMPANIES (1) → (M) TRIPS
```

#### 2.4 COMPANY_BRANCHES
الشركة ممكن يكون ليها أكتر من فرع، زي فرع القاهرة وفرع الإسكندرية وفرع شرم الشيخ.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `branch_id` | BIGINT | PK | Unique branch ID |
| `company_id` | BIGINT | FK | Owner company |
| `governorate_id` | BIGINT | FK | Branch governorate |
| `center_id` | BIGINT | FK | Branch center |
| `branch_name` | VARCHAR(120) | NOT NULL | Branch name |
| `branch_address` | VARCHAR(255) | NOT NULL | Detailed address |
| `contact_mobile` | VARCHAR(20) | NULL | Branch contact number |
| `created_at` | DATETIME | NOT NULL | Creation date |
| `updated_at` | DATETIME | NOT NULL | Last update |

**Example**

| branch_id | company_id | branch_name |
|---|---|---|
| 1 | 10 | Cairo Branch |
| 2 | 10 | Alexandria Branch |
| 3 | 10 | Sharm El Sheikh Branch |

**Relationships**
```
COMPANIES (1) → (M) COMPANY_BRANCHES
GOVERNORATES (1) → (M) COMPANY_BRANCHES
CENTERS (1) → (M) COMPANY_BRANCHES
```
كل فرع يتبع شركة واحدة، ومكان واحد.

#### 2.7 GOVERNORATES
الجدول المسؤول عن المحافظات.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `governorate_id` | BIGINT | PK | Governorate ID |
| `governorate_name_ar` | VARCHAR(100) | UNIQUE | **اتعدّل 2026-12-20** (كان `governorate_name`). الاسم بالعربي |
| `governorate_name_en` | VARCHAR(100) | UNIQUE | الاسم بالإنجليزي |

> **معتمد:** مفيش `is_active` حسب التعديل المطلوب.
>
> **اتعدّل 2026-12-20:** البيانات بتتحط وتتعدل في الـ DB مباشرة، ومفيش إضافة ولا تعديل من التطبيق. المسح ممنوع لو مستخدمة (`ON DELETE RESTRICT`)، وتعديل الاسم مسموح. والـ API بيرجّع اسم واحد حسب `Accept-Language`.

**Relationships**
```
GOVERNORATES (1) → (M) CENTERS
GOVERNORATES (1) → (M) COMPANY_BRANCHES
```

#### 2.8 CENTERS
الجدول المسؤول عن المراكز التابعة لكل محافظة.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `center_id` | BIGINT | PK | Center ID |
| `governorate_id` | BIGINT | FK | Parent governorate |
| `center_name_ar` | VARCHAR(120) | NOT NULL | **اتعدّل 2026-12-20** (كان `center_name`). الاسم بالعربي |
| `center_name_en` | VARCHAR(120) | NOT NULL | الاسم بالإنجليزي |

> **تصميم مقترح:** `UNIQUE(governorate_id, center_name_ar)` و`UNIQUE(governorate_id, center_name_en)` علشان ما نكررش نفس اسم المركز داخل نفس المحافظة. ومفيش `is_active`.
>
> **اتعدّل 2026-12-20:** المراكز الإدارية الرسمية بس، ومفيش قرى ولا مواقف، ومفيش إحداثيات. المسح ممنوع لو مستخدم (`ON DELETE RESTRICT`).

**Relationships**
```
GOVERNORATES (1) → (M) CENTERS
CENTERS (1) → (M) COMPANY_BRANCHES
CENTERS (1) → (M) TRIPS (origin)
CENTERS (1) → (M) TRIPS (destination)
```

### Vehicles & Seat Maps

#### 2.9 VEHICLE_TYPES
جدول أنواع المركبات، ومش بنسجل فيه المركبات الفعلية أو أرقام اللوحات. مثال: Bus، Minibus، Microbus.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `vehicle_type_id` | BIGINT | PK | Vehicle type ID |
| `name` | VARCHAR(100) | UNIQUE | Vehicle type name, وهو كمان اسم الخريطة (مثلًا «ميكروباص 14 راكب») |
| `is_active` | BOOLEAN | NOT NULL | **اتعدّل 2026-12-20.** الموقوف ما يظهرش في الرحلات الجديدة، والرحلات القديمة تفضل تستخدمه |

> **اتعدّل 2026-12-20:**
> - النوع وخريطته واحد لواحد، والمقاعد في `SEAT_MAP_SEATS` مربوطة بالنوع على طول.
> - المنصة بس هي اللي بتضيف الأنواع، من محرر جوه التطبيق.
> - النوع اللي رحلات بتستخدمه ما يتعدلش ولا يتمسح. أي تغيير = نوع جديد باسم جديد، والقديم يتوقف.

**Relationships**
```
VEHICLE_TYPES (1) → (M) SEAT_MAP_SEATS
VEHICLE_TYPES (1) → (M) TRIP_VEHICLES
```

#### 2.10 ~~SEAT_MAPS~~
> **اتشال 2026-12-20.** النوع والخريطة بقوا واحد لواحد، فالجدول ده ما بقاش ليه لازمة. عدد المقاعد بيتحسب من `SEAT_MAP_SEATS`.

#### 2.11 SEAT_MAP_SEATS
الجدول اللي بيمثل كل مقعد في خريطة نوع المركبة.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `seat_map_seat_id` | BIGINT | PK | Seat ID |
| `vehicle_type_id` | BIGINT | FK | **اتعدّل 2026-12-20** (كان `seat_map_id`). نوع المركبة صاحب الخريطة |
| `seat_number` | VARCHAR(10) | NOT NULL | Seat number |
| `seat_row` | SMALLINT | NOT NULL | Row position (اتعدّل 2026-12-20: كان `row_number`) |
| `seat_col` | SMALLINT | NOT NULL | Column position، من 1 لـ 4 (اتعدّل 2026-12-20: كان `column_number`) |
| `is_bookable` | BOOLEAN | NOT NULL | Whether seat can be booked |

**Example**

| seat_map_seat_id | vehicle_type_id | seat_number |
|---|---|---|
| 1 | 5 | A1 |
| 2 | 5 | A2 |
| 3 | 5 | B1 |
| 4 | 5 | B2 |

**Relationships**
```
VEHICLE_TYPES (1) → (M) SEAT_MAP_SEATS
SEAT_MAP_SEATS (1) → (M) BOOKING_SEATS
SEAT_MAP_SEATS (1) → (M) TRIP_BLOCKED_SEATS
```

> **تصميم مقترح:** `UNIQUE(vehicle_type_id, seat_number)` عشان رقم المقعد ما يتكررش في نفس الخريطة.
>
> **اتعدّل 2026-12-20:** `row_number` و`column_number` بقوا `seat_row` و`seat_col` (لأن `ROW_NUMBER` محجوزة في MySQL 8.0)، و`seat_type` اتشال لأنه مش مستخدم. أقصى عدد أعمدة 4، والصفوف مرنة، والمنصة بس اللي بتحددهم.

### Trips

#### 2.12 TRIPS
الجدول الأساسي للرحلات المنشورة على المنصة.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `trip_id` | BIGINT | PK | Unique trip ID |
| `company_id` | BIGINT | FK | Company operating the trip |
| `departure_time` | DATETIME | NOT NULL | Departure date and time |
| `arrival_time` | DATETIME | NOT NULL | Arrival date and time |
| `price` | DECIMAL(10,2) | NOT NULL | Price per seat |
| `trip_status` | VARCHAR(25) | NOT NULL | Trip status |
| `confirmation_timeout_minutes` | INT | NOT NULL | Booking confirmation period |
| `first_booking_request_at` | DATETIME | NULL | First booking request time |
| `created_at` | DATETIME | NOT NULL | Creation time |
| `updated_at` | DATETIME | NOT NULL | Last update |

- كل رحلة تابعة لشركة واحدة.
- كل رحلة لها مسار بمحطات مرتّبة في `TRIP_STOPS`؛ أول محطة هي الانطلاق وآخر محطة هي الوصول. (`origin_center_id`/`destination_center_id` اتشالوا 2026-12-20)
- سعر المقعد موجود في الرحلة، ومش محتاجين `seat_price` في `BOOKING_SEATS`.
- `confirmation_timeout_minutes` بيتحدد على مستوى الرحلة.
- عند أول Booking Request يتم تسجيل `first_booking_request_at`، وبعدها لا يتم تغيير مدة التأكيد الخاصة بالرحلة.

**Relationships**
```
COMPANIES (1) → (M) TRIPS
TRIPS (1) → (M) TRIP_STOPS
TRIPS (1) → (M) TRIP_VEHICLES
TRIPS (1) → (M) BOOKINGS
TRIPS (1) → (M) TRIP_DRIVER_ASSIGNMENTS
TRIPS (1) → (0..1) TRIP_CANCELLATION_POLICIES
```

> **غير محسوم:** هل الرحلة نفسها لازم ترتبط بفرع معين عن طريق `branch_id`؟ حاليًا الرحلة مربوطة بالشركة مباشرة.

#### 2.12.1 TRIP_STOPS (**جديد 2026-12-20**)
محطات مسار الرحلة بالترتيب. كل محطة مركز من `CENTERS`. أول محطة (`stop_order` الأصغر) هي الانطلاق، وآخرها هي الوصول.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `trip_stop_id` | BIGINT | PK | Stop ID |
| `trip_id` | BIGINT | FK | الرحلة صاحبة المحطة |
| `center_id` | BIGINT | FK | المركز (المحافظة بتوصل منه عبر `CENTERS.governorate_id`) |
| `stop_order` | INT | NOT NULL | ترتيب المحطة على المسار، يبدأ من 1 |

- `UNIQUE(trip_id, stop_order)` و`UNIQUE(trip_id, center_id)`: المحطة ما تتكررش في نفس المسار، والترتيب فريد.
- البحث سنتر-لـ-سنتر: الرحلة تطابق «من سنتر → إلى سنتر» لو عندها محطتين بنفس السنترين و`stop_order` بتاع «إلى» أكبر من بتاع «من». المطابقة على المحطات الفعلية بس، مفيش قُرب جغرافي (مفيش إحداثيات).
- المركز بيتخزن بـ `center_id` بس؛ مفيش `governorate_id` هنا لأنه بيتحدد من المركز.

**Relationships**
```
TRIPS (1) → (M) TRIP_STOPS
CENTERS (1) → (M) TRIP_STOPS
```

> Index مقترح للبحث: `TRIP_STOPS(center_id)`، مع `TRIPS(departure_time, trip_status)`.

#### 2.13 TRIP_VEHICLES (**اتعدّل 2026-12-21**، كان `TRIP_CONFIGURATIONS`)
الرحلة ممكن يكون تحتها أكتر من عربية. كل صف هنا عربية = نسخة من نوع مركبة (وخريطته)، وليها ترتيب (`position`) بيحدد إزاي بتمتلي.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `trip_vehicle_id` | BIGINT | PK | Vehicle instance ID |
| `trip_id` | BIGINT | FK | الرحلة |
| `vehicle_type_id` | BIGINT | FK | نوع المركبة، والخريطة بتيجي معاه |
| `position` | INT | NOT NULL, UNIQUE مع `trip_id` | ترتيب الملء، يبدأ من 1 |
| `created_at` | DATETIME | NOT NULL | وقت الإضافة |

- `UNIQUE(trip_id, position)`: الترتيب فريد في الرحلة.
- **ترتيب الملء:** العربية `position=1` تمتلي بالكامل (كل مقاعدها القابلة للحجز `PENDING` أو `CONFIRMED`) قبل ما اللي بعدها تفتح للحجز. في أي لحظة فيه **عربية واحدة مفتوحة** = أصغر `position` لسه فيها مقعد فاضي.
- الشركة بتضيف عربية بـ `position` أكبر حتى بعد النشر؛ الجديدة تبقى المفتوحة لما اللي قبلها تمتلي (مرتبط بـ `waiting_list`).

**ليه مفيش `total_seats`؟** عدد كل عربية بيتحسب من `SEAT_MAP_SEATS` بتاعة نوعها، والمتاح فيها = `is_bookable` ناقص المقفول في `TRIP_BLOCKED_SEATS`؛ ومتاح الرحلة = مجموع العربيات.

**Relationships**
```
TRIPS (1) → (M) TRIP_VEHICLES
VEHICLE_TYPES (1) → (M) TRIP_VEHICLES
```

> **ملاحظة مهمة:** المقعد في الحجز بيتعرّف بـ (`trip_vehicle_id`, `seat_map_seat_id`): نفس رقم المقعد في عربيتين مختلفتين مقعدين مختلفين. والرحلة الواحدة عليها حجوزات كتير، فالعلاقة إن `BOOKINGS` فيه `trip_id` و`trip_vehicle_id`.

#### 2.13.1 TRIP_BLOCKED_SEATS (**جديد 2026-12-20**، **اتعدّل 2026-12-21**: بقى على مستوى العربية)
المقاعد اللي الشركة قفلتها في عربية معينة في الرحلة، فما تتحجزش فيها بس. الخريطة نفسها ما بتتغيرش.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `trip_vehicle_id` | BIGINT | FK, PK مع `seat_map_seat_id` | العربية (**اتعدّل 2026-12-21**، كان `trip_id`) |
| `seat_map_seat_id` | BIGINT | FK | المقعد المقفول |

**Relationships**
```
TRIP_VEHICLES (1) → (M) TRIP_BLOCKED_SEATS
SEAT_MAP_SEATS (1) → (M) TRIP_BLOCKED_SEATS
```

> المقعد لازم يكون من خريطة نوع مركبة العربية، وما ينفعش يتقفل لو عليه حجز `PENDING` أو `CONFIRMED`. ده بيتأكد منه الخادم.

#### 2.14 TRIP_DRIVER_ASSIGNMENTS
ربط السائقين بالرحلات، مع الاحتفاظ بتاريخ التعيينات.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `assignment_id` | BIGINT | PK | Assignment ID |
| `trip_id` | BIGINT | FK | Assigned trip |
| `driver_id` | BIGINT | FK | Assigned driver |
| `assigned_at` | DATETIME | NOT NULL | Assignment start time |
| `ended_at` | DATETIME | NULL | Assignment end time |
| `is_current` | BOOLEAN | NOT NULL | Current assignment |

السائق ممكن يتغير على الرحلة، ومحتاجين نحتفظ بالتاريخ بدل ما نكتب `driver_id` داخل `TRIPS` ونفقد التغييرات.

**Relationships**
```
TRIPS (1) → (M) TRIP_DRIVER_ASSIGNMENTS
DRIVER_MANAGEMENT (1) → (M) TRIP_DRIVER_ASSIGNMENTS
```

> **تصميم مقترح:** سائق حالي واحد فقط لكل رحلة، مع منع تعيين نفس السائق لرحلتين متعارضتين في الوقت.
>
> **مفتوح 2026-12-21 (C16):** بعد ما الرحلة بقت تحتها أكتر من عربية، محتمل كل عربية تحتاج سائقها، يعني `TRIP_DRIVER_ASSIGNMENTS` يبقى فيه `trip_vehicle_id` بدل (أو مع) `trip_id`. يتحسم وقت نقاش `company_trips`/`drivers`.

#### 2.15 TRIP_CANCELLATION_POLICIES
سياسة إلغاء الحجز الخاصة بكل رحلة.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `policy_id` | BIGINT | PK | Policy ID |
| `trip_id` | BIGINT | FK, UNIQUE | Related trip |
| `cancellation_deadline_at` | DATETIME | NOT NULL | Cancellation deadline |
| `cancellation_fee_amount` | DECIMAL(10,2) | NULL | Cancellation fee / penalty |

مش محتاجين `allow_customer_cancellation`؛ النظام بيحدد إمكانية الإلغاء بناءً على الوقت وسياسة الرحلة.

> **تصميم مقترح:** قبل الموعد النهائي العميل يقدر يلغي. بعده يتم تطبيق سياسة الإلغاء المتفق عليها: منع الإلغاء أو غرامة/خصم من المبلغ المسترد.

**Relationships:** `TRIPS (1) → (0..1) TRIP_CANCELLATION_POLICIES`

> **غير محسوم:** هل بعد الـ Deadline الإلغاء ممنوع تمامًا، ولا مسموح مع خصم؟ وجود `cancellation_fee_amount` وحده مش كفاية لتحديد السلوك.

### Booking

#### 2.16 BOOKINGS
الجدول الأساسي للحجوزات.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `booking_id` | BIGINT | PK | Booking ID |
| `trip_id` | BIGINT | FK | Booked trip |
| `trip_vehicle_id` | BIGINT | FK → TRIP_VEHICLES | العربية اللي الحجز فيها؛ لازم تتبع `trip_id` (**جديد 2026-12-21**). الحجز الواحد كله في عربية واحدة |
| `customer_id` | BIGINT | FK → USERS | Customer account |
| `boarding_stop_id` | BIGINT | FK → TRIP_STOPS | محطة الركوب (**جديد 2026-12-21**) |
| `dropoff_stop_id` | BIGINT | FK → TRIP_STOPS | محطة النزول (**جديد 2026-12-21**) |
| `booking_status` | VARCHAR(20) | NOT NULL | Booking status |
| `total_amount` | DECIMAL(10,2) | NOT NULL | Total booking amount (تاريخي وقت الحجز) |
| `idempotency_key` | VARCHAR(80) | UNIQUE مع `customer_id` | منع الحجز المكرر عند إعادة المحاولة (**جديد 2026-12-21**) |
| `requested_at` | DATETIME | NOT NULL | Booking request time |
| `decision_at` | DATETIME | NULL | Company decision time |
| `cancelled_at` | DATETIME | NULL | Cancellation time |
| `cancelled_by` | VARCHAR(10) | NULL | مين لغى: `CUSTOMER`/`COMPANY`/`SYSTEM` (**جديد 2026-12-21**) |
| `cancellation_reason` | VARCHAR(255) | NULL | Cancellation reason (اختياري) |

**Booking Statuses**

| Status | Meaning |
|---|---|
| PENDING | Waiting for company decision |
| CONFIRMED | Accepted by company |
| REJECTED | Rejected by company |
| CANCELLED | Cancelled (مين لغى في `cancelled_by`) |
| COMPLETED | الرحلة اتنفذت (**مؤجّل**: بيتفعّل مع دورة حياة الرحلة) |

> **اتعدّل 2026-12-21:** `EXPIRED` اتشالت ومعاها عمود `expires_at` (مفيش مهلة دلوقتي). `COMPLETED` معرّفة بس مش فعّالة لحد ما نعمل دورة حياة الرحلة.

**Relationships**
```
TRIPS (1) → (M) BOOKINGS
TRIP_VEHICLES (1) → (M) BOOKINGS
USERS (Customer) (1) → (M) BOOKINGS
TRIP_STOPS (1) → (M) BOOKINGS (boarding_stop_id)
TRIP_STOPS (1) → (M) BOOKINGS (dropoff_stop_id)
BOOKINGS (1) → (M) BOOKING_SEATS
```
العميل يقدر يعمل حجوزات كتير، والرحلة الواحدة يكون عليها حجوزات كتير.

> **ملاحظة مهمة:** `total_amount` بيتحفظ وقت إنشاء الحجز كقيمة تاريخية، حتى لو سعر الرحلة اتغير بعد كده.

#### 2.17 BOOKING_SEATS
الجدول اللي بيربط كل Booking بالمقاعد اللي العميل اختارها.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `booking_seat_id` | BIGINT | PK | Booking seat row ID |
| `booking_id` | BIGINT | FK | Related booking |
| `seat_map_seat_id` | BIGINT | FK | Selected seat |
| `created_at` | DATETIME | NOT NULL | Selection time |

> **معتمد:** حذف `trip_seat_id` واستخدام `seat_map_seat_id` بدله، وحذف `seat_price` لأن السعر على مستوى الرحلة، وعدم تكرار المقعد في جدول زي `SEAT_RESERVATIONS`.

**Relationships**
```
BOOKINGS (1) → (M) BOOKING_SEATS
SEAT_MAP_SEATS (1) → (M) BOOKING_SEATS
```

**Example: Booking رقم 100 اختار ثلاثة مقاعد**

| booking_seat_id | booking_id | seat_map_seat_id |
|---|---|---|
| 1 | 100 | 15 |
| 2 | 100 | 16 |
| 3 | 100 | 17 |

> **ملاحظة مهمة:** `seat_map_seat_id` هو تعريف المقعد داخل قالب Seat Map، والقالب ممكن تستخدمه عربيات كتير. فمنع حجز نفس المقعد مرتين في نفس العربية لازم يكون على `(trip_vehicle_id, seat_map_seat_id)`. الـ Unique على `(booking_id, seat_map_seat_id)` يمنع التكرار داخل نفس الحجز بس.
>
> **اتحسم 2026-12-21:** المنع بيتعمل بجدول مستقل `TRIP_ACTIVE_SEATS(trip_vehicle_id, seat_map_seat_id)` عليه `UNIQUE`، بيمسك صف لكل مقعد `PENDING` أو `CONFIRMED` ويتمسح لما يتحرر. ده أنضف من إضافة أعمدة لـ `BOOKING_SEATS`. الإرسال في Transaction مع Lock على صف الرحلة (عشان ترتيب ملء العربيات يتسلسل صح).

#### 2.17.1 TRIP_ACTIVE_SEATS (**جديد 2026-12-21**)
المقاعد الممسوكة حاليًا في كل عربية (`PENDING` أو `CONFIRMED`)، عشان نمنع حجز نفس المقعد مرتين حتى تحت التزامن.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `trip_vehicle_id` | BIGINT | FK, PK مع `seat_map_seat_id` | العربية (**اتعدّل 2026-12-21**، كان `trip_id`) |
| `seat_map_seat_id` | BIGINT | FK | المقعد الممسوك |

- `UNIQUE(trip_vehicle_id, seat_map_seat_id)`: نفس المقعد في نفس العربية ما يتمسكش مرتين.
- الصف يتضاف لما المقعد يبقى `PENDING`، ويفضل لو `CONFIRMED`، ويتمسح لما يتحرر (`REJECTED`/`CANCELLED`).
- الإرسال بيتعمل في Transaction مع Lock على صف الرحلة.

**Relationships**
```
TRIP_VEHICLES (1) → (M) TRIP_ACTIVE_SEATS
SEAT_MAP_SEATS (1) → (M) TRIP_ACTIVE_SEATS
```

### Waiting List

#### 2.17.2 WAITING_LIST_ENTRIES (**جديد 2026-12-21**، اتنقل من Roadmap للـ MVP)
العملاء اللي مستنيين مقاعد في رحلة اتملت. الانضمام بالسؤال، والعميل بيحدد عدد المقاعد. لما مقعد يفضى أو الشركة تنزّل عربية، بنمشي في القائمة بالترتيب.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `waiting_entry_id` | BIGINT | PK | Entry ID |
| `trip_id` | BIGINT | FK → TRIPS, UNIQUE مع `customer_id` | الرحلة المستني عليها |
| `customer_id` | BIGINT | FK → USERS | العميل |
| `seats_wanted` | INT | NOT NULL | المقاعد الباقية المطلوبة؛ بتقلّ مع كل حجز جزئي، و0 = اتقفل |
| `status` | VARCHAR(12) | NOT NULL | `WAITING` / `OFFERED` / `FULFILLED` / `CANCELLED` |
| `offered_trip_vehicle_id` | BIGINT | FK → TRIP_VEHICLES, NULL | العربية المعمولّه فيها عرض (لو `OFFERED`) |
| `offer_seats` | INT | NULL | عدد المقاعد المعروضة دلوقتي |
| `offer_expires_at` | DATETIME | NULL | نهاية النص ساعة بتاعة العرض |
| `created_at` | DATETIME | NOT NULL | وقت الدخول = الترتيب في الطابور (الأقدم الأول) |
| `updated_at` | DATETIME | NOT NULL | آخر تحديث |

- `UNIQUE(trip_id, customer_id)`: سطر واحد لكل عميل في الرحلة؛ لو خرج ورجع نفس السطر يتعاد استخدامه.
- الترتيب في الطابور = `created_at`.
- حد **3 رحلات** للعميل بيتأكد منه الخادم بالعدّ، مش قيد في الـ DB.
- **بعد ما ميعاد الرحلة يعدّي، صفوف القائمة بتاعة الرحلة تتقفل/تتمسح** (الرحلة خلصت). نسخة التجربة بتتجاهل قوائم الرحلات الفايتة؛ التنظيف الفعلي مع دورة حياة الرحلة/الـ Backend.

**Relationships**
```
TRIPS (1) → (M) WAITING_LIST_ENTRIES
USERS (Customer) (1) → (M) WAITING_LIST_ENTRIES
TRIP_VEHICLES (1) → (0..M) WAITING_LIST_ENTRIES (offered_trip_vehicle_id)
```

### Customer Support & Notifications

#### 2.18 COMPLAINTS
الجدول الأساسي لشكاوى العملاء (Customer Support).

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `complaint_id` | BIGINT | PK | Complaint ID |
| `customer_id` | BIGINT | FK → USERS | Customer who submitted it |
| `subject` | VARCHAR(150) | NOT NULL | Complaint subject |
| `complaint_description` | TEXT | NOT NULL | Complaint details |
| `complaint_status` | VARCHAR(20) | NOT NULL | Complaint status |
| `created_at` | DATETIME | NOT NULL | Submission time |
| `updated_at` | DATETIME | NOT NULL | Last update |

**Complaint Status:** OPEN · IN_PROGRESS · RESOLVED · CLOSED

**Relationships:** `USERS (Customer) (1) → (M) COMPLAINTS`. العميل ممكن يقدم أكتر من شكوى، وكل شكوى مرتبطة بعميل واحد. ومش هنضيف `COMPLAINT_MESSAGES` أو `PAYMENT_MESSAGES`.

#### 2.19 NOTIFICATIONS
الجدول المسؤول عن الإشعارات داخل النظام.

| Attribute | Data Type | Key / Constraint | Description |
|---|---|---|---|
| `notification_id` | BIGINT | PK | Notification ID |
| `user_id` | BIGINT | FK → USERS | Notification recipient |
| `notification_type` | VARCHAR(50) | NOT NULL | Notification type |
| `title` | VARCHAR(150) | NOT NULL | Notification title |
| `message` | TEXT | NOT NULL | Notification content |
| `related_booking_id` | BIGINT | FK, NULL | Related booking |
| `related_trip_id` | BIGINT | FK, NULL | Related trip |
| `is_read` | BOOLEAN | NOT NULL | Read status |
| `created_at` | DATETIME | NOT NULL | Creation time |

**Relationships**
```
USERS (1) → (M) NOTIFICATIONS
BOOKINGS (0..1) → (M) NOTIFICATIONS (related_booking_id)
TRIPS (0..1) → (M) NOTIFICATIONS (related_trip_id)
```
أمثلة الإشعارات: Booking confirmed · Booking rejected · Booking expired · Booking cancelled · Trip cancelled · Complaint status updated

## 3. Relationships: Complete Summary

| # | Parent Table | Child Table | Foreign Key | Cardinality | الشرح |
|---|---|---|---|---|---|
| 1 | ROLES | USERS | `role_id` | 1 : M | كل Role له Users كتير |
| 2 | USERS | COMPANY_ADMINS | `user_id` | 1 : 0..1 | حساب له Admin Mapping واحد كحد أقصى |
| 3 | COMPANIES | COMPANY_ADMINS | `company_id` | 1 : M | الشركة ممكن يكون لها Admins كتير |
| 4 | USERS | DRIVER_MANAGEMENT | `user_id` | 1 : 0..1 | حساب له Driver Mapping واحد كحد أقصى |
| 5 | COMPANIES | DRIVER_MANAGEMENT | `company_id` | 1 : M | الشركة ممكن يكون لها Drivers كتير |
| 6 | COMPANIES | COMPANY_BRANCHES | `company_id` | 1 : M | الشركة لها فروع كتير |
| 7 | GOVERNORATES | CENTERS | `governorate_id` | 1 : M | المحافظة تحتوي على مراكز |
| 8 | GOVERNORATES | COMPANY_BRANCHES | `governorate_id` | 1 : M | المحافظة فيها فروع شركات |
| 9 | CENTERS | COMPANY_BRANCHES | `center_id` | 1 : M | المركز فيه فروع شركات |
| 10 | VEHICLE_TYPES | SEAT_MAP_SEATS | `vehicle_type_id` | 1 : M | نوع المركبة ليه مقاعد خريطته (**اتعدّل 2026-12-20**) |
| 12 | COMPANIES | TRIPS | `company_id` | 1 : M | الشركة تنشئ رحلات |
| 13 | TRIPS | TRIP_STOPS | `trip_id` | 1 : M | الرحلة لها محطات مرتّبة (**جديد 2026-12-20**) |
| 14 | CENTERS | TRIP_STOPS | `center_id` | 1 : M | المركز كمحطة على مسارات الرحلات (**جديد 2026-12-20**) |
| 15 | TRIPS | TRIP_VEHICLES | `trip_id` | 1 : M | الرحلة تحتها عربية أو أكتر بترتيب ملء (**اتعدّل 2026-12-21**) |
| 16 | VEHICLE_TYPES | TRIP_VEHICLES | `vehicle_type_id` | 1 : M | النوع بيستخدم في عربيات رحلات متعددة |
| 15.1 | TRIP_VEHICLES | BOOKINGS | `trip_vehicle_id` | 1 : M | العربية عليها حجوزات (**جديد 2026-12-21**) |
| 17 | TRIPS | TRIP_DRIVER_ASSIGNMENTS | `trip_id` | 1 : M | الرحلة لها سجل تعيينات |
| 18 | DRIVER_MANAGEMENT | TRIP_DRIVER_ASSIGNMENTS | `driver_id` | 1 : M | السائق له تعيينات متعددة |
| 19 | TRIPS | TRIP_CANCELLATION_POLICIES | `trip_id` | 1 : 0..1 | سياسة إلغاء واحدة كحد أقصى |
| 20 | TRIPS | BOOKINGS | `trip_id` | 1 : M | الرحلة عليها حجوزات متعددة |
| 21 | USERS | BOOKINGS | `customer_id` | 1 : M | العميل يعمل حجوزات متعددة |
| 22 | BOOKINGS | BOOKING_SEATS | `booking_id` | 1 : M | الحجز يحتوي على مقاعد |
| 23 | SEAT_MAP_SEATS | BOOKING_SEATS | `seat_map_seat_id` | 1 : M | المقعد يظهر في حجوزات رحلات مختلفة |
| 30 | TRIP_STOPS | BOOKINGS | `boarding_stop_id` | 1 : M | محطة الركوب (**جديد 2026-12-21**) |
| 31 | TRIP_STOPS | BOOKINGS | `dropoff_stop_id` | 1 : M | محطة النزول (**جديد 2026-12-21**) |
| 32 | TRIP_VEHICLES | TRIP_ACTIVE_SEATS | `trip_vehicle_id` | 1 : M | المقاعد الممسوكة حاليًا في العربية (**اتعدّل 2026-12-21**) |
| 33 | SEAT_MAP_SEATS | TRIP_ACTIVE_SEATS | `seat_map_seat_id` | 1 : M | المقعد الممسوك (**جديد 2026-12-21**) |
| 34 | TRIPS | WAITING_LIST_ENTRIES | `trip_id` | 1 : M | قائمة انتظار الرحلة (**جديد 2026-12-21**) |
| 35 | USERS | WAITING_LIST_ENTRIES | `customer_id` | 1 : M | العميل في قوائم انتظار (**جديد 2026-12-21**) |
| 36 | TRIP_VEHICLES | WAITING_LIST_ENTRIES | `offered_trip_vehicle_id` | 1 : 0..M | العربية المعمولّه فيها عرض، اختياري (**جديد 2026-12-21**) |
| 24 | USERS | COMPLAINTS | `customer_id` | 1 : M | العميل يقدم شكاوى متعددة |
| 25 | USERS | NOTIFICATIONS | `user_id` | 1 : M | المستخدم يستقبل إشعارات متعددة |
| 26 | BOOKINGS | NOTIFICATIONS | `related_booking_id` | 0..1 : M | إشعار ممكن يرتبط بحجز (اختياري) |
| 28 | TRIP_VEHICLES | TRIP_BLOCKED_SEATS | `trip_vehicle_id` | 1 : M | المقاعد المقفولة في العربية (**اتعدّل 2026-12-21**) |
| 29 | SEAT_MAP_SEATS | TRIP_BLOCKED_SEATS | `seat_map_seat_id` | 1 : M | المقعد ممكن يتقفل في رحلات كتير (**جديد 2026-12-20**) |
| 27 | TRIPS | NOTIFICATIONS | `related_trip_id` | 0..1 : M | إشعار ممكن يرتبط برحلة (اختياري) |

## 4. ERD Structure: How the Tables Connect

الـ ERD في التقرير مقسم لمجموعات (Modules) عشان يسهل رسمه وفهمه. هنا نفس المجموعات كنص.

| Module | Tables |
|---|---|
| 4.1 Account & Roles | ROLES، USERS، COMPANY_ADMINS، DRIVER_MANAGEMENT، ويوصلوا بـ COMPANIES |
| 4.2 Company & Locations | COMPANIES، COMPANY_BRANCHES، GOVERNORATES، CENTERS |
| 4.3 Vehicle & Seat Map | VEHICLE_TYPES، SEAT_MAP_SEATS |
| 4.4 Trips | TRIPS، TRIP_STOPS، TRIP_VEHICLES، TRIP_BLOCKED_SEATS، TRIP_DRIVER_ASSIGNMENTS، TRIP_CANCELLATION_POLICIES |
| 4.5 Booking | BOOKINGS، BOOKING_SEATS، TRIP_ACTIVE_SEATS |
| 4.5.1 Waiting List | WAITING_LIST_ENTRIES |
| 4.6 Customer Support & Notifications | COMPLAINTS، NOTIFICATIONS |

- كل حساب له Role واحد. ربط الشركة بالـ Admin أو الـ Driver يتم من خلال جدول منفصل، وليس من `USERS`.
- الشركة لها فروع كتير، وكل فرع مربوط بمحافظة ومركز.

```mermaid
erDiagram
    ROLES ||--o{ USERS : role_id
    USERS ||--o| COMPANY_ADMINS : user_id
    COMPANIES ||--o{ COMPANY_ADMINS : company_id
    USERS ||--o| DRIVER_MANAGEMENT : user_id
    COMPANIES ||--o{ DRIVER_MANAGEMENT : company_id
    COMPANIES ||--o{ COMPANY_BRANCHES : company_id
    GOVERNORATES ||--o{ CENTERS : governorate_id
    GOVERNORATES ||--o{ COMPANY_BRANCHES : governorate_id
    CENTERS ||--o{ COMPANY_BRANCHES : center_id
    VEHICLE_TYPES ||--o{ SEAT_MAP_SEATS : vehicle_type_id
    COMPANIES ||--o{ TRIPS : company_id
    TRIPS ||--o{ TRIP_STOPS : trip_id
    CENTERS ||--o{ TRIP_STOPS : center_id
    TRIPS ||--o{ TRIP_VEHICLES : trip_id
    VEHICLE_TYPES ||--o{ TRIP_VEHICLES : vehicle_type_id
    TRIP_VEHICLES ||--o{ TRIP_BLOCKED_SEATS : trip_vehicle_id
    SEAT_MAP_SEATS ||--o{ TRIP_BLOCKED_SEATS : seat_map_seat_id
    TRIPS ||--o{ TRIP_DRIVER_ASSIGNMENTS : trip_id
    DRIVER_MANAGEMENT ||--o{ TRIP_DRIVER_ASSIGNMENTS : driver_id
    TRIPS ||--o| TRIP_CANCELLATION_POLICIES : trip_id
    TRIPS ||--o{ BOOKINGS : trip_id
    TRIP_VEHICLES ||--o{ BOOKINGS : trip_vehicle_id
    USERS ||--o{ BOOKINGS : customer_id
    BOOKINGS ||--o{ BOOKING_SEATS : booking_id
    SEAT_MAP_SEATS ||--o{ BOOKING_SEATS : seat_map_seat_id
    TRIP_STOPS ||--o{ BOOKINGS : boarding_stop_id
    TRIP_STOPS ||--o{ BOOKINGS : dropoff_stop_id
    TRIP_VEHICLES ||--o{ TRIP_ACTIVE_SEATS : trip_vehicle_id
    SEAT_MAP_SEATS ||--o{ TRIP_ACTIVE_SEATS : seat_map_seat_id
    USERS ||--o{ COMPLAINTS : customer_id
    USERS ||--o{ NOTIFICATIONS : user_id
    BOOKINGS |o--o{ NOTIFICATIONS : related_booking_id
    TRIPS |o--o{ NOTIFICATIONS : related_trip_id
    TRIPS ||--o{ WAITING_LIST_ENTRIES : trip_id
    USERS ||--o{ WAITING_LIST_ENTRIES : customer_id
    TRIP_VEHICLES |o--o{ WAITING_LIST_ENTRIES : offered_trip_vehicle_id
```

## 5. Booking Workflow

دي أهم عملية في النظام، ولازم تكون واضحة في تصميم قاعدة البيانات.

1. **Customer selects a trip:** العميل يختار الرحلة، وبعدها مقعدًا أو أكتر من خريطة **العربية المفتوحة** (أصغر `position` لسه فيها فاضي). الحجز الواحد كله في عربية واحدة.
2. **Create Booking Request:** يتم إنشاء سجل في `BOOKINGS` بحالة `PENDING` (مع `boarding_stop_id`/`dropoff_stop_id` و`idempotency_key`)، وتُضاف المقاعد المختارة في `BOOKING_SEATS` (من 1 لـ 4 مقاعد).
3. **Temporary seat blocking:** يتضاف صف في `TRIP_ACTIVE_SEATS` لكل مقعد، والـ `UNIQUE(trip_vehicle_id, seat_map_seat_id)` يمنع أي حجز تاني ياخد نفس المقعد، في Transaction مع Lock على صف الرحلة. لما **كل عربيات الرحلة** تمتلي، الرحلة تبان «كاملة» والعميل يروح لقايمة الانتظار (`waiting_list`)، والشركة تقدر تضيف عربية جديدة.
4. **Company Admin decision:** الشركة تراجع الطلب وتختار Confirm أو Reject.
5. **If Confirmed:** الحالة تبقى `CONFIRMED`، وتظل المقاعد غير متاحة للحجوزات الأخرى.
6. **If Rejected:** الحالة تبقى `REJECTED`، وصفوف المقاعد تتمسح من `TRIP_ACTIVE_SEATS` فتبقى متاحة.
7. **مفيش مهلة دلوقتي:** الطلب يفضل `PENDING` لحد ما الشركة ترد أو العميل يلغي (`EXPIRED` اتلغت 2026-12-21).
8. **Customer cancellation:** العميل يلغي المستني في أي وقت، والمؤكد لحد `cancellation_deadline_at`؛ والإلغاء بيمسح صفوف المقاعد من `TRIP_ACTIVE_SEATS`.

## 6. Tables Removed from the Current Design

جداول أو حقول مش هنرجع نضيفها في النسخة الحالية من غير قرار جديد.

| Removed item | السبب |
|---|---|
| `USERS.company_id` | الشركة تتحدد من Mapping Tables |
| `USER_ROLES` | كل User له Role واحد |
| `COMPANIES.description` | مش مطلوب |
| `COMPANIES.address` | العناوين في `COMPANY_BRANCHES` |
| `COMPANIES.company_status` | مش مطلوب في النسخة الحالية |
| `GOVERNORATES.is_active` | تم حذفه |
| `CENTERS.is_active` | تم حذفه |
| `SEAT_MAPS.map_name` | مش مطلوب |
| `TRIP_VEHICLES.total_seats` | بيتحسب من `SEAT_MAP_SEATS` بتاعة نوع العربية |
| `TRIP_SEATS` | تم الاستغناء عنه |
| `SEAT_RESERVATIONS` | غير موجود في التصميم الحالي |
| `BOOKING_SEATS.trip_seat_id` | تم استبداله بـ `seat_map_seat_id` |
| `BOOKING_SEATS.seat_price` | السعر على مستوى الرحلة |
| `TRIP_CANCELLATION_POLICIES.allow_customer_cancellation` | الإلغاء تحدده سياسة الوقت |
| `COMPLAINT_MESSAGES` | مش مطلوب في التصميم الحالي |
| `PAYMENT_MESSAGES` | مش مطلوب |
| `PLATFORM_SETTINGS` | تم استبعاده من التصميم الحالي |
| Physical Vehicles / Plate Numbers | المشروع يعتمد على Trip-specific Seat Map وليس تسجيل مركبات فعلية |

## 7. Future Roadmap (خارج الـ MVP)

مش ضمن الـ 20 جدول الأساسية، وممكن نرجع لها لاحقًا.

| Feature | Suggested table | Purpose |
|---|---|---|
| ~~Waiting List~~ | `WAITING_LIST_ENTRIES` | **اتنقل للـ MVP 2026-12-21** — شوف 2.17.2 |
| Payment | `PAYMENTS` | تسجيل عمليات الدفع |
| Refund | `REFUNDS` | تسجيل المبالغ المستردة |
| Rating | `RATINGS` | تقييم الرحلة |
| Review | `REVIEWS` | كتابة مراجعة |
| Company Reply | `COMPANY_REPLIES` | رد الشركة على المراجعات |

الـ Rating والـ Review والـ Company Reply ظهروا في الرسم اليدوي، لكنهم مش من جداول الـ MVP الحالية. لو بقوا أساسيين، هنضيفهم بعلاقاتهم بشكل مستقل.

## 8. Final MVP Tables Inventory (20 tables)

| # | Table | الوصف |
|---|---|---|
| 1 | ROLES | أنواع الحسابات |
| 2 | USERS | بيانات الحسابات |
| 3 | COMPANIES | بيانات الشركات |
| 4 | COMPANY_BRANCHES | فروع الشركات |
| 5 | COMPANY_ADMINS | ربط Admin بالشركة |
| 6 | DRIVER_MANAGEMENT | ربط Driver بالشركة |
| 7 | GOVERNORATES | المحافظات |
| 8 | CENTERS | المراكز |
| 9 | VEHICLE_TYPES | أنواع المركبات |
| 10 | ~~SEAT_MAPS~~ | اتشال 2026-12-20 |
| 11 | SEAT_MAP_SEATS | مقاعد خريطة نوع المركبة |
| 12 | TRIPS | الرحلات |
| 12.1 | TRIP_STOPS | محطات مسار الرحلة بالترتيب (جديد 2026-12-20) |
| 13 | TRIP_VEHICLES | عربيات الرحلة (نسخ أنواع مركبات) بترتيب ملء (**اتعدّل 2026-12-21**، كان `TRIP_CONFIGURATIONS`) |
| 13.1 | TRIP_BLOCKED_SEATS | المقاعد المقفولة في العربية (جديد 2026-12-20) |
| 14 | TRIP_DRIVER_ASSIGNMENTS | تعيين السائقين |
| 15 | TRIP_CANCELLATION_POLICIES | سياسة إلغاء الرحلة |
| 16 | BOOKINGS | الحجوزات |
| 17 | BOOKING_SEATS | المقاعد المختارة في الحجز |
| 17.1 | TRIP_ACTIVE_SEATS | المقاعد الممسوكة حاليًا في العربية لمنع التكرار (جديد 2026-12-21) |
| 17.2 | WAITING_LIST_ENTRIES | قائمة انتظار الرحلة (جديد 2026-12-21، اتنقل من Roadmap) |
| 18 | COMPLAINTS | شكاوى العملاء |
| 19 | NOTIFICATIONS | الإشعارات |

## 9. نقاط لازم نقفلها قبل اعتماد الـ ERD النهائي

| # | الموضوع | القرار المطلوب |
|---|---|---|
| 1 | Trip and Branch | هل كل رحلة لازم تتبع فرعًا محددًا؟ لو نعم نضيف `branch_id` في `TRIPS` |
| 2 | ~~Seat Availability~~ | **اتحسم 2026-12-21:** جدول `TRIP_ACTIVE_SEATS` بـ `UNIQUE(trip_id, seat_map_seat_id)` يمنع حجز المقعد مرتين، في Transaction مع Lock |
| 3 | ~~Seat Map Changes~~ | **اتحسم 2026-12-20:** الخريطة المستخدمة ما تتعدلش ولا تتمسح. التغيير = نوع جديد، والقديم يتوقف |
| 4 | ~~Cancellation~~ | **اتحسم 2026-12-21:** بعد الـ Deadline الإلغاء ممنوع (مفيش دفع فمفيش غرامة)؛ `cancellation_fee_amount` dormant لحد ما يبقى فيه دفع |
| 5 | Driver Scheduling | هل ممنوع تعيين السائق في رحلتين مواعيدهما متداخلة؟ |
| 6 | Driver Information | هل `DRIVER_MANAGEMENT` يفضل بالثلاثة حقول فقط، أم نحتاج بيانات إضافية للسائق؟ |
| 7 | No-show / Completed | تحديد دورة انتهاء الرحلة وحالة العميل الذي لم يحضر |
| 8 | Notifications | هل الإشعارات داخل التطبيق فقط في الـ MVP؟ |

**ملاحظتين إضافيتين من المراجعة**
- `COMPANY_BRANCHES` فيه `governorate_id` و`center_id` مع إن المركز بيحدد المحافظة. ممكن يتسجل فرع بمركز مش تابع لمحافظته؛ الحل إما حذف `governorate_id` أو التحقق من التطابق.
- ~~`row_number` في `SEAT_MAP_SEATS` كلمة محجوزة في MySQL 8.0.~~ اتحلت 2026-12-20: بقى `seat_row`.

## 10. الخلاصة

التصميم الحالي مبني على 20 جدولًا، وبيفصل بين الحسابات والأدوار والشركات والفروع والسائقين والرحلات والحجوزات وقائمة الانتظار وخدمة العملاء.

أهم نقطة في التصميم إننا فصلنا `USERS` عن بيانات الشركة، وفصلنا تعريف المقاعد في `SEAT_MAP_SEATS` (مربوطة بنوع المركبة) عن اختيار المقاعد في `BOOKING_SEATS`، مع ربط الرحلة بعربياتها من خلال `TRIP_VEHICLES` (كل عربية نسخة من نوع مركبة).

مشكلة حجز نفس المقعد في نفس الرحلة **اتقفلت 2026-12-21** بجدول `TRIP_ACTIVE_SEATS`. فاضل علاقة الرحلة بالفرع، ودي بتأثر على صحة قاعدة البيانات.

## 11. سجل التعديلات
| التاريخ | الجدول | التعديل | المصدر |
|---|---|---|---|
| 2026-12-20 | `GOVERNORATES`، `CENTERS` | الاسم بعمودين (عربي وإنجليزي)، والمسح ممنوع لو مستخدم، والتعديل من الـ DB بس، ومفيش إحداثيات | `docs/features/locations/PLAN.md` |
| 2026-12-20 | `SEAT_MAPS` | اتشال | `docs/features/seat_maps/PLAN.md` |
| 2026-12-20 | `VEHICLE_TYPES` | `is_active`، والنوع وخريطته واحد لواحد | `docs/features/seat_maps/PLAN.md` |
| 2026-12-20 | `SEAT_MAP_SEATS`، `TRIP_CONFIGURATIONS` | `seat_map_id` بقى `vehicle_type_id` | `docs/features/seat_maps/PLAN.md` |
| 2026-12-20 | `TRIP_BLOCKED_SEATS` | جدول جديد للمقاعد اللي الشركة بتقفلها في رحلتها | `docs/features/seat_maps/PLAN.md` |
| 2026-12-20 | `SEAT_MAP_SEATS` | `row_number`/`column_number` بقوا `seat_row`/`seat_col` (أقصى 4 أعمدة)، و`seat_type` اتشال | `docs/features/seat_maps/PLAN.md` |
| 2026-12-20 | `TRIPS`، `TRIP_STOPS` | اتشال `origin_center_id`/`destination_center_id` من `TRIPS`؛ المسار بقى محطات مرتّبة في جدول `TRIP_STOPS` الجديد | `docs/features/trip_search/PLAN.md` |
| 2026-12-21 | `BOOKINGS`، `TRIP_ACTIVE_SEATS` | اتضاف `boarding_stop_id`/`dropoff_stop_id` (FK→`TRIP_STOPS`) و`cancelled_by` و`idempotency_key`؛ اتشال `expires_at` و`EXPIRED` (مفيش مهلة)، واتضافت `COMPLETED` (مؤجّلة)؛ وجدول جديد `TRIP_ACTIVE_SEATS` لمنع حجز المقعد مرتين | `docs/features/booking/PLAN.md` |
| 2026-12-21 | `TRIP_VEHICLES` (كان `TRIP_CONFIGURATIONS`)، `TRIP_ACTIVE_SEATS`، `TRIP_BLOCKED_SEATS`، `BOOKINGS` | الرحلة بقت تحتها أكتر من عربية بترتيب ملء: `TRIP_CONFIGURATIONS` (1:1) بقى `TRIP_VEHICLES` (M) بـ `position`؛ والمقاعد (`TRIP_ACTIVE_SEATS`/`TRIP_BLOCKED_SEATS`) والحجز (`BOOKINGS`) اتربطوا بـ `trip_vehicle_id` مش `trip_id` | `docs/features/waiting_list/PLAN.md`، `docs/features/company_trips/PLAN.md` |
| 2026-12-21 | `WAITING_LIST_ENTRIES` | جدول جديد لقائمة الانتظار (اتنقل من Roadmap للـ MVP): العميل، الرحلة، المقاعد الباقية، الحالة، العرض الحالي ووقت انتهاءه؛ الترتيب بـ `created_at`؛ وتتصفّر لما ميعاد الرحلة يعدّي | `docs/features/waiting_list/PLAN.md` |
