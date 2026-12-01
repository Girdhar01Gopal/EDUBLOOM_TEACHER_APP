int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

/// backed by api/MasterApp/AddLeadsApp and .../ViewLeadsApp/{schoolId}.
/// Field names (incl. the createDate/createdDate duplication) match the
/// backend exactly.
class Lead {
  final int leadId;
  final int? classId;
  final String? className; // only ever comes back from the view API
  final String session;
  final String childName;
  final String parentsName;
  final String? email;
  final String? mobileNo;
  final String? contactNo;
  final DateTime? dob;
  final String? detailsEnquiry;
  final String? sourceType;
  final String? followUpby;
  final String? followUpName;
  final DateTime? dateFollowUp;
  final String? followUpAction;
  final String? followUpDetails;
  final String? status;
  final DateTime? createDate;
  final DateTime? updateDate;
  final int? action;
  final String? schoolId;
  final String? age;
  final String? leadNo;
  final DateTime? createdDate;
  final String? createBy;
  final String? updateBy;

  Lead({
    this.leadId = 0,
    this.classId,
    this.className,
    required this.session,
    required this.childName,
    required this.parentsName,
    this.email,
    this.mobileNo,
    this.contactNo,
    this.dob,
    this.detailsEnquiry,
    this.sourceType,
    this.followUpby,
    this.followUpName,
    this.dateFollowUp,
    this.followUpAction,
    this.followUpDetails,
    this.status,
    this.createDate,
    this.updateDate,
    this.action,
    this.schoolId,
    this.age,
    this.leadNo,
    this.createdDate,
    this.createBy,
    this.updateBy,
  });

  bool get isActive => action != 0;

  factory Lead.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    return Lead(
      leadId: _asInt(json['leadId']) ?? 0,
      classId: _asInt(json['classId']),
      className: json['className']?.toString() ?? json['class']?.toString(),
      session: json['session']?.toString() ?? '',
      childName: json['childName']?.toString() ?? '',
      parentsName: json['parentsName']?.toString() ?? '',
      email: json['email']?.toString(),
      mobileNo: json['mobileNo']?.toString(),
      contactNo: json['contactNo']?.toString(),
      dob: parseDate(json['dob']),
      detailsEnquiry: json['detailsEnquiry']?.toString(),
      sourceType: json['sourceType']?.toString(),
      followUpby: json['followUpby']?.toString(),
      followUpName: json['followUpName']?.toString(),
      dateFollowUp: parseDate(json['dateFollowUp']),
      followUpAction: json['followUpAction']?.toString(),
      followUpDetails: json['followUpDetails']?.toString(),
      status: json['status']?.toString(),
      createDate: parseDate(json['createDate']),
      updateDate: parseDate(json['updateDate']),
      action: _asInt(json['action']),
      schoolId: json['schoolId']?.toString(),
      age: json['age']?.toString(),
      leadNo: json['leadNo']?.toString(),
      createdDate: parseDate(json['createdDate']),
      createBy: json['createBy']?.toString(),
      updateBy: json['updateBy']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final now = DateTime.now().toUtc();
    return {
      'leadId': leadId,
      'classId': classId,
      'session': session,
      'childName': childName,
      'parentsName': parentsName,
      'email': email ?? '',
      'mobileNo': mobileNo ?? '',
      'contactNo': contactNo ?? '',
      'dob': (dob ?? now).toIso8601String(),
      'detailsEnquiry': detailsEnquiry ?? '',
      'sourceType': sourceType ?? '',
      'followUpby': followUpby ?? '',
      'followUpName': followUpName ?? '',
      'dateFollowUp': (dateFollowUp ?? now).toIso8601String(),
      'followUpAction': followUpAction ?? '',
      'followUpDetails': followUpDetails ?? '',
      'status': status ?? '',
      'createDate': (createDate ?? now).toIso8601String(),
      'updateDate': (updateDate ?? now).toIso8601String(),
      'action': (action ?? 1).toString(),
      'schoolId': schoolId,
      'age': age ?? '',
      'leadNo': leadNo ?? '',
      'createdDate': (createdDate ?? now).toIso8601String(),
      'createBy': createBy,
      'updateBy': updateBy ?? '',
    };
  }

  static List<Lead> listFromJson(dynamic decoded) {
    final list = (decoded is Map<String, dynamic>) ? decoded['listData'] : null;
    if (list is! List) return <Lead>[];
    return list.whereType<Map>().map((e) => Lead.fromJson(e.cast<String, dynamic>())).toList();
  }
}