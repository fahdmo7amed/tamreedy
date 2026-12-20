import 'package:flutter/material.dart';

/// نموذج الخدمة في الواجهة. مفيش أي خدمة أو سعر مكتوب في الكود:
/// كل حاجة بتيجي من جدول services في قاعدة البيانات.
class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.minutes,
    required this.icon,
    this.category = 'تمريض',
  });

  final String id;
  final String name;
  final String description;
  final int price;
  final int minutes;
  final IconData icon;
  final String category;
}

/// أيقونة الخدمة حسب قسمها (مفيش قوايم أسماء ولا أسعار في التطبيق).
IconData iconForSection(String section) => switch (section) {
      'lab' => Icons.science_outlined,
      'elderly' => Icons.elderly_outlined,
      _ => Icons.medical_services_outlined,
    };

/// وصف قصير حسب القسم.
String descriptionForSection(String section) => switch (section) {
      'lab' => 'تحليل معملي في البيت',
      'elderly' => 'رعاية كبار السن في البيت',
      _ => 'خدمة تمريض منزلي',
    };

/// تحويل صف من جدول services لخدمة في الواجهة (السعر دايمًا من الداتابيز).
ServiceItem serviceItemFromRow(Map<String, dynamic> row) {
  final String section = serviceSection(row);
  return ServiceItem(
    id: (row['id'] ?? '').toString(),
    name: (row['name'] ?? '').toString(),
    description: descriptionForSection(section),
    price: ((row['price'] as num?) ?? 0).round(),
    minutes: 0,
    icon: iconForSection(section),
    category: (row['category'] ?? 'خدمات').toString(),
  );
}

/// نوع الخدمة: nursing أو lab.
String serviceKind(Map<String, dynamic> row) =>
    (row['kind'] ?? 'nursing').toString();

/// قسم الخدمة: nursing_general / lab / elderly.
String serviceSection(Map<String, dynamic> row) {
  final String? section = row['section']?.toString();
  if (section != null && section.isNotEmpty) {
    return section;
  }
  if ((row['kind'] ?? '').toString() == 'lab') {
    return 'lab';
  }
  return 'nursing_general';
}

const List<String> kGovernorates = <String>[
  'القاهرة',
  'الجيزة',
  'القليوبية',
  'الإسكندرية',
  'الدقهلية',
  'الشرقية',
  'الغربية',
  'المنوفية',
  'البحيرة',
  'كفر الشيخ',
  'دمياط',
  'بورسعيد',
  'الإسماعيلية',
  'السويس',
  'شمال سيناء',
  'جنوب سيناء',
  'بني سويف',
  'الفيوم',
  'المنيا',
  'أسيوط',
  'سوهاج',
  'قنا',
  'الأقصر',
  'أسوان',
  'البحر الأحمر',
  'الوادي الجديد',
  'مطروح',
];

/// مركز تقريبي لكل محافظة: بيستخدم كبداية لخريطة تحديد الموقع لما إذن
/// الموقع مرفوض. المريض بيقدر يحرّك الخريطة ويحط الدبوس في أي مكان.
const Map<String, List<double>> kGovernorateCentres = <String, List<double>>{
  'القاهرة': <double>[30.0444, 31.2357],
  'الجيزة': <double>[30.0131, 31.2089],
  'القليوبية': <double>[30.4644, 31.1848],
  'الإسكندرية': <double>[31.2001, 29.9187],
  'الدقهلية': <double>[31.0409, 31.3785],
  'الشرقية': <double>[30.5877, 31.5020],
  'الغربية': <double>[30.8754, 31.0335],
  'المنوفية': <double>[30.5972, 30.9876],
  'البحيرة': <double>[30.8481, 30.3436],
  'كفر الشيخ': <double>[31.1107, 30.9388],
  'دمياط': <double>[31.4165, 31.8133],
  'بورسعيد': <double>[31.2653, 32.3019],
  'الإسماعيلية': <double>[30.5965, 32.2715],
  'السويس': <double>[29.9668, 32.5498],
  'شمال سيناء': <double>[31.1316, 33.7984],
  'جنوب سيناء': <double>[28.2420, 33.6222],
  'بني سويف': <double>[29.0661, 31.0994],
  'الفيوم': <double>[29.3084, 30.8428],
  'المنيا': <double>[28.1099, 30.7503],
  'أسيوط': <double>[27.1809, 31.1837],
  'سوهاج': <double>[26.5591, 31.6957],
  'قنا': <double>[26.1551, 32.7160],
  'الأقصر': <double>[25.6872, 32.6396],
  'أسوان': <double>[24.0889, 32.8998],
  'البحر الأحمر': <double>[27.2579, 33.8116],
  'الوادي الجديد': <double>[25.4514, 30.5464],
  'مطروح': <double>[31.3543, 27.2373],
};

