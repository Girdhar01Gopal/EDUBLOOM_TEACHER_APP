class SchoolDetailsModel {
  final int id;
  final String? principalUserName;
  final String? principalPassword;
  final String? adminUserName;
  final String? adminPassword;
  final String? accountantUserName;
  final String? accountantPassword;
  final String? schoolName;
  final String? affiliationNumber;
  final String? udiseNumber;
  final String? schoolNumber;
  final String? principalName;
  final String? principalMobNo;
  final String? adminOfficerName;
  final String? adminOfficerMobNo;
  final String? accountantName;
  final String? accountantMobNo;
  final String? phoneNumber1;
  final String? phoneNumber2;
  final String? mobileNumber;
  final String? schoolEmailID;
  final String? principalEmailID;
  final String? accountsDepartmentEmailID;
  final String? schoolAddress;
  final String? uploadLogo1;
  final String? uploadLogo2;
  final String? schoolId;
  final String? createBy;
  final String? action;
  final String? schoolQRCode; // data:image/png;base64,....
  final DateTime? createDate;

  const SchoolDetailsModel({
    this.id = 0,
    this.principalUserName,
    this.principalPassword,
    this.adminUserName,
    this.adminPassword,
    this.accountantUserName,
    this.accountantPassword,
    this.schoolName,
    this.affiliationNumber,
    this.udiseNumber,
    this.schoolNumber,
    this.principalName,
    this.principalMobNo,
    this.adminOfficerName,
    this.adminOfficerMobNo,
    this.accountantName,
    this.accountantMobNo,
    this.phoneNumber1,
    this.phoneNumber2,
    this.mobileNumber,
    this.schoolEmailID,
    this.principalEmailID,
    this.accountsDepartmentEmailID,
    this.schoolAddress,
    this.uploadLogo1,
    this.uploadLogo2,
    this.schoolId,
    this.createBy,
    this.action,
    this.schoolQRCode,
    this.createDate,
  });

  static String? _s(dynamic v) => v?.toString();

  factory SchoolDetailsModel.fromJson(Map<String, dynamic> json) {
    return SchoolDetailsModel(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      principalUserName: _s(json['principalUserName']),
      principalPassword: _s(json['principalPassword']),
      adminUserName: _s(json['adminUserName']),
      adminPassword: _s(json['adminPassword']),
      accountantUserName: _s(json['accountantUserName']),
      accountantPassword: _s(json['accountantPassword']),
      schoolName: _s(json['schoolName']),
      affiliationNumber: _s(json['affiliationNumber']),
      udiseNumber: _s(json['udiseNumber']),
      schoolNumber: _s(json['schoolNumber']),
      principalName: _s(json['principalName']),
      principalMobNo: _s(json['principalMobNo']),
      adminOfficerName: _s(json['adminOfficerName']),
      adminOfficerMobNo: _s(json['adminOfficerMobNo']),
      accountantName: _s(json['accountantName']),
      accountantMobNo: _s(json['accountantMobNo']),
      phoneNumber1: _s(json['phoneNumber1']),
      phoneNumber2: _s(json['phoneNumber2']),
      mobileNumber: _s(json['mobileNumber']),
      schoolEmailID: _s(json['schoolEmailID']),
      principalEmailID: _s(json['principalEmailID']),
      accountsDepartmentEmailID: _s(json['accountsDepartmentEmailID']),
      schoolAddress: _s(json['schoolAddress']),
      uploadLogo1: _s(json['uploadLogo1']),
      uploadLogo2: _s(json['uploadLogo2']),
      schoolId: _s(json['schoolId']),
      createBy: _s(json['createBy']),
      action: _s(json['action']),
      schoolQRCode: _s(json['schoolQRCode']),
      createDate: json['createDate'] == null
          ? null
          : DateTime.tryParse(json['createDate'].toString()),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'principalUserName': principalUserName,
    'principalPassword': principalPassword,
    'adminUserName': adminUserName,
    'adminPassword': adminPassword,
    'accountantUserName': accountantUserName,
    'accountantPassword': accountantPassword,
    'schoolName': schoolName,
    'affiliationNumber': affiliationNumber,
    'udiseNumber': udiseNumber,
    'schoolNumber': schoolNumber,
    'principalName': principalName,
    'principalMobNo': principalMobNo,
    'adminOfficerName': adminOfficerName,
    'adminOfficerMobNo': adminOfficerMobNo,
    'accountantName': accountantName,
    'accountantMobNo': accountantMobNo,
    'phoneNumber1': phoneNumber1,
    'phoneNumber2': phoneNumber2,
    'mobileNumber': mobileNumber,
    'schoolEmailID': schoolEmailID,
    'principalEmailID': principalEmailID,
    'accountsDepartmentEmailID': accountsDepartmentEmailID,
    'schoolAddress': schoolAddress,
    'uploadLogo1': uploadLogo1,
    'uploadLogo2': uploadLogo2,
    'schoolId': schoolId,
    'createBy': createBy,
    'action': action,
    'schoolQRCode': schoolQRCode,
    'createDate': createDate?.toIso8601String(),
  };
}