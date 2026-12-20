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
