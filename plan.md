# Markob: الخطة الكاملة للمشروع

الملف ده هو الخريطة الكبيرة للمشروع من أوله لآخره. التقسيم ماشي على `docs/Features.pdf` و`docs/Functions.pdf` (قرارك 2026-12-20)، ومعاه اللي اتضاف في النقاش. القواعد العامة في `docs/GENERAL.md`، وكل فيتشر ليها خطة في `docs/features/<feature>/PLAN.md`.

## 1. طريقة الشغل
1. **فيتشر واحدة في المرة.** أنا أشرح اللي فهمته منها، وإنت تصحّح.
2. بعدها أسألك عن المشاكل والإضافات، **سؤال واحد في المرة.**
3. أكتب اللي اتفقنا عليه في الـ `PLAN.md` بتاعها، وبعدين أقسمها **تاجز** (Epics)، وكل تاج فيه **4 لـ 6 ايشوهات** صغيرة.
4. أرفع الايشوهات على GitHub:
   - Label للفيتشر: `feature:<name>`.
   - Label للتاج: `epic:<name>-<tag>`.
   - كل ايشو فيها `Depends on` بأرقام الايشوهات اللي لازم تخلص قبلها.
   - **الايشوهات للـ implementation بس.** تحديث التوثيق (`Database.md`، وملفات الـ spec) بيتعمل وقت النقاش أو في نفس الـ PR بتاع الكود، ومالوش ايشو.
5. ننتقل للفيتشر اللي بعدها.
6. **الشاشات بتمشي على ملفات الـ UI** اللي في `design/` (`UI-UX.html` و`UI-UX-Dark.html`).

**ليه التقسيم بالبيانات مش بالدور؟** (من الـ PDF) نفس الرحلة العميل بيدوّر عليها، والشركة بتعدّلها، والمنصة بتتابعها. لو قسمنا بالدور، كود الرحلة هيتكرر في 3 أماكن.

**الحالات:** ✅ خلصت · 🟢 النقاش خلص والايشوهات اترفعت · 🟡 النقاش شغال · ⬜ لسه · ⏸ بعدين

## 2. الفيتشرز

