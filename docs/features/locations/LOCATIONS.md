# Feature: Locations

القواعد العامة في `docs/GENERAL.md`. هنا اللي يخص المحافظات والمراكز بس.

**الحالة:** الكود اتكتب يوم 2026-12-20 في `app/` و`mock_server/`، ومعاه اختبارات ناجحة (19 في التطبيق، و5 في الـ Mock، وواحد live على الـ Mock وPrism). الـ picker لسه مش متركب في أي شاشة.

## 1. الهدف
المستخدم يختار مكان: المحافظة الأول، وبعدها يظهر له مراكز المحافظة دي بس. الشاشات اللي هتستخدمه (البحث عن رحلة، وإنشاء رحلة، وفروع الشركة) بتبعت للـ Backend الـ `id` بتاع المركز.

## 2. المتطلبات
### مؤكد (2026-12-20)
| # | المتطلب |
|---|---|
| L1 | الاختيار على خطوتين: المحافظة، ثم مراكزها هي بس |
| L2 | البيانات بتيجي من الـ Backend، والتطبيق بيعرض اللي راجع منه وبس |
| L3 | مفيش إضافة ولا تعديل ولا حذف من التطبيق. البيانات بتتحط وتتعدل في قاعدة البيانات مباشرة، فمفيش شاشات إدارة |
| L4 | الاسم بعمودين في الجدول: عربي وإنجليزي (`*_name_ar` و`*_name_en`) |
| L5 | الـ API بيرجع اسم واحد بلغة الـ `Accept-Language`، والـ `id` بيرجع دايمًا |
| L6 | `GET /governorates` بيرجع كل محافظة وجواها مراكزها، فالشاشة مش محتاجة طلب تاني بعد اختيار المحافظة |
| L7 | الـ Mock فيه بيانات تجريبية بنفس شكل الجداول، مش القايمة الرسمية كاملة |
| L8 | الـ picker يتعمل Widget متختبر بس، ويتركب في الشاشات لما فيتشراتها تتعمل |

### مفتوح
- القايمة الرسمية الكاملة (27 محافظة ومراكزها) للـ Backend الحقيقي. المصدر المقترح: الجهاز المركزي للتعبئة العامة والإحصاء.
- «المركز» معناه إيه بالظبط في التقسيم الإداري (مركز، أو قسم، أو مدينة)؟ ده بيحدد القايمة الرسمية.
- Cache: كل picker بيحمّل القايمة من الأول. لو بقى فيه أكتر من شاشة بتستخدمه، نفكر نحفظها في الذاكرة.

## 3. خطوات المستخدم
| الخطوة | النجاح | الفشل |
|---|---|---|
| فتح الـ picker | Loading، وبعدين حقل المحافظة، وحقل المركز مقفول | رسالة (مفيش نت أو مشكلة في الخادم) وزرار «حاول تاني» |
| مفيش محافظات خالص | رسالة «مفيش محافظات لسه» | |
| اختيار محافظة | حقل المركز يتفتح بمراكزها هي بس، وأي مركز اتختار قبل كده يتمسح | |
| محافظة من غير مراكز | حقل المركز فاضي ومكتوب تحته «مفيش مراكز في المحافظة دي لسه» | |
| اختيار مركز | الاختيار يتحفظ في `LocationsLoaded` | |
| لغة الجهاز اتغيرت | القايمة تتحمل تاني باللغة الجديدة، والاختيار يبدأ من الأول | |

## 4. المعمارية
```text
features/locations/
  domain/
    governorate.dart              Governorate وLocationCenter (مش Center عشان ده Widget في Flutter)
    locations_failure.dart        LocationsOffline وLocationsServerError
    locations_repository.dart     getGovernorates(languageCode)
    get_governorates.dart         Use case
  data/
    locations_json.dart           من الـ JSON للـ Entities
    locations_repository_impl.dart  GET /governorates ومعاه Accept-Language
  presentation/
    cubits/locations_cubit.dart   Initial، Loading، Failed، Empty، Loaded(governorate?, center?)
    widgets/location_picker.dart  الحقلين، والتحميل، والفاضي، والخطأ
```
- **اللغة** بتيجي من `Localizations.localeOf(context)` جوه الـ picker، وبتتبعت للـ Cubit كـ String. الـ Cubit عمره ما بياخد `BuildContext`.
- **401 و403** بيتعاملوا في الـ Interceptor زي أي طلب: بيجدد التوكن أو بينهي الجلسة. الـ Repository بيشوفها `LocationsServerError`.
- **`selectCenter`** بيرفض أي مركز مش من المحافظة المختارة، عشان الـ State تفضل صح.

**الاستخدام في شاشة:**
```dart
BlocProvider(
  create: (_) => LocationsCubit(GetGovernorates(repository)),
  child: const LocationPicker(),
)
// الاختيار: context.read<LocationsCubit>().state as LocationsLoaded
```
لما أول شاشة تستخدمه، `LocationsRepository` يتعمل في `main.dart` ويتوزع بـ `RepositoryProvider` زي الـ Auth.

## 5. البيانات
| الجدول | الأعمدة |
|---|---|
| `GOVERNORATES` | `governorate_id`، `governorate_name_ar` UNIQUE، `governorate_name_en` UNIQUE |
| `CENTERS` | `center_id`، `governorate_id` FK، `center_name_ar`، `center_name_en`، و`UNIQUE(governorate_id, name)` لكل لغة |

في الـ Mock: الجداول `governorates` و`centers` في `db.json`. لو `db.json` قديم من قبل الفيتشر دي، الـ Mock بيضيفهم لوحده وهو بيفتح.

## 6. الـ API
`GET /governorates` 🔒، والتفاصيل في `docs/API.md` و`api/openapi.json`.

## 7. الأمان
- الطلب محتاج توكن، بس البيانات مش سرية. ده عشان كل الـ API محمي بنفس الطريقة.
- مفيش طريقة تغيّر البيانات من الـ API خالص، فمفيش صلاحيات نراجعها.

## 8. سجل القرارات
| التاريخ | القرار |
|---|---|
| 2026-12-20 | المراكز جوه كل محافظة في `GET /governorates`، ومفيش `getCenters` |
| 2026-12-20 | عمودين للاسم، والـ API بيرجع اسم واحد حسب `Accept-Language` |
| 2026-12-20 | اتلغت addGovernorate وupdateGovernorate وaddCenter وupdateCenter وشاشات الإدارة. التعديل من قاعدة البيانات بس |
| 2026-12-20 | الـ picker Widget بس، ومش متركب في شاشة لحد ما فيتشر البحث أو الرحلات تتعمل |
