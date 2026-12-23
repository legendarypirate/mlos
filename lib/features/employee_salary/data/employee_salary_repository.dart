import 'dart:convert';

import 'package:skyradio/services/api_client.dart';

import 'employee_salary_models.dart';

class EmployeeSalaryRepository {
  const EmployeeSalaryRepository();

  static const _path = '/api/v1/salary/mobile/me';

  Future<EmployeeSalaryDetail> fetch({
    required String month,
    required String payoutMode,
  }) async {
    final response = await ApiClient.get(
      '$_path?month=${Uri.encodeQueryComponent(month)}&payoutMode=$payoutMode',
    );
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Цалин уншихад алдаа гарлаа');
    }
    if (decoded['success'] != true) {
      throw Exception(
        decoded['message']?.toString() ?? 'Цалин уншихад алдаа гарлаа',
      );
    }
    final payload = unwrapApiPayload(decoded);
    return EmployeeSalaryDetail.fromJson(payload);
  }
}
