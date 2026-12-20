# تمريضي — Tamreedy

تطبيق رعاية تمريضية منزلية، عربي بالكامل (RTL)، بهوية كحلي `#0b2a4e` وذهبي `#c8933a`.

المشروع Flutter كامل: الشاشات، الحسابات، الطلبات، الزيارات، التقييمات، ولوحة الإدارة.
البيانات كلها محفوظة على الجهاز (shared_preferences) ورا طبقة `AppRepository`،
فإضافة سيرفر بعدين مش هتحتاج تعديل أي شاشة.

---

## التشغيل

```bash
flutter pub get
flutter run
```

## بناء APK للإصدار

```bash
flutter build apk --release
```

الملف بيطلع في:

```
build/app/outputs/flutter-apk/app-release.apk
```

ولو عايز APK لكل معمارية على حدة (أصغر حجمًا):

```bash
flutter build apk --release --split-per-abi
```

> الإصدار الحالي بيتوقّع بمفتاح الـ debug عشان يتبني ويتجرب بسرعة.
> قبل النشر على Google Play لازم يتعمل keystore خاص بالتطبيق
> (`keytool -genkey ...`) وربطه في `android/app/build.gradle.kts`.

### نسخة iOS (اختياري)

```bash
flutter build ipa
```
محتاج Mac + Xcode.

---

## اللي جوه التطبيق

**البداية**
- سبلاش بالآية «وَمَنْ أَحْيَاهَا فَكَأَنَّمَا أَحْيَا النَّاسَ جَمِيعًا» و«سورة المائدة - الآية ٣٢».
- اختيار الدور: «أنا عميل» / «أنا ممرض»، ودخول الإدارة من رابط صغير تحت.
- تسجيل بالاسم + رقم الموبايل + كود تحقق ٤ أرقام.

**مسار العميل**
- رئيسية بالخدمات وأسعارها (حقن ومحاليل ١٥٠، غيار جروح ١٨٠، رعاية كبار السن ٢٥٠، تحاليل منزلية ٢٠٠).
- طلب زيارة في ٤ خطوات: الخدمة ← المحافظة والعنوان ← اليوم والفترة ← المراجعة والتأكيد.
- تتبّع مباشر للزيارة مع كود وصول ٤ أرقام.
- تقييم بعد الزيارة: نجوم + وسوم + ملاحظة.
- «طلباتي» و«حسابي».

**مسار الممرض**
- رئيسية فيها سويتش «متاح للعمل»، إحصاءات اليوم، والطلبات الجديدة في محافظته.
- قبول الطلب ← «أنا في الطريق» ← إدخال كود الوصول ← «خلّص الزيارة».
- الأرباح: الرصيد، حركة الزيارات، وطلب تحويل.
- التوثيق: الحساب بيفضل «مستني مراجعة» لحد ما الإدارة تقبله.

**لوحة الإدارة**
- الطلبات مع فلتر بالحالة وإجمالي قيمة الزيارات المكتملة.
- الممرضين وحالتهم وتقييمهم.
- قائمة التوثيق: قبول أو رفض.

---

## بيانات تجريبية للبداية

أول تشغيل بيعمل تلقائيًا:
- ٢٧ محافظة.
- ٥ ممرضين (منهم ٢ «مستني مراجعة» عشان قائمة التوثيق).
- زيارتين مكتملتين وتقييم، عشان شاشة الأرباح ولوحة الإدارة يبقى فيهم محتوى.

### طريقة تجربة المسار كامل على جهاز واحد

1. اختار «أنا عميل» → سجّل بأي اسم ورقم موبايل، وأي ٤ أرقام ككود.
2. اعمل طلب زيارة (اختار «غيار جروح» مثلًا = ١٨٠ ج.م) وافتح شاشة التتبّع، وسيبها مفتوحة.
3. ارجع للبداية: «حسابي» ← تسجيل خروج ← «أنا ممرض» → سجّل برقم تاني.
4. اكتب بياناتك، وبعدها من «دخول الإدارة» (تحت في شاشة اختيار الدور) اقبل توثيق حسابك.
5. ارجع للممرض، شغّل «متاح للعمل» — هتلاقي طلب العميل.
6. اقبل ← «أنا في الطريق» ← اكتب كود الوصول اللي كان ظاهر في شاشة العميل ← «خلّص الزيارة».
7. شوف «الأرباح»: الرصيد زاد ٨٥٪ من قيمة الزيارة.
8. ارجع للعميل: الزيارة بقت «خلصت» وتقدر تقيّمها.

شاشات التتبّع والرئيسية بتحدّث نفسها كل ٣-٤ ثواني، فالتغيير بيظهر من غير ما تعمل refresh.

---

## البنية

