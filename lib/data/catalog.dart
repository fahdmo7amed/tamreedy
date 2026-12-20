import 'package:flutter/material.dart';

/// خدمات التطبيق وأسعارها. مصدر واحد للحقيقة: الشاشات تقرأ من هنا.
class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.minutes,
    required this.icon,
  });

  final String id;
  final String name;
  final String description;
  final int price;
  final int minutes;
  final IconData icon;
}

const List<ServiceItem> kServices = <ServiceItem>[
  ServiceItem(
    id: 'injection',
    name: 'حقن ومحاليل',
    description: 'حقن عضل أو وريد ومحاليل بالمنزل',
    price: 150,
    minutes: 45,
    icon: Icons.vaccines_outlined,
  ),
  ServiceItem(
    id: 'dressing',
    name: 'غيار جروح',
    description: 'تنظيف الجرح وتغيير الغيار والمتابعة',
    price: 180,
    minutes: 30,
    icon: Icons.healing_outlined,
  ),
  ServiceItem(
    id: 'elderly',
    name: 'رعاية كبار السن',
    description: 'متابعة العلامات الحيوية والأدوية والنظافة',
    price: 250,
    minutes: 120,
    icon: Icons.elderly_outlined,
  ),
  ServiceItem(
    id: 'labs',
    name: 'تحاليل منزلية',
    description: 'سحب عينة الدم بالمنزل وإرسالها للمعمل',
    price: 200,
    minutes: 40,
    icon: Icons.science_outlined,
  ),
];

ServiceItem? serviceById(String id) {
  for (final ServiceItem s in kServices) {
    if (s.id == id) {
      return s;
    }
  }
  return null;
}

/// محافظات مصر (٢٧ محافظة).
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
