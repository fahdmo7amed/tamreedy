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

/// خدمة في الكتالوج: الاسم والسعر دايمًا من الداتابيز.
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