| # | الفيتشر | الفانكشنز (من الـ PDF + الإضافات) | الشاشات | الحالة | الخطة |
|---|---|---|---|---|---|
| 0 | `core` (الأساس، مش فيتشر) | `saveToken`، `getToken`، `clearToken`، `mapApiError`، `callPhone`، `openWhatsApp`، والـ Design System، والتنقل، والاعتماديات | | 🟡 جزء اتعمل مع الـ Auth | `docs/features/core/PLAN.md` |
| 1 | `auth` | `login`، `register`، `restoreSession`، `changePassword`، `logout`. **اتعمل زيادة:** تسجيل مدير شركة، وإعادة التقديم بعد الرفض، وحذف الحساب | البداية، الدخول، إنشاء حساب، نسيت كلمة المرور، تغيير كلمة المرور | ✅ (فاضل تجربة التليفون) | `docs/features/auth/` |
| 2 | `locations` | `getGovernorates`. ~~`addGovernorate`، `updateGovernorate`، `addCenter`، `updateCenter`~~ اتلغوا: التعديل في الـ DB | اختيار المكان. ~~إدارة المحافظات والمراكز~~ اتلغت | 🟢 ايشوهات #1، #2، #4 لـ #8 | `docs/features/locations/PLAN.md` |
| 3 | `seat_maps` | `getSeatMaps`، `createSeatMap`، `updateSeatMap` (لو مش مستخدمة). **إضافة:** إيقاف خريطة | قائمة الخرائط، رسم الخريطة (عند المنصة بس) | 🟢 ايشوهات #12 لـ #21 | `docs/features/seat_maps/PLAN.md` |
| 4 | `trip_search` | `searchTrips`، `filterTrips`، `getTripDetails`. **إضافة:** البحث في محطات المسار | الرئيسية والبحث، النتائج، التصفية | 🟢 | `docs/features/trip_search/PLAN.md` |
| 5 | `booking` | `toggleSeat`، `submitBooking`، `getMyBookings`، `getBookingDetails`، `cancelMyBooking`. **إضافة:** اختيار محطة الركوب | اختيار المقاعد، مراجعة الطلب، رحلاتي، تفاصيل الحجز | 🟢 | `docs/features/booking/PLAN.md` |
| 15 | `routes` (جديدة) | حفظ مسار، ومساراتي، واختيار مسار | صفحة المسارات | ⬜ | `docs/features/routes/PLAN.md` |
| 6 | `company_trips` | `getCompanyTrips`، `getCompanyTripDetails`، `createTrip`، `updateTrip`، `duplicateTrip`، `changeTripDriver`، `cancelTrip`. **إضافة:** المسار بالمحطات، وقفل مقاعد في الرحلة | الرحلات، رحلة جديدة أو تعديل، تفاصيل الرحلة، النسخ | ⬜ | `docs/features/company_trips/PLAN.md` |
| 7 | `company_bookings` | `getCompanyBookings`، `confirmBooking`، `rejectBooking`، `cancelConfirmedBooking`، `markNoShow` | اليوم، الحجوزات | ⬜ | `docs/features/company_bookings/PLAN.md` |
| 8 | `company_profile` | `getCompanyProfile`، `updateCompanyProfile`، `getBranches`، `addBranch`، `updateBranch` | بيانات الشركة، الفروع | ⬜ | `docs/features/company_profile/PLAN.md` |
| 9 | `drivers` | `getDrivers`، `addDriver`، `updateDriver` | السائقين | ⬜ | `docs/features/drivers/PLAN.md` |
| 10 | `companies` | `getCompanies`، `addCompany`، `updateCompany`، `createCompanyAdmin`. **إضافة:** موافقة المنصة على طلب الشركة أو رفضه (لأن الـ Auth اتعمل بتسجيل ذاتي) | الشركات ومديرينها، طلبات الشركات | ⬜ | `docs/features/companies/PLAN.md` |
| 11 | `customers` | `getCustomers`، `suspendCustomer`، `reactivateCustomer` | العملاء | ⬜ | `docs/features/customers/PLAN.md` |
| 12 | `monitoring` | `getOverview`، `getAllTrips`، `getAllBookings` | نظرة عامة، كل الرحلات، كل الحجوزات | ⬜ | `docs/features/monitoring/PLAN.md` |
| 13 | `notifications` | `getNotifications`، `markNotificationRead` | الإشعارات | ⬜ | `docs/features/notifications/PLAN.md` |
| 14 | `support` | `getSupportNumber`، `updateSupportNumber` | زرار «تواصل معنا»، إعدادات المنصة | ⬜ | `docs/features/support/PLAN.md` |
| 16 | `waiting_list` | `joinWaitingList`، `getWaitingList`. **إضافة:** ترقية أول واحد في الانتظار لما مقعد يتحرّر، وإنشاء رحلات من الانتظار | قائمة الانتظار | ⬜ (اتضافت للنطاق 2026-12-21، تتناقش بعد booking) | `docs/features/waiting_list/PLAN.md` |
| بعدين | `ratings` | `rateTrip`، `getRatings` | | ⏸ قواعدها مش متحددة | `docs/features/ratings/PLAN.md` |

الـ PLAN بتاع أي فيتشر لسه ما اتناقشتش مسودة، وهتتكتب من جديد في نقاشها.

## 3. الترتيب

**ترتيب البناء (من الـ PDF):** `core`، وبعدها `auth`، وبعدها `locations`، وبعدها `trip_search`، وبعدها `seat_maps`، وبعدها `booking`. وبعدهم فيتشرز الشركة، وفي الآخر المنصة. كل فيتشر محتاجة اللي قبلها بس.

**ترتيب النقاش:** `locations` ✓، `seat_maps` ✓، `trip_search` ✓، وبعدها `booking` (شغال دلوقتي)، وبعدها `waiting_list` (اتضافت للنطاق 2026-12-21)، وبعدها الباقي بالترتيب اللي في الجدول.

**مكان `routes`:** قبل `company_trips`، لأن الرحلة هي اللي بتستخدم المسار.

**قواعد التقسيم (من الـ PDF):**
- **السائقين فيتشر لوحدها،** لأن الرحلات محتاجاهم، وبيتحققوا من تعارض المواعيد.
- **الـ Widget بتاع رسم المقاعد في `seat_maps`،** لأن العميل والشركة والمنصة بيعرضوا نفس الخريطة. أما `toggleSeat` بقواعده (4 مقاعد بالكتير) فمكانه `booking`.
- **مفيش فيتشر بتدخل جوه فيتشر تانية.** اللي محتاجه بتاخده من الـ `domain` بتاعها.

**مشكلة في الترتيب لازم نعرفها:** `trip_search` و`booking` جايين قبل `company_trips`. يعني الرحلات اللي هيدوّر عليها العميل هتبقى بيانات تجريبية في الـ Mock، لحد ما شاشات الشركة تتعمل.

