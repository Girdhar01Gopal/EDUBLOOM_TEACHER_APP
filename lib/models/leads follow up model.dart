int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

/// backed by api/MasterApp/FollowUpPostApp and .../ViewFollowUpbyApp/{schoolId}.
class LeadFollowUpBy {
  final int followUpId;
  final String followUpby;
  final int? action; // 1 = active, 0 = inactive
  final String? schoolId;
  final String? createBy;
  final DateTime? createDate;
  final String? updateBy;
  final DateTime? updateDate;

  LeadFollowUpBy({
    this.followUpId = 0,
    required this.followUpby,
    this.action,
    this.schoolId,
    this.createBy,
    this.createDate,
    this.updateBy,
    this.updateDate,
  });

  bool get isActive => action != 0;

  factory LeadFollowUpBy.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    return LeadFollowUpBy(
      followUpId: _asInt(json['followUpId']) ?? 0,
      followUpby: json['followUpby']?.toString() ?? '',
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
      'followUpId': followUpId,
      'followUpby': followUpby,
      'action': (action ?? 1).toString(),
      'createDate': (createDate ?? DateTime.now().toUtc()).toIso8601String(),
      'updateDate': (updateDate ?? DateTime.now().toUtc()).toIso8601String(),
      'createBy': createBy,
      'updateBy': updateBy ?? '',
      'schoolId': schoolId,
    };
  }

  static List<LeadFollowUpBy> listFromJson(dynamic decoded) {
    final list = (decoded is Map<String, dynamic>) ? decoded['listData'] : null;
    if (list is! List) return <LeadFollowUpBy>[];
    return list
        .whereType<Map>()
        .map((e) => LeadFollowUpBy.fromJson(e.cast<String, dynamic>()))
        .toList();
  }
}