/// فترات الزيارة المتاحة في اليوم.
const List<String> kTimeSlots = <String>[
  '9 - 11 ص',
  '11 - 1 م',
  '1 - 3 م',
  '3 - 5 م',
  '5 - 7 م',
  '7 - 9 م',
];

const List<String> kSpecialties = <String>[
  'تمريض عام',
  'حقن ومحاليل',
  'غيار جروح',
  'رعاية كبار السن',
  'تحاليل وعينات',
];

/// التقييم بالنجوم: الوسوم الجاهزة.
const List<String> kRatingTags = <String>[
  'وصل في الميعاد',
  'شغل نظيف',
  'تعامل محترم',
  'شرح كل حاجة',
  'هطلب تاني',
];

/// المراكز والأقسام تحت كل محافظة.
const Map<String, List<String>> kMarkazByGovernorate = <String, List<String>>{
  'الجيزة': <String>['أبو النمرس', 'أطفيح', 'أوسيم', 'البدرشين', 'الصف', 'العياط', 'كرداسة', 'منشأة القناطر'],
  'القليوبية': <String>['الخانكة', 'القناطر الخيرية', 'بنها', 'شبين القناطر', 'طوخ', 'قليوب', 'كفر شكر'],
  'الإسكندرية': <String>['الإسكندرية'],
  'البحيرة': <String>['أبو المطامير', 'أبو حمص', 'إدكو', 'إيتاي البارود', 'الدلنجات', 'الرحمانية', 'المحمودية', 'بدر', 'حوش عيسى', 'دمنهور', 'رشيد', 'شبراخيت', 'كفر الدوار', 'كوم حمادة', 'وادي النطرون'],
  'دمياط': <String>['الزرقا', 'دمياط', 'فارسكور', 'كفر البطيخ', 'كفر سعد'],
  'الدقهلية': <String>['أجا', 'الجمالية', 'السنبلاوين', 'المطرية', 'المنزلة', 'المنصورة', 'بلقاس', 'بني عبيد', 'تمي الأمديد', 'دكرنس', 'شربين', 'طلخا', 'محلة دمنة', 'منية النصر', 'ميت سلسيل', 'ميت غمر', 'نبروه'],
  'كفر الشيخ': <String>['الحامول', 'الرياض', 'بلطيم', 'بيلا', 'دسوق', 'سيدي سالم', 'فوه', 'قلين', 'كفر الشيخ', 'مطوبس'],
  'الغربية': <String>['السنطة', 'المحلة الكبرى', 'بسيون', 'زفتى', 'سمنود', 'طنطا', 'قطور', 'كفر الزيات'],
  'المنوفية': <String>['أشمون', 'الباجور', 'الشهداء', 'بركة السبع', 'تلا', 'شبين الكوم', 'قويسنا', 'منوف'],
  'الشرقية': <String>['أبو حماد', 'أبو كبير', 'أولاد صقر', 'الإبراهيمية', 'الحسينية', 'الزقازيق', 'بلبيس', 'ديرب نجم', 'صان الحجر', 'فاقوس', 'كفر صقر', 'مركز', 'مشتول السوق', 'منشأة أبو عمر', 'منيا القمح', 'ههيا'],
  'الإسماعيلية': <String>['أبو صوير المحطة', 'الإسماعيلية', 'التل الكبير', 'القصاصين الجديدة', 'القنطرة شرق', 'القنطرة غرب', 'غير مُبيّن', 'فايد'],
  'بني سويف': <String>['إهناسيا', 'الفشن', 'الواسطى', 'ببا', 'بني سويف', 'سمسطا', 'ناصر'],
  'الفيوم': <String>['إبشواي', 'إطسا', 'الشواشنة', 'الفيوم', 'سنهور القبلية', 'سنورس', 'طامية', 'غير مُبيّن', 'يوسف الصديق'],
  'المنيا': <String>['أبو قرقاص', 'العدوة', 'المنيا', 'بني مزار', 'دير مواس', 'سمالوط', 'مطاي', 'مغاغة', 'ملوي'],
  'أسيوط': <String>['أبنوب', 'أبو تيج', 'أسيوط', 'البداري', 'الغنايم', 'الفتح', 'القوصية', 'ديروط', 'ساحل سليم', 'صدفا', 'قرية الناصرية', 'منفلوط'],
  'الوادي الجديد': <String>['الداخلة', 'الفرافرة', 'باريس', 'بلاط', 'موط'],
  'سوهاج': <String>['أخميم', 'البلينا', 'العسيرات', 'المراغة', 'المنشأة', 'جرجا', 'جزيرة شندويل', 'جهينة', 'جهينة الغربية', 'دار السلام', 'ساقلته', 'سوهاج', 'طما', 'طهطا', 'غير مُبيّن', 'قرية أولاد حمزة'],
  'قنا': <String>['أبو تشت', 'الوقف', 'دشنا', 'فرشوط', 'قفط', 'قنا', 'قوص', 'نجع حمادي', 'نقادة'],
  'الأقصر': <String>['أرمنت', 'إسنا', 'البياضية', 'الزينية', 'الطود', 'القرنة'],
  'أسوان': <String>['أسوان', 'إدفو', 'دراو', 'كوم أمبو', 'نصر النوبة'],
  'القاهرة': <String>['15 مايو', 'أول السلام', 'أول مدينة نصر', 'الأميرية', 'البساتين', 'التبين', 'الجمالية', 'الخليفة', 'الدرب الأحمر', 'الزاوية الحمراء', 'الزمالك', 'الزيتون', 'الساحل', 'السيدة زينب', 'الشرابية', 'الشروق', 'الظاهر', 'القاهرة الجديدة', 'المرج', 'المطرية', 'المعادي', 'المعصرة', 'المقطم', 'الموسكي', 'النزهة', 'الوايلي', 'باب الشعرية', 'بدر', 'بولاق', 'ثان السلام', 'ثان مدينة نصر', 'حدائق القبة', 'حلوان', 'دار السلام', 'روض الفرج', 'شبرا', 'طره', 'عابدين', 'عين شمس', 'قصر النيل', 'مركز', 'مصر الجديدة', 'مصر القديمة', 'منشأة ناصر'],
  'بورسعيد': <String>['أول الجنوب', 'الزهور', 'الشرق', 'الضواحي', 'العرب', 'المناخ', 'المناصرة الغرب', 'بورسعيد', 'بورفؤاد', 'ثان الجنوب', 'شرق التفريعة', 'مركز'],
  'السويس': <String>['السويس'],
  'مطروح': <String>['الحمام', 'السلوم', 'الضبعة', 'العلمين', 'النجيلة', 'سيدي براني', 'سيوة', 'غير مُبيّن', 'مارينا العلمين السياحية', 'مرسى مطروح', 'مركز'],
  'شمال سيناء': <String>['الحسنة', 'الشيخ زويد', 'العريش', 'بئر العبد', 'رفح', 'مركز', 'نخل'],
  'جنوب سيناء': <String>['أبو رديس', 'أبو زنيمة', 'الطور', 'دهب', 'رأس سدر', 'سانت كاترين', 'شرم الشيخ', 'طابا', 'غير مُبيّن', 'مركز', 'نويبع'],
  'البحر الأحمر': <String>['الشلاتين', 'الغردقة', 'القصير', 'حلايب', 'رأس غارب', 'سفاجا', 'مرسى علم', 'مركز'],
};

