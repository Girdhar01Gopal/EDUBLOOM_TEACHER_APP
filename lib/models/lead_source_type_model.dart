int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

/// backed by api/MasterApp/SourcetypePostApp and .../ViewSourcetypeApp/{schoolId}.
class LeadSourceType {
  final int sourceId;
  final String sourceType;
  final int? action; // 1 = active, 0 = inactive
  final String? schoolId;
  final String? createBy;
  final DateTime? createDate;
  final String? updateBy;
  final DateTime? updateDate;

  LeadSourceType({
    this.sourceId = 0,
    required this.sourceType,
    this.action,
    this.schoolId,
    this.createBy,
    this.createDate,
    this.updateBy,
    this.updateDate,
  });

  bool get isActive => action != 0;

  factory LeadSourceType.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    return LeadSourceType(
      sourceId: _asInt(json['sourceId']) ?? 0,
      sourceType: json['sourceType']?.toString() ?? '',
      action: _asInt(json['action']),
      schoolId: json['schoolId']?.toString(),
      createBy: json['createBy']?.toString(),
      createDate: parseDate(json['createDate']),
      updateBy: json['updateBy']?.toString(),
      updateDate: parseDate(json['updateDate']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sourceId': sourceId,
      'sourceType': sourceType,
      'action': (action ?? 1).toString(),
      'createBy': createBy,
      'updateBy': updateBy ?? '',
      'schoolId': schoolId,
      'createDate': (createDate ?? DateTime.now().toUtc()).toIso8601String(),
      'updateDate': (updateDate ?? DateTime.now().toUtc()).toIso8601String(),
    };
  }

  static List<LeadSourceType> listFromJson(dynamic decoded) {
    final list = (decoded is Map<String, dynamic>) ? decoded['listData'] : null;
    if (list is! List) return <LeadSourceType>[];
    return list
        .whereType<Map>()
        .map((e) => LeadSourceType.fromJson(e.cast<String, dynamic>()))
        .toList();
  }
}