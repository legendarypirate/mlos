class EmployeeSalaryComponent {
  const EmployeeSalaryComponent({
    required this.typeLabel,
    required this.salaryType,
    required this.salary,
    required this.grossPay,
    required this.absentDeduction,
    required this.ndsh,
    required this.hhoat,
    required this.shop,
    required this.deduction,
    required this.netPay,
    required this.advanceSalary,
    required this.remainingSalary,
  });

  final String typeLabel;
  final String salaryType;
  final double salary;
  final double grossPay;
  final double absentDeduction;
  final double ndsh;
  final double hhoat;
  final double shop;
  final double deduction;
  final double netPay;
  final double advanceSalary;
  final double remainingSalary;

  factory EmployeeSalaryComponent.fromJson(Map<String, dynamic> json) {
    return EmployeeSalaryComponent(
      typeLabel: json['typeLabel']?.toString() ?? '',
      salaryType: json['salaryType']?.toString() ?? '',
      salary: _asDouble(json['salary']),
      grossPay: _asDouble(json['grossPay']),
      absentDeduction: _asDouble(json['absentDeduction']),
      ndsh: _asDouble(json['ndsh']),
      hhoat: _asDouble(json['hhoat']),
      shop: _asDouble(json['shop']),
      deduction: _asDouble(json['deduction']),
      netPay: _asDouble(json['netPay']),
      advanceSalary: _asDouble(json['advanceSalary']),
      remainingSalary: _asDouble(json['remainingSalary']),
    );
  }

  bool get withoutNdsh => salaryType == 'without_ndsh';
}

class EmployeeSalaryDetail {
  const EmployeeSalaryDetail({
    required this.month,
    required this.payoutMode,
    required this.payoutLabel,
    required this.payoutAmount,
    required this.firstName,
    required this.lastName,
    required this.departmentName,
    required this.expectedDays,
    required this.billableDays,
    required this.overtimeDays,
    required this.absentDays,
    required this.note,
    required this.primary,
    required this.netPay,
    required this.advanceTotal,
    required this.remainingTotal,
    this.other,
  });

  final String month;
  final String payoutMode;
  final String payoutLabel;
  final double payoutAmount;
  final String firstName;
  final String lastName;
  final String? departmentName;
  final double expectedDays;
  final double billableDays;
  final double overtimeDays;
  final double absentDays;
  final String note;
  final EmployeeSalaryComponent primary;
  final EmployeeSalaryComponent? other;
  final double netPay;
  final double advanceTotal;
  final double remainingTotal;

  factory EmployeeSalaryDetail.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] is Map
        ? Map<String, dynamic>.from(json['employee'] as Map)
        : <String, dynamic>{};
    final hours = json['hours'] is Map
        ? Map<String, dynamic>.from(json['hours'] as Map)
        : <String, dynamic>{};
    final totals = json['totals'] is Map
        ? Map<String, dynamic>.from(json['totals'] as Map)
        : <String, dynamic>{};
    final primaryJson = json['primary'] is Map
        ? Map<String, dynamic>.from(json['primary'] as Map)
        : <String, dynamic>{};
    final otherRaw = json['other'];

    return EmployeeSalaryDetail(
      month: json['month']?.toString() ?? '',
      payoutMode: json['payoutMode']?.toString() ?? 'remaining',
      payoutLabel: json['payoutLabel']?.toString() ?? 'Сүүл цалин',
      payoutAmount: _asDouble(json['payoutAmount']),
      firstName: employee['firstName']?.toString() ?? '',
      lastName: employee['lastName']?.toString() ?? '',
      departmentName: employee['departmentName']?.toString(),
      expectedDays: _asDouble(hours['expectedDays']),
      billableDays: _asDouble(hours['billableDays']),
      overtimeDays: _asDouble(hours['overtimeDays']),
      absentDays: _asDouble(hours['absentDays']),
      note: json['note']?.toString() ?? '',
      primary: EmployeeSalaryComponent.fromJson(primaryJson),
      other: otherRaw is Map
          ? EmployeeSalaryComponent.fromJson(Map<String, dynamic>.from(otherRaw))
          : null,
      netPay: _asDouble(totals['netPay']),
      advanceTotal: _asDouble(totals['advanceTotal']),
      remainingTotal: _asDouble(totals['remainingTotal']),
    );
  }

  bool get isAdvance => payoutMode == 'advance';
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String salaryMonthKey(DateTime month) {
  final y = month.year.toString();
  final m = month.month.toString().padLeft(2, '0');
  return '$y-$m';
}

String salaryMonthTitle(DateTime month) {
  return '${month.year} оны ${month.month}-р сар';
}
