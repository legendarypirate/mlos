import 'package:flutter/material.dart';

/// Vehicle inspection / handover domain models (Excel-style акт).

enum CheckStatus { pending, ok, defect, na }

enum HandoverKind { startShift, swap, returnYard }

enum HandoverInvolvement { given, received }

extension HandoverInvolvementX on HandoverInvolvement {
  String get labelMn {
    switch (this) {
      case HandoverInvolvement.given:
        return 'Хүлээлгэж өгсөн';
      case HandoverInvolvement.received:
        return 'Хүлээж авсан';
    }
  }

  String get chipMn {
    switch (this) {
      case HandoverInvolvement.given:
        return 'Өгсөн';
      case HandoverInvolvement.received:
        return 'Авсан';
    }
  }
}

/// Groups categories in the checklist UI (vehicle / чиргүүл 1 / чиргүүл 2).
enum ChecklistSection { vehicle, trailer1, trailer2, common }

extension ChecklistSectionX on ChecklistSection {
  String get labelMn {
    switch (this) {
      case ChecklistSection.vehicle:
        return 'Автомашин';
      case ChecklistSection.trailer1:
        return 'Чиргүүл 1';
      case ChecklistSection.trailer2:
        return 'Чиргүүл 2';
      case ChecklistSection.common:
        return 'Ерөнхий';
    }
  }

  IconData get icon {
    switch (this) {
      case ChecklistSection.vehicle:
        return Icons.local_shipping_rounded;
      case ChecklistSection.trailer1:
      case ChecklistSection.trailer2:
        return Icons.rv_hookup_rounded;
      case ChecklistSection.common:
        return Icons.checklist_rounded;
    }
  }
}

extension HandoverKindX on HandoverKind {
  String get labelMn {
    switch (this) {
      case HandoverKind.startShift:
        return 'Ээлж эхлэх';
      case HandoverKind.swap:
        return 'Жолооч солих';
      case HandoverKind.returnYard:
        return 'Буцах / парк';
    }
  }

  IconData get icon {
    switch (this) {
      case HandoverKind.startShift:
        return Icons.play_circle_outline_rounded;
      case HandoverKind.swap:
        return Icons.swap_horiz_rounded;
      case HandoverKind.returnYard:
        return Icons.warehouse_outlined;
    }
  }
}

class ChecklistItemDef {
  final String id;
  final String title;
  final String? hint;
  final String? referenceImageUrl;
  final String? referenceComment;

  const ChecklistItemDef({
    required this.id,
    required this.title,
    this.hint,
    this.referenceImageUrl,
    this.referenceComment,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'hint': hint,
    'referenceImageUrl': referenceImageUrl,
    'referenceComment': referenceComment,
  };

  factory ChecklistItemDef.fromJson(Map<String, dynamic> j) => ChecklistItemDef(
    id: j['id']?.toString() ?? '',
    title: j['title']?.toString() ?? '',
    hint: j['hint']?.toString(),
    referenceImageUrl: j['referenceImageUrl']?.toString(),
    referenceComment: j['referenceComment']?.toString(),
  );
}

class ChecklistCategoryDef {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final ChecklistSection section;
  final List<ChecklistItemDef> items;

  const ChecklistCategoryDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.section = ChecklistSection.vehicle,
    required this.items,
  });
}

class ItemResult {
  CheckStatus status;
  String note;
  String imageUrl;

  ItemResult({
    this.status = CheckStatus.pending,
    this.note = '',
    this.imageUrl = '',
  });

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'note': note,
    'imageUrl': imageUrl,
  };

  factory ItemResult.fromJson(Map<String, dynamic> j) => ItemResult(
    status: CheckStatus.values.firstWhere(
      (e) => e.name == j['status'],
      orElse: () => CheckStatus.pending,
    ),
    note: j['note']?.toString() ?? '',
    imageUrl: j['imageUrl']?.toString() ?? '',
  );
}

class InspectionSession {
  final String id;
  HandoverKind kind;
  String tractorEquipmentId;
  String tractorPlate;
  String tractorMake;
  String tractorModel;
  String chassisNumber;
  String odometerKm;
  String manufactureYear;
  String companyName;
  String trailer1Plate;
  String trailer1Customs;
  String trailer1Chassis;
  String trailer1Year;
  String trailer2Plate;
  String trailer2Customs;
  String trailer2Chassis;
  String trailer2Year;
  String route;
  String driverId;
  String driverName;
  String driverPhone;
  String receiverId;
  String receiverName;
  String receiverPhone;
  String mechanicName;
  String managerName;
  double fuelPercent;
  DateTime startedAt;
  DateTime? completedAt;
  Map<String, ItemResult> results;
  List<String> hiddenItemIds;
  Map<String, List<ChecklistItemDef>> customItemsByCategory;
  Map<String, String> checklistReferenceImages;
  Map<String, String> checklistReferenceComments;
  String generalNote;
  /// Setup-screen «Тайлбар» — synced to backend `equipment_handovers.comment`.
  String comment;
  /// One Cloudinary video per handover (not per checklist section).
  String videoUrl;
  /// Whether this user gave or received the equipment (history list).
  HandoverInvolvement involvement;