/// تحاليل معملية: الأسعار صفر لحد ما المشرف يسعرها.
const List<ServiceItem> kLabTests = <ServiceItem>[
  // صورة دم وكيمياء
  ServiceItem(id: 'lab-cbc', name: 'صورة دم كاملة (CBC)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-fbs', name: 'سكر صائم (FBS)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-rbs', name: 'سكر عشوائي (RBS)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-hba1c', name: 'سكر تراكمي (HbA1c)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-lft', name: 'وظائف كبد (LFT)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-kft', name: 'وظائف كلى (KFT)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-lipid', name: 'دهون كاملة (Lipid profile)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-iron', name: 'حديد (Serum iron)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-ferritin', name: 'فيريتين (Ferritin)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-vitd', name: 'فيتامين د (Vit D)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-vitb12', name: 'فيتامين ب١٢ (B12)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-uric', name: 'حمض يوريك (Uric acid)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-ca', name: 'كالسيوم (Calcium)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-na-k', name: 'صوديوم وبوتاسيوم (Na/K)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-crp', name: 'بروتين سي التفاعلي (CRP)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  ServiceItem(id: 'lab-esr', name: 'سرعة ترسيب (ESR)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'صورة دم وكيمياء'),
  // هرمونات
  ServiceItem(id: 'lab-tsh', name: 'هرمون الغدة الدرقية (TSH)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-t3', name: 'ثلاثي يودوثيرونين (T3)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-t4', name: 'ثيروكسين (T4)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-hcg', name: 'هرمون الحمل (HCG)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-lh', name: 'هرمون LH', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-fsh', name: 'هرمون FSH', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-prolactin', name: 'برولاكتين (Prolactin)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-testosterone', name: 'تستوستيرون (Testosterone)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  ServiceItem(id: 'lab-cortisol', name: 'كورتيزول (Cortisol)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'هرمونات'),
  // مناعة وأجسام مضادة
  ServiceItem(id: 'lab-ana', name: 'أجسام مضادة للنواة (ANA)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'مناعة وأجسام مضادة'),
  ServiceItem(id: 'lab-rf', name: 'عامل الروماتويد (RF)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'مناعة وأجسام مضادة'),
  ServiceItem(id: 'lab-hbsag', name: 'فيروس بي (HBsAg)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'مناعة وأجسام مضادة'),
  ServiceItem(id: 'lab-hcv', name: 'فيروس سي (HCV Ab)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'مناعة وأجسام مضادة'),
  // أورام
  ServiceItem(id: 'lab-afp', name: 'دلالة أورام كبد (AFP)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'دلالات أورام'),
  ServiceItem(id: 'lab-cea', name: 'دلالة أورام قولون (CEA)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'دلالات أورام'),
  ServiceItem(id: 'lab-ca125', name: 'دلالة أورام مبيض (CA 125)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'دلالات أورام'),
  ServiceItem(id: 'lab-psa', name: 'دلالة أورام بروستاتا (PSA)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'دلالات أورام'),
  // بول وبراز
  ServiceItem(id: 'lab-urine', name: 'تحليل بول كامل', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'بول وبراز'),
  ServiceItem(id: 'lab-stool', name: 'تحليل براز', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'بول وبراز'),
  // ميكروبيولوجي
  ServiceItem(id: 'lab-urine-culture', name: 'مزرعة بول', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'ميكروبيولوجي ومزارع'),
  ServiceItem(id: 'lab-swab', name: 'مزرعة مسحة', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'ميكروبيولوجي ومزارع'),
  // أنسجة
  ServiceItem(id: 'lab-biopsy', name: 'فحص أنسجة (Biopsy)', description: 'تحليل معملي', price: 0, minutes: 0, icon: Icons.science_outlined, category: 'أنسجة'),
];

/// كل الخدمات اللي المريض بيختار منها.
List<ServiceItem> get kAllServices => <ServiceItem>[...kServices, ...kLabTests];

/// تحويل صف من جدول services لخدمة في الواجهة (السعر دايمًا من الداتابيز).
ServiceItem serviceItemFromRow(Map<String, dynamic> row) {
  final String name = (row['name'] ?? '').toString();
  final ServiceItem? local = kAllServices
      .where((ServiceItem s) => s.name == name)
      .cast<ServiceItem?>()
      .firstWhere((ServiceItem? s) => true, orElse: () => null);
  return ServiceItem(
    id: (row['id'] ?? name).toString(),
    name: name,
    description: local?.description ?? 'خدمة',
    price: ((row['price'] as num?) ?? 0).round(),
    minutes: local?.minutes ?? 0,
    icon: local?.icon ?? Icons.medical_services_outlined,
    category: (row['category'] ?? local?.category ?? 'خدمات').toString(),
  );
}

/// نوع الخدمة: nursing أو lab.
String serviceKind(Map<String, dynamic> row) =>
    (row['kind'] ?? 'nursing').toString();
