import 'dart:convert';

import 'package:skyradio/services/api_client.dart';

import 'peer_review_models.dart';

/// Mobile peer-review API — keeps HTTP out of widgets.
class PeerReviewRepository {
  const PeerReviewRepository();

  static const _peersPath = '/api/v1/peer-reviews/mobile/peers';
  static const _mePath = '/api/v1/peer-reviews/mobile/me';
  static const _createPath = '/api/v1/peer-reviews/mobile';

  Future<({List<PeerEmployee> peers, String? error})> fetchPeers() async {
    try {
      final response = await ApiClient.get(_peersPath);
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        final data = json['data'];
        final list = data is List ? data : const <dynamic>[];
        final peers = list
            .whereType<Map>()
            .map((e) => PeerEmployee.fromJson(Map<String, dynamic>.from(e)))
            .where((p) => p.id.isNotEmpty)
            .toList();
        return (peers: peers, error: null);
      }
      return (
        peers: <PeerEmployee>[],
        error: json['message']?.toString() ?? 'Жагсаалт ачаалж чадсангүй',
      );
    } catch (e) {
      return (peers: <PeerEmployee>[], error: 'Сүлжээний алдаа: $e');
    }
  }

  Future<PeerReviewMine> fetchMine() async {
    try {
      final response = await ApiClient.get(_mePath);
      if (response.statusCode != 200) {
        return const PeerReviewMine(given: [], received: []);
      }
      final json = jsonDecode(response.body);
      if (json['success'] != true || json['data'] is! Map) {
        return const PeerReviewMine(given: [], received: []);
      }
      final data = Map<String, dynamic>.from(json['data'] as Map);
      final given = _mapReviews(data['given']);
      final received = _mapReviews(data['received']);
      return PeerReviewMine(given: given, received: received);
    } catch (_) {
      return const PeerReviewMine(given: [], received: []);
    }
  }

  Future<PeerReviewSubmitResult> createReview({
    required String revieweeEmployeeId,
    required int score,
    required String comment,
  }) async {
    try {
      final response = await ApiClient.post(
        _createPath,
        body: {
          'reviewee_employee_id': revieweeEmployeeId,
          'score': score,
          'comment': comment,
        },
      );
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        return const PeerReviewSubmitResult(
          status: PeerReviewSubmitStatus.success,
        );
      }
      if (response.statusCode == 409) {
        return PeerReviewSubmitResult(
          status: PeerReviewSubmitStatus.conflict,
          message: json['message']?.toString() ??
              'Энэ ажилтанд өнөөдөр аль хэдийн үнэлгээ өгсөн',
        );
      }
      return PeerReviewSubmitResult(
        status: PeerReviewSubmitStatus.failure,
        message: json['message']?.toString() ?? 'Илгээхэд алдаа гарлаа',
      );
    } catch (e) {
      return PeerReviewSubmitResult(
        status: PeerReviewSubmitStatus.failure,
        message: 'Алдаа: $e',
      );
    }
  }

  Future<PeerReviewSubmitResult> reply({
    required String reviewId,
    required String reply,
  }) async {
    try {
      final response = await ApiClient.post(
        '$_createPath/$reviewId/reply',
        body: {'reply': reply},
      );
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        return const PeerReviewSubmitResult(
          status: PeerReviewSubmitStatus.success,
        );
      }
      return PeerReviewSubmitResult(
        status: PeerReviewSubmitStatus.failure,
        message: json['message']?.toString() ?? 'Илгээхэд алдаа гарлаа',
      );
    } catch (e) {
      return PeerReviewSubmitResult(
        status: PeerReviewSubmitStatus.failure,
        message: 'Алдаа: $e',
      );
    }
  }

  List<PeerReviewItem> _mapReviews(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => PeerReviewItem.fromJson(Map<String, dynamic>.from(e)))
        .where((r) => r.id.isNotEmpty)
        .toList();
  }
}