  InspectionSession({
    required this.id,
    this.kind = HandoverKind.startShift,
    this.tractorEquipmentId = '',
    this.tractorPlate = '',
    this.tractorMake = '',
    this.tractorModel = '',
    this.chassisNumber = '',
    this.odometerKm = '',
    this.manufactureYear = '',
    this.companyName = '',
    this.trailer1Plate = '',
    this.trailer1Customs = '',
    this.trailer1Chassis = '',
    this.trailer1Year = '',
    this.trailer2Plate = '',
    this.trailer2Customs = '',
    this.trailer2Chassis = '',
    this.trailer2Year = '',
    this.route = '',
    this.driverId = '',
    this.driverName = '',
    this.driverPhone = '',
    this.receiverId = '',
    this.receiverName = '',
    this.receiverPhone = '',
    this.mechanicName = '',
    this.managerName = '',
    this.fuelPercent = 50,
    DateTime? startedAt,
    this.completedAt,
    Map<String, ItemResult>? results,
    List<String>? hiddenItemIds,
    Map<String, List<ChecklistItemDef>>? customItemsByCategory,
    Map<String, String>? checklistReferenceImages,
    Map<String, String>? checklistReferenceComments,
    this.generalNote = '',
    this.comment = '',
    this.videoUrl = '',
    this.involvement = HandoverInvolvement.given,
  }) : startedAt = startedAt ?? DateTime.now(),
       results = results ?? {},
       hiddenItemIds = hiddenItemIds ?? [],
       customItemsByCategory = customItemsByCategory ?? {},
       checklistReferenceImages = checklistReferenceImages ?? {},
       checklistReferenceComments = checklistReferenceComments ?? {};

  bool get isComplete => completedAt != null;

  String get makeModelLabel {
    final parts = [tractorMake, tractorModel]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    return parts.join(' ');
  }

  String get trailersLabel {
    final plates = [trailer1Plate, trailer2Plate]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    return plates.join(' · ');
  }

  ItemResult resultFor(String itemId) =>
      results.putIfAbsent(itemId, () => ItemResult());

  bool isItemHidden(String itemId) => hiddenItemIds.contains(itemId);

  void hideItem(String itemId) {
    if (!hiddenItemIds.contains(itemId)) {
      hiddenItemIds.add(itemId);
    }
  }

  void addCustomItem(String categoryId, ChecklistItemDef item) {
    final items = customItemsByCategory.putIfAbsent(categoryId, () => []);
    items.add(item);
  }

  List<ChecklistItemDef> visibleItems(ChecklistCategoryDef cat) {
    final defaults = cat.items.where((item) => !isItemHidden(item.id));
    final custom = (customItemsByCategory[cat.id] ?? const []).where(
      (item) => !isItemHidden(item.id),
    );
    return [...defaults, ...custom];
  }

  int answeredCount(List<ChecklistCategoryDef> cats) {
    var n = 0;
    for (final c in cats) {
      for (final i in visibleItems(c)) {
        if (resultFor(i.id).status != CheckStatus.pending) n++;
      }
    }
    return n;
  }

  int totalCount(List<ChecklistCategoryDef> cats) =>
      cats.fold(0, (s, c) => s + visibleItems(c).length);

  int defectCount(List<ChecklistCategoryDef> cats) {
    var n = 0;
    for (final c in cats) {
      for (final i in visibleItems(c)) {
        if (resultFor(i.id).status == CheckStatus.defect) n++;
      }
    }
    return n;
  }

  int categoryAnswered(ChecklistCategoryDef cat) {
    var n = 0;
    for (final i in visibleItems(cat)) {
      if (resultFor(i.id).status != CheckStatus.pending) n++;
    }
    return n;
  }

  int categoryDefects(ChecklistCategoryDef cat) {
    var n = 0;
    for (final i in visibleItems(cat)) {
      if (resultFor(i.id).status == CheckStatus.defect) n++;
    }
    return n;
  }

  bool categoryDone(ChecklistCategoryDef cat) =>
      visibleItems(cat).isNotEmpty &&
      categoryAnswered(cat) >= visibleItems(cat).length;

