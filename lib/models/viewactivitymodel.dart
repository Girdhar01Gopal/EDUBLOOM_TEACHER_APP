class viewactivity {
  int? statusCode;
  bool? isSuccess;
  String? messages;
  List<vData>? data;
  bool? showPopup;
  dynamic popupMessage;

  viewactivity({
    this.statusCode,
    this.isSuccess,
    this.messages,
    this.data,
    this.showPopup,
    this.popupMessage,
  });

  viewactivity.fromJson(Map<String, dynamic> json) {
    statusCode = json['statusCode'];
    isSuccess = json['isSuccess'];
    messages = json['messages'];
    if (json['data'] != null) {
      data = <vData>[];
      json['data'].forEach((v) {
        data!.add(vData.fromJson(v));
      });
    }
    showPopup = json['showPopup'];
    popupMessage = json['popupMessage'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> map = <String, dynamic>{};
    map['statusCode'] = statusCode;
    map['isSuccess'] = isSuccess;
    map['messages'] = messages;
    if (data != null) {
      map['data'] = data!.map((v) => v.toJson()).toList();
    }
    map['showPopup'] = showPopup;
    map['popupMessage'] = popupMessage;
    return map;
  }
}

class vData {
  int? activityId;
  String? activity;
  String? fromTime;
  String? toTime;
  String? action;
  String? createDate;
  String? updateDate;
  String? createBy;
  String? updateBy;
  String? schoolId;
  int? studentId;
  String? studentName;
  String? startTime;
  String? endTime;
  String? session;

  // ✅ NEW fields (updated API)
  String? admissionNo;
  String? className; // JSON key: "class"
  String? sectionName; // JSON key: "section"

  vData({
    this.activityId,
    this.activity,
    this.fromTime,
    this.toTime,
    this.action,
    this.createDate,
    this.updateDate,
    this.createBy,
    this.updateBy,
    this.schoolId,
    this.studentId,
    this.studentName,
    this.startTime,
    this.endTime,
    this.session,
    this.admissionNo,
    this.className,
    this.sectionName,
  });

  vData.fromJson(Map<String, dynamic> json) {
    activityId = json['activityId'];
    activity = json['activity'];
    fromTime = json['fromTime'];
    toTime = json['toTime'];
    action = json['action'];
    createDate = json['createDate'];
    updateDate = json['updateDate'];
    createBy = json['createBy'];
    updateBy = json['updateBy'];
    schoolId = json['schoolId'];
    studentId = json['studentId'];
    studentName = json['studentName'];
    startTime = json['startTime'];
    endTime = json['endTime'];
    session = json['session'];

    // API kabhi number kabhi string bhej sakti hai, isliye toString()
    admissionNo = json['admissionNo']?.toString();
    className = json['class']?.toString();
    sectionName = json['section']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> map = <String, dynamic>{};
    map['activityId'] = activityId;
    map['activity'] = activity;
    map['fromTime'] = fromTime;
    map['toTime'] = toTime;
    map['action'] = action;
    map['createDate'] = createDate;
    map['updateDate'] = updateDate;
    map['createBy'] = createBy;
    map['updateBy'] = updateBy;
    map['schoolId'] = schoolId;
    map['studentId'] = studentId;
    map['studentName'] = studentName;
    map['startTime'] = startTime;
    map['endTime'] = endTime;
    map['session'] = session;
    map['admissionNo'] = admissionNo;
    map['class'] = className;
    map['section'] = sectionName;
    return map;
  }
}