/// يشيل المسافات والشرطات: "0100 123-4567" ← "01001234567"
String normalizePhone(String input) => input.replaceAll(RegExp(r'[\s-]'), '');

/// أرقام بس (ممكن تبدأ بـ +)، من 8 لـ 15 رقم
bool isValidPhone(String input) =>
    RegExp(r'^\+?[0-9]{8,15}$').hasMatch(normalizePhone(input));