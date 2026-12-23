/// Kitchen staff phone that can open Хоолны захиалга (same list as rest_sk).
const kitchenMealBoardPhones = {'23456789'};

String normalizeMnPhone(String? raw) {
  var digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('976') && digits.length > 8) {
    digits = digits.substring(3);
  }
  return digits;
}

bool isKitchenMealBoardPhone(String? phone) {
  final digits = normalizeMnPhone(phone);
  if (digits.isEmpty) return false;
  if (kitchenMealBoardPhones.contains(digits)) return true;
  return kitchenMealBoardPhones.any(digits.endsWith);
}