## 4. قرارات اتاخدت في النقاش
| التاريخ | الفيتشر | القرار |
|---|---|---|
| 2026-12-20 | `locations` | المراكز الرسمية بس، وإنت اللي هتدّي القايمة. الـ DB بتمنع المسح، والتعديل للاسم بس. القايمة بتتحفظ على الجهاز، وتتحدث كل يوم، وتتعرض حتى لو مفيش نت. ومفيش إحداثيات خالص |
| 2026-12-20 | `company_trips`، `booking` | الرحلة ليها مسار بمحطات (كل محطة مركز عادي)، والشركة هي اللي بتبنيه بإيدها. الراكب يركب من أي محطة ويختارها وقت الحجز. والمقعد محجوز للرحلة كلها |
| 2026-12-20 | `routes` | فيتشر جديدة: الشركة تحفظ المسار وتختاره المرة الجاية |
| 2026-12-20 | `seat_maps` | المنصة بس هي اللي بتعمل الخرايط، من محرر جوه التطبيق. نوع المركبة وخريطته واحد لواحد، واسم النوع هو اسم الخريطة، وجدول `SEAT_MAPS` اتشال. المقعد المقفول بيظهر للعميل بـ X. الخريطة المستخدمة ما تتعدلش ولا تتمسح، بتتوقف بس. والشركة بتقفل مقاعد في رحلتها |
| 2026-12-20 | `booking` | المقعد بيتمسك «مستني» لحد ما الشركة ترد: لو وافقت يتحجز، ولو رفضت يتحرر. **ومفيش مهلة دلوقتي:** حالة «الشركة ما ردتش» اتأجلت |
| 2026-12-20 | `trip_search` | البحث سنتر-لـ-سنتر على محطات المسار الفعلية (مفيش قُرب جغرافي). المسار محطات مرتّبة في `TRIP_STOPS`، واتشال `origin/destination` من `TRIPS`. مدخلات: من/إلى (سنتر) + يوم، إجباريين؛ المنشورة بس تظهر، والكاملة بعلامة؛ التفاصيل بالمسار الكامل وخريطة قراية. مؤجّل: «رحلتك الجاية»، cutoff، البحث بالمحافظة |
| 2026-12-21 | `booking` | محطة ركوب ونزول على الحجز؛ `TRIP_ACTIVE_SEATS` يمنع التكرار؛ مقعد متاخد = رفض الطلب كله؛ `EXPIRED` اتلغت و`COMPLETED` مؤجّلة؛ الدفع للشركة مباشرة والتأكيد فعل الشركة؛ إلغاء المؤكد لحد الـ deadline بلا غرامة؛ 4 مقاعد/طلب و5 `PENDING` كحد بلا قيد لكل رحلة؛ الموقوف تتلغى طلباته؛ `idempotency_key` و`cancelled_by` |

## 5. تعارضات بين المستندات

| # | الموضوع | SRS v0.1 | الـ DB / الـ design / قراراتك | الحالة | الفيتشر |
|---|---|---|---|---|---|
| C1 | الشركة والمنصة بيشتغلوا فين | Web panel بـ Laravel Filament | تطبيق Flutter واحد لكل الأدوار | **مؤكد** (الـ Auth والـ PDF) | الكل |
| C2 | الأماكن | مدن، ومفيش محطات | محافظات ومراكز رسمية، والرحلة ليها مسار بمحطات | **مؤكد** 2026-12-20 | `locations`، `company_trips`، `trip_search`، `booking` |
| C3 | المركبات والخرايط | مركبات بلوحات لكل شركة | مفيش مركبات. المنصة بتعمل نوع المركبة وخريطته | **مؤكد** 2026-12-20 | `seat_maps`، `company_trips` |
| C4 | تسجيل الشركات | المنصة بس | تسجيل ذاتي وموافقة (D5)، والـ PDF فيه `addCompany` من المنصة كمان | مفتوح، في نقاش `companies` | `companies` |
| C5 | مهلة رد الشركة | الطلب بيخلص لوحده بعد المهلة | مفيش مهلة دلوقتي | **مؤكد مؤقتًا**، ونرجعله | `booking`، `company_bookings` |
| C6 | الـ Cutoff وآخر ميعاد للإلغاء | على الشركة | الـ DB والـ design: على الرحلة | مفتوح | `company_trips`، `booking` |
| C7 | حالة «مكتمل» | موجودة | مش في الـ DB، وموجودة في الـ design | مفتوح | `booking` |
| C8 | الغياب (No-show) | موجود | مش في الـ DB، وفي الـ PDF (`markNoShow`) | مفتوح | `company_bookings`، `customers` |
| C9 | مكان الركوب | ملاحظة نص على الرحلة | بقى «محطة ركوب» من المسار | مفتوح: نحتاج ملاحظة نص كمان؟ | `company_trips` |
| C10 | منع حجز المقعد مرتين | `active_seat_key` | المستني والمؤكد بس (قرارك) | التنفيذ مفتوح | `booking` |
| C11 | منع الطلب المكرر | `idempotency_key` | الـ PDF: «`submitBooking` من غير تكرار» | من المستندات | `booking` |
| C12 | السائق | جدول سائقين | صف في `USERS` بدور `DRIVER` | مفتوح | `drivers` |
| C13 | رقم واتساب الدعم | إعداد من المنصة | `PLATFORM_SETTINGS` اتشال من الـ DB، والـ PDF فيه `updateSupportNumber` | مفتوح: فين يتخزن | `support` |
| C14 | الشكاوى والدفع | الشكاوى اتشالت، والدفع Roadmap | `COMPLAINTS` في الـ DB، ومش في الـ PDF | برة الخطة. المسودات في `docs/plans-archive/` | |
| C15 | الـ Backend الحقيقي | Laravel | مفتوح | مفتوح | `core` |
| C16 | أكتر من عربية في الرحلة | — | الرحلة تحتها عربية أو أكتر (نسخ أنواع مركبات)، تمتلي بالترتيب (عربية 1 تخلص قبل 2)؛ الكاملة تودّي لقائمة الانتظار، والشركة تضيف عربية | **مؤكد** 2026-12-21 (اتنقل لجوه النطاق) | `company_trips`، `booking`، `trip_search`، `waiting_list` |

## 6. خارج النطاق دلوقتي
- الدفع، والشكاوى، والتقييمات. (قائمة الانتظار اتنقلت لجوه النطاق 2026-12-21)
- حجز جزء من الطريق: المقعد محجوز للرحلة كلها.
- تطبيق للسائق، وOTP. (أكتر من عربية في الرحلة اتنقلت لجوه النطاق 2026-12-21، C16)

## 7. متى نقول إن المشروع خلص
لما كل ايشوهات GitHub بتاعة الـ 15 فيتشر و`core` تتقفل، وكل `PLAN.md` حالته ✅.

## 8. سجل التغييرات
| التاريخ | التغيير |
|---|---|
| 2026-12-21 | قرار متقاطع C16: الرحلة بقت تحتها أكتر من عربية بترتيب ملء (كانت خارج النطاق). في `Database.md`: `TRIP_CONFIGURATIONS`→`TRIP_VEHICLES` (M بـ `position`)، والمقاعد والحجز اتربطوا بـ `trip_vehicle_id`. بيلمس `booking`/`trip_search`/`seat_maps`/`company_trips` — إيشوهات booking محتاجة مراجعة |
| 2026-12-21 | نقاش `booking` خلص: القرارات في `PLAN.md`، وتعديلات `BOOKINGS` و`TRIP_ACTIVE_SEATS` في `Database.md`، وقاعدة Pagination العامة في `GENERAL.md`. واترفعت 15 ايشوهات (#33–#47) |
| 2026-12-21 | `waiting_list` اتنقلت لجوه النطاق (كانت ⏸ خارج النطاق)، وتتناقش كفيتشر مستقلة بعد `booking`. و`EXPIRED` اتلغت من حالات الحجز (مفيش مهلة) |
| 2026-12-20 | نقاش `trip_search` خلص: القرارات اتكتبت في `PLAN.md` بتاعها، و`TRIP_STOPS` اتضاف و`origin/destination` اتشالوا من `TRIPS` في `Database.md`. واترفعت 10 ايشوهات (#23–#32) |
| 2026-12-20 | قفلنا #3 و#9 و#22 لأنها توثيق مش implementation، والقاعدة اتكتبت في قسم 1 |
| 2026-12-20 | `seat_maps` اتقفلت (14 قرار)، و`SEAT_MAP_SEATS` اتعدّل في `Database.md`، واترفعت ايشوهاتها (#12 لـ #22) |
| 2026-12-20 | الخطة بقت ماشية على تقسيم `docs/Features.pdf`: 14 فيتشر و`core`، ومعاهم `routes` وموافقة الشركات. فولدرات الـ PLAN اتغيرت أساميها لنفس أسامي الـ PDF، والمسودات اللي برة التقسيم اتنقلت لـ `docs/plans-archive/` |
| 2026-12-20 | نقاش `seat_maps` و`locations`، واترفعت ايشوهات `locations` (#1 لـ #9) |
| 2026-12-20 | اسم الملف اتغير من `M.md` لـ `plan.md` |
| 2026-12-20 | أول نسخة (20 فيتشر بتقسيمي) |