  double progress(List<ChecklistCategoryDef> cats) {
    final t = totalCount(cats);
    if (t == 0) return 0;
    return answeredCount(cats) / t;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'tractorEquipmentId': tractorEquipmentId,
    'tractorPlate': tractorPlate,
    'tractorMake': tractorMake,
    'tractorModel': tractorModel,
    'chassisNumber': chassisNumber,
    'odometerKm': odometerKm,
    'manufactureYear': manufactureYear,
    'companyName': companyName,
    'trailer1Plate': trailer1Plate,
    'trailer1Customs': trailer1Customs,
    'trailer1Chassis': trailer1Chassis,
    'trailer1Year': trailer1Year,
    'trailer2Plate': trailer2Plate,
    'trailer2Customs': trailer2Customs,
    'trailer2Chassis': trailer2Chassis,
    'trailer2Year': trailer2Year,
    // legacy alias
    'trailerPlate': trailer1Plate,
    'route': route,
    'driverId': driverId,
    'driverName': driverName,
    'driverPhone': driverPhone,
    'receiverId': receiverId,
    'receiverName': receiverName,
    'receiverPhone': receiverPhone,
    'mechanicName': mechanicName,
    'managerName': managerName,
    'fuelPercent': fuelPercent,
    'startedAt': startedAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'generalNote': generalNote,
    'comment': comment,
    'videoUrl': videoUrl,
    'involvement': involvement.name,
    'hiddenItemIds': hiddenItemIds,
    'customItemsByCategory': customItemsByCategory.map(
      (k, v) => MapEntry(k, v.map((item) => item.toJson()).toList()),
    ),
    'checklistReferenceImages': checklistReferenceImages,
    'checklistReferenceComments': checklistReferenceComments,
    'results': results.map((k, v) => MapEntry(k, v.toJson())),
  };

  factory InspectionSession.fromJson(Map<String, dynamic> j) {
    final raw = j['results'] as Map<String, dynamic>? ?? {};
    final rawHidden = j['hiddenItemIds'] as List<dynamic>? ?? const [];
    final rawCustom =
        j['customItemsByCategory'] as Map<String, dynamic>? ?? const {};
    final rawReferenceImages =
        j['checklistReferenceImages'] as Map<String, dynamic>? ?? const {};
    final rawReferenceComments =
        j['checklistReferenceComments'] as Map<String, dynamic>? ?? const {};
    final legacyTrailer = j['trailerPlate']?.toString() ?? '';
    final t1 = j['trailer1Plate']?.toString() ?? '';
    return InspectionSession(
      id: j['id']?.toString() ?? '',
      kind: HandoverKind.values.firstWhere(
        (e) => e.name == j['kind'],
        orElse: () => HandoverKind.startShift,
      ),
      tractorEquipmentId: j['tractorEquipmentId']?.toString() ?? '',
      tractorPlate: j['tractorPlate']?.toString() ?? '',
      tractorMake: j['tractorMake']?.toString() ?? '',
      tractorModel: j['tractorModel']?.toString() ?? '',
      chassisNumber: j['chassisNumber']?.toString() ?? '',
      odometerKm: j['odometerKm']?.toString() ?? '',
      manufactureYear: j['manufactureYear']?.toString() ?? '',
      companyName: j['companyName']?.toString() ?? '',
      trailer1Plate: t1.isNotEmpty ? t1 : legacyTrailer,
      trailer1Customs: j['trailer1Customs']?.toString() ?? '',
      trailer1Chassis: j['trailer1Chassis']?.toString() ?? '',
      trailer1Year: j['trailer1Year']?.toString() ?? '',
      trailer2Plate: j['trailer2Plate']?.toString() ?? '',
      trailer2Customs: j['trailer2Customs']?.toString() ?? '',
      trailer2Chassis: j['trailer2Chassis']?.toString() ?? '',
      trailer2Year: j['trailer2Year']?.toString() ?? '',
      route: j['route']?.toString() ?? '',
      driverId: j['driverId']?.toString() ?? '',
      driverName: j['driverName']?.toString() ?? '',
      driverPhone: j['driverPhone']?.toString() ?? '',
      receiverId: j['receiverId']?.toString() ?? '',
      receiverName: j['receiverName']?.toString() ?? '',
      receiverPhone: j['receiverPhone']?.toString() ?? '',
      mechanicName: j['mechanicName']?.toString() ?? '',
      managerName: j['managerName']?.toString() ?? '',
      fuelPercent: (j['fuelPercent'] as num?)?.toDouble() ?? 50,
      startedAt:
          DateTime.tryParse(j['startedAt']?.toString() ?? '') ?? DateTime.now(),
      completedAt:
          j['completedAt'] != null
              ? DateTime.tryParse(j['completedAt'].toString())
              : null,
      generalNote: j['generalNote']?.toString() ?? '',
      comment: j['comment']?.toString() ?? '',
      videoUrl: j['videoUrl']?.toString() ?? '',
      involvement: HandoverInvolvement.values.firstWhere(
        (e) => e.name == j['involvement'],
        orElse: () => HandoverInvolvement.given,
      ),
      hiddenItemIds: rawHidden.map((e) => e.toString()).toList(),
      customItemsByCategory: rawCustom.map(
        (k, v) => MapEntry(
          k,
          ((v as List<dynamic>?) ?? const [])
              .map(
                (item) => ChecklistItemDef.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList(),
        ),
      ),
      checklistReferenceImages: rawReferenceImages.map(
        (k, v) => MapEntry(k, v.toString()),
      ),
      checklistReferenceComments: rawReferenceComments.map(
        (k, v) => MapEntry(k, v.toString()),
      ),
      results: raw.map(
        (k, v) => MapEntry(
          k,
          ItemResult.fromJson(Map<String, dynamic>.from(v as Map)),
        ),
      ),
    );
  }
}
