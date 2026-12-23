import 'dart:convert';

import 'package:skyradio/services/api_client.dart';

import 'personal_notes_models.dart';

class PersonalNotesRepository {
  const PersonalNotesRepository();

  /// Mobile wrapper around the shared `notes` table (same as web `/api/v1/notes`).
  static const _mePath = '/api/v1/notes/mobile/me';
  static const _createPath = '/api/v1/notes/mobile';

  Future<List<PersonalNoteItem>> fetchMine() async {
    try {
      final response = await ApiClient.get(_mePath);
      if (response.statusCode != 200) return const [];
      final json = jsonDecode(response.body);
      if (json['success'] != true) return const [];
      final data = json['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((e) => PersonalNoteItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<PersonalNoteSubmitResult> create(PersonalNoteCreatePayload payload) async {
    try {
      final response = await ApiClient.post(
        _createPath,
        body: payload.toJson(),
      );
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        return PersonalNoteSubmitResult(
          ok: true,
          message: json['message']?.toString() ?? 'Хадгаллаа',
        );
      }
      return PersonalNoteSubmitResult(
        ok: false,
        message: json['message']?.toString() ?? 'Хадгалахад алдаа гарлаа',
      );
    } catch (e) {
      return PersonalNoteSubmitResult(ok: false, message: 'Алдаа: $e');
    }
  }

  Future<PersonalNoteSubmitResult> delete(String id) async {
    try {
      final response = await ApiClient.delete('$_createPath/$id');
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        return const PersonalNoteSubmitResult(ok: true, message: 'Устгалаа');
      }
      return PersonalNoteSubmitResult(
        ok: false,
        message: json['message']?.toString() ?? 'Устгахад алдаа гарлаа',
      );
    } catch (e) {
      return PersonalNoteSubmitResult(ok: false, message: 'Алдаа: $e');
    }
  }
}