```
lib/
  main.dart                 نقطة البداية: تجهيز التخزين ثم تشغيل التطبيق
  app.dart                  MaterialApp: الثيم، عربي RTL، واتجاه الشاشة
  navigation.dart           فتح الشاشة الرئيسية حسب الدور
  theme/
    app_colors.dart         ألوان الهوية
    app_theme.dart          الثيم والخطوط
  data/
    models.dart             AppUser, NurseProfile, ServiceRequest, Visit, Rating, Governorate
    catalog.dart            الخدمات وأسعارها، المحافظات، الفترات، وسوم التقييم
    repository.dart         واجهة التخزين (AppRepository)
    local_repository.dart   التنفيذ المحلي على shared_preferences
  state/
    app_state.dart          الحالة (ChangeNotifier) + AppScope
  screens/
    splash_screen.dart
    role_choice_screen.dart
    auth/                   phone_screen.dart, code_screen.dart
    client/                 shell, home, service pick, address, time, review, tracking, rating, orders, account
    nurse/                  shell, setup, home, request, earnings, account
    admin/                  admin_screen.dart
  widgets/                  أزرار، كروت، شيب الحالة، كود الوصول، قوائم اختيار
  utils/format.dart         فلوس، تواريخ، أسماء أيام عربية
assets/fonts/               خط Cairo (Regular / SemiBold / Bold) — عربي كامل
test/app_flow_test.dart     اختبار دورة الزيارة كاملة
```

### نموذج البيانات

- `users`: `id, name, phone, role (client | nurse | admin), createdAt`
- `nurses`: `id, name, phone, governorate, specialty, years, available, verification, rating, ratingCount, balance, totalVisits`
- `requests`: `id, clientId, clientName, clientPhone, serviceId, serviceName, price, governorate, address, day, slot, status, nurseId, nurseName, arrivalCode, createdAt, updatedAt, notes`
  - `status`: `pending | accepted | onTheWay | arrived | completed | cancelled`
- `visits`: `id, requestId, nurseId, clientId, serviceName, amount, earnings, startedAt, completedAt`
- `ratings`: `id, requestId, nurseId, clientId, stars, tags, note, createdAt`
- `governorates`: `id, name, active`

الأسعار في `lib/data/catalog.dart`، ونصيب الممرض ٨٥٪ من قيمة الزيارة (في `ServiceRequest.nurseShare`).

### إضافة سيرفر بعدين

الشاشات بتتكلم مع `AppRepository` بس. عشان تربط Firebase أو API:

1. اكتب كلاس جديد بيـ`implements AppRepository` (مثلًا `FirestoreRepository`).
2. غيّر سطر واحد في `main.dart`:

```dart
final AppState state = AppState(FirestoreRepository());
```

مش محتاج تلمس أي شاشة.

---

## عن الجودة والاختبار

- `flutter analyze`: مفيش ولا ملاحظة (Flutter 3.50.3 / Dart 3.14.3).
- `flutter test`: اختبار `test/app_flow_test.dart` بيمشي الدورة كاملة (عميل يطلب → ممرض يوافق ويتوثق ويقبل ويوصل بالكود الصح ويرفض الكود الغلط ويخلّص → العميل يقيّم) وبيتأكد إن البيانات بتتحفظ بعد إعادة الفتح. **نجح.**
- **بناء الـ APK لم يكتمل هنا**: الاتنين اللي فاتوا اتأكدوا على الجهاز اللي اتكتب عليه الكود، لكن `flutter build apk --release` محتاج Android SDK + Gradle + JDK، والبناء وقف في بيئة الكتابة (الذاكرة). يعني: الكود بيتحلل وبيعدي الاختبارات، لكن لسه محتاج أول بناء حقيقي على جهاز المبرمج. توقّع تعديلات صغيرة في نسخ Gradle/JDK أو في `compileSdk` لو ظهر خطأ.

### حاجات لازم تعرفها

- **الكود مصمم على Flutter 3.5 وأحدث.** اتفحص على 3.50.3. لو المبرمج شغال على إصدار أحدث، هيظهر تحذير إن `package:flutter/material.dart` بقى قديم (البديل `package:material_ui/material_ui.dart`)، وهو متجاهَل في `analysis_options.yaml` مع تعليق بيشرح إزاي يتغير.
- **مفيش تسجيل دخول حقيقي**: الكود بيقبل أي ٤ أرقام ومفيش SMS، لأن مفيش سيرفر. ده موضّح في شاشة الكود نفسها. ربط Firebase Auth (Phone) أو أي SMS provider هو الخطوة اللي بعد كده.
- **البيانات على الجهاز**: لو مسحت التطبيق أو غيّرت الموبايل، البيانات بتروح. السيرفر هو اللي بيحل ده.
- **مفيش دفع**: الدفع كاش للممرض بعد الزيارة زي ما الشاشات بتقول. مفيش بوابة دفع مدمجة.
- **مفيش إشعارات push** ولا خدمة تحديد موقع للممرض؛ «في الطريق» حالة بيغيّرها الممرض بنفسه.
- **الأسعار والنسب وأرقام الدعم** قيم مبدئية في مكان واحد (`catalog.dart` و`nurseShare`) وسهل تغييرها.
- **قبل النشر**: مفتاح توقيع خاص، أيقونة وشاشة بداية للتطبيق، ورقم دعم حقيقي.

---

## الأسئلة الشائعة للمبرمج

**التطبيق مش بيفتح من أول مرة؟**
`flutter clean` وبعدها `flutter pub get` وبعدها `flutter run`.

**`Gradle task assembleRelease failed`؟**
غالبًا نسخة JDK. استخدم JDK 17 أو 21:

```bash
flutter config --jdk-dir /path/to/jdk-21
```

**عايز أشيل البيانات التجريبية؟**
`LocalRepository.reset()` بترجّع البيانات الأولية، ومفتاح التخزين `tamreedy.db.v1` في `shared_preferences`.
