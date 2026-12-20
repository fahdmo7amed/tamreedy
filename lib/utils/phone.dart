/// تحقق من رقم موبايل مصري: 01 وبعده ٩ أرقام، أو +20 1 وبعده ٩ أرقام.
library;

/// بيرجع الرقم بصيغة 01xxxxxxxxx، أو null لو مش رقم مصري صحيح.
String? normalizeEgyptianMobile(String input) {
  String digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0020')) {
    digits = digits.substring(4);
  } else if (digits.startsWith('20') && digits.length > 10) {
    digits = digits.substring(2);
  }
  if (digits.startsWith('1') && digits.length == 10) {
    digits = '0$digits';
  }
  if (digits.length == 11 && digits.startsWith('01')) {
    return digits;
  }
  return null;
}

/// رسالة عربية واضحة، أو null لو الرقم تمام.
String? egyptianMobileError(String input) {
  if (input.trim().isEmpty) {
    return 'اكتب رقم الموبايل.';
  }
  if (normalizeEgyptianMobile(input) == null) {
    return 'رقم الموبايل لازم يبدأ بـ 01 ويكون ١١ رقم (مثال: 01012345678).';
  }
  return null;
}
