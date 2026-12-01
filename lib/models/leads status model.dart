int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

/// backed by api/MasterApp/statusPostApp and .../ViewStatusApp/{schoolId}.
class LeadStatus {
  final int lstatusId;
  final String status;
  final int? action; // 1 = active, 0 = inactive
  final String? schoolId;
  final String? createBy;
  final DateTime? createDate;
  final String? updateBy;
  final DateTime? updateDate;

  LeadStatus({
    this.lstatusId = 0,
    required this.status,
    this.action,
    this.schoolId,
    this.createBy,
    this.createDate,
    this.updateBy,
    this.updateDate,
  });

  bool get isActive => action != 0;

  factory LeadStatus.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    return LeadStatus(
      lstatusId: _asInt(json['lstatusId']) ?? 0,
      status: json['status']?.toString() ?? '',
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
      'lstatusId': lstatusId,
      'status': status,
      'action': (action ?? 1).toString(),
      'createDate': (createDate ?? DateTime.now().toUtc()).toIso8601String(),
      'updateDate': (updateDate ?? DateTime.now().toUtc()).toIso8601String(),
      'createBy': createBy,
      'updateBy': updateBy ?? '',
      'schoolId': schoolId,
    };
  }

  static List<LeadStatus> listFromJson(dynamic decoded) {
    final list = (decoded is Map<String, dynamic>) ? decoded['listData'] : null;
    if (list is! List) return <LeadStatus>[];
    return list
        .whereType<Map>()
        .map((e) => LeadStatus.fromJson(e.cast<String, dynamic>()))
        .toList();
  }
}