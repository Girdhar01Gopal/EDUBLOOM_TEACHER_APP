import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart' hide Route;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:excel/excel.dart' as xl; // 🆕 Excel file padhne ke liye
import 'package:archive/archive.dart'; // 🆕 xlsx (zip) ki styles theek karne ke liye
import '../models/pre school student teach stu filter api model.dart';
import '../models/session_model.dart' as session_model;
import '../infrastructures/routes/page_constants.dart';
import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../infrastructures/utils/utils.dart';
import '../models/route_model_points.dart';
import '../models/routeno.dart';
import '../models/sectionmodel.dart';
import '../models/student_model.dart';
import '../res/app_url.dart';
import '../utils/app_snackbar.dart';

class StudentController extends GetxController {
  var sessionList = <session_model.sListDdata>[].obs;
  var selectedSession = Rx<session_model.sListDdata?>(null);

  var routes = <RouteData>[].obs;
  var stoppages = <RoutePoint>[].obs;
  var stoppageList = <String>[].obs;

  var classes = <ClassItem>[].obs;
  var selectedClass = Rx<ClassItem?>(null);

  var address = ''.obs;
  var addDaycareStudent = ''.obs;
  var stoppage = ''.obs;
  var rollNo = ''.obs;
  var actionStatus = ''.obs;

  var studentId = ''.obs;
  var studentName = ''.obs;
  var aAdharNo = ''.obs;
  var gender = ''.obs;
  var dateOfBirth = ''.obs;
  TextEditingController dob = TextEditingController();
  var bloodGroup = ''.obs;
  var religion = ''.obs;
  var email = ''.obs;
  var studentClass = ''.obs;
  var section = ''.obs;
  var phone = ''.obs;
  var guardianPhone = ''.obs;
  var admissionDate = ''.obs;
  var admissionNo = ''.obs;
  var fatherOccupation = ''.obs;
  var fatherName = ''.obs;
  var motherName = ''.obs;
  var session = ''.obs;
  var password = ''.obs;
  var createDate = ''.obs;
  var whatsappNo = ''.obs;
  var emergencyNo = ''.obs;

  var sectionList = <ListDatta>[].obs;
  var selectedSection = Rxn<ListDatta>();

  final formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();

  var fileImage = Rx<File?>(null);
  var fatherPic = Rx<File?>(null);
  var motherPic = Rx<File?>(null);
  var guardianImage = Rx<File?>(null);

  // 🆕 Aadhaar photos (Student, Father, Mother)
  var studentAadharPic = Rx<File?>(null);
  var fatherAadharPic = Rx<File?>(null);
  var motherAadharPic = Rx<File?>(null);

  // 🆕 API field names (backend se match hone chahiye)
  static const String studentAadharField = 'SAadhar';
  static const String fatherAadharField = 'FAadharPic';
  static const String motherAadharField = 'MAadharPic';

  // 🆕 Upload folders (get / view me baad me use honge)
  static const String studentAadharUrl =
      'https://playschool.edubloom.in/Upload/SAadhar/Images/';
  static const String fatherAadharUrl =
      'https://playschool.edubloom.in/Upload/FAadharPic/Images/';
  static const String motherAadharUrl =
      'https://playschool.edubloom.in/Upload/MAadharPic/Images/';

  var token = "";
  var schoolId = "";

  var isClassEnabled = true.obs;
  var isSectionEnabled = true.obs;

  final ImagePicker picker = ImagePicker();

  var transportUser = ''.obs;
  var routeNo = ''.obs;

  // Observables
  var listData = <StudentData>[].obs;
  var filteredData = <StudentData>[].obs;
  var isLoading = false.obs;
  var isSubmitting = false.obs;
  final isStoppageLoading = false.obs;

  // 🆕 Students Import (Excel)
  // Server par rakhi hui format file (pehle yahi try hoti hai)
  static const String importFormatUrl =
      'https://playschool.edubloom.in/Upload/StuImportformat/StudentImportFormat.xlsx';
  // Server se na mile (no internet etc.) to app ke andar wali file (pubspec assets me hai)
  static const String importFormatAsset = 'assets/StudentImportFormat.xlsx';

  // ✅ Import / Export APIs
  static const String importApiPath = 'api/StudentApp/StudentImport';
  static const String exportApiPath = 'api/StudentApp/ExportClassStudentsExcel';

  // 🆕 Export All / Daycare students (GET: /{schoolId}/{session})
  static const String exportAllApiPath = 'api/StudentApp/ExportStudentsExcel';
  static const String exportDaycareApiPath =
      'api/StudentApp/ExportDaycareStudentsExcel';

  var importFile = Rx<File?>(null);
  var importFileName = ''.obs;
  var isImporting = false.obs;
  var isDownloadingFormat = false.obs;

  // 🆕 Import ke time Excel me mili galtiyan (row-wise) — screen par dikhti hain
  var importErrors = <String>[].obs;

  // 🆕 Export (Class + Section ke students ki Excel)
  var exportClass = Rx<ClassItem?>(null);
  var exportSection = Rxn<ListDatta>();
  var isExporting = false.obs;
  var isExportingAll = false.obs;
  var isExportingDaycare = false.obs;

  // 🆕 Role / Teacher-type detection (class & section dropdown ke liye) — Attendance jaisa
  var isStaffLogin = false.obs; // true => "schoolstaff" role
  var isClassTeacherLogin = false.obs; // true agar ClassTeacher API se data mile

  // 🆕 Class Teacher filter (jo classes teacher ko assigned hain)
  var classTeacherList = <ClassTeacherFilterData>[].obs;
  var allowedClassNames = <String>[].obs;

  // 🆕 Section filter (jo sections teacher ko assigned hain) — GetSectionTeacher se hi milta hai
  var allowedSectionNames = <String>[].obs;


  @override
  void onInit() async {
    schoolId = await PrefManager().readValue(key: PrefConst.schollId);
    session.value = await PrefManager().readValue(key: PrefConst.session);

    // 🆕 Staff vs Teacher role check — PrefConst.RName == "schoolstaff"
    final role = ((await PrefManager().readValue(key: PrefConst.RName)) ?? "")
        .toString()
        .trim()
        .toLowerCase();
    isStaffLogin.value = role == "schoolstaff";
    print("👤 Role read: '$role' | isStaffLogin: ${isStaffLogin.value}");

    await fetchSessions();

    if (!isStaffLogin.value) {
      await fetchClassTeacherFilter(); // 🆕 teacher ke allowed classes le lo
    }

    await fetchClasses();
    await fetchSections();
    await fetchVStudents();          // fir students filter honge
    await fetchRoutes();
    super.onInit();
  }

  void toggleClassSelection(bool value) {
    isClassEnabled(value);
    if (!value) selectedClass.value = null;
  }

  void toggleSectionSelection(bool value) {
    isSectionEnabled(value);
    if (!value) selectedSection.value = null;
  }

  // 🆕 Logged-in teacher ke assigned classes fetch karo
  Future<void> fetchClassTeacherFilter() async {
    try {
      isLoading(true);

      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/ClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId ?? '')}',
      );

      final response = await http.get(
        url,
        headers: {
          'accept': '*/*',
          'Content-Type': 'application/json',
        },
      );

      print('ClassTeacher status: ${response.statusCode}');
      print('ClassTeacher body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final model = ClassTeacherFilterModel.fromJson(jsonResponse);

        classTeacherList.value = model.data ?? [];

        allowedClassNames.value = classTeacherList
            .map((e) => (e.className ?? '').trim().toLowerCase())
            .where((s) => s.isNotEmpty)
            .toList();

        // 🆕 Agar ClassTeacher API se class data mila, to matlab ye class teacher hai
        isClassTeacherLogin.value = classTeacherList.isNotEmpty;
      } else {
        AppSnackbar.apiError('ClassTeacher API failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  Future<void> fetchVStudents() async {
    try {
      isLoading(true);

      final url = Uri.parse(
        '${AppUrl.base_url}api/StudentApp/GetAllStudentAsynsApp',
      );

      final body = {
        "schoolId": schoolId,
        "currentSession": session.value,
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final students = StudentModel.fromJson(jsonResponse);
        final allStudents = students.data ?? [];

        // 🆕 Staff => complete students dikhao (no filter)
        // 🆕 Teacher (class-teacher / normal) => sirf assigned class AND section ke students
        if (isStaffLogin.value) {
          listData.value = allStudents;
          filteredData.value = allStudents;
        } else {
          final filtered = allStudents.where((s) {
            final cName = (s.className ?? '').trim().toLowerCase();
            final sName = (s.sectionName ?? '').trim().toLowerCase();

            final classMatch = allowedClassNames.contains(cName);
            final sectionMatch = allowedSectionNames.contains(sName);

            return classMatch && sectionMatch;
          }).toList();

          listData.value = filtered;
          filteredData.value = filtered;
        }
      } else {
        AppSnackbar.apiError('GetAllStudentAsynsApp failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  void filterStudents(String query) {
    if (query.isEmpty) {
      filteredData.value = listData;
    } else {
      final q = query.toLowerCase();
      filteredData.value = listData.where((s) {
        return (s.studentName?.toLowerCase().contains(q) ?? false) ||
            (s.registrationNo?.toLowerCase().contains(q) ?? false) ||
            (s.phone?.toLowerCase().contains(q) ?? false) ||
            (s.className?.toLowerCase().contains(q) ?? false);
      }).toList();
    }
  }

  Future<void> fetchRoutes() async {
    try {
      isLoading(true);

      final url = Uri.parse(
          '${AppUrl.base_url}api/StudentApp/GetRouteApp/$schoolId');

      final response = await http.get(
        url,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final routeResponse = RouteResponse.fromJson(jsonResponse);
        routes.value = routeResponse.data;
      } else {
        AppSnackbar.apiError('GetRouteApp failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  Future<void> pickImage(ImageSource source, Rx<File?> imageVariable) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      imageVariable.value = File(pickedFile.path);
    }
  }

  /// Route picked in a dropdown: remember it, clear the old stoppage and
  /// load this route's stoppages.
  void selectRoute(RouteData r) {
    if (routeNo.value == r.routeNo.toString()) return;
    routeNo.value = r.routeNo.toString();
    stoppage.value = '';
    stoppageList.clear();
    fetchPickupPoints(r.routeNo);
  }

  /// Fills the transport fields from a saved student (edit dialog).
  void loadTransportFrom(StudentData s) {
    final t = (s.transportUser ?? '').trim().toLowerCase();
    transportUser.value = t == 'yes' ? 'Yes' : (t == 'no' ? 'No' : '');
    final route = (s.routeNo ?? '').toString().trim();
    routeNo.value = route == '0' ? '' : route;
    final point = (s.pickupPoint ?? '').trim();
    stoppage.value =
    point.toLowerCase() == 'no stoppages available' ? '' : point;
    stoppageList.clear();
    final r = int.tryParse(routeNo.value);
    if (r != null) fetchPickupPoints(r);
  }

  /// Null when OK, otherwise what is missing in the transport section.
  String? transportError() {
    if (transportUser.value.trim().toLowerCase() != 'yes') return null;
    if (routeNo.value.trim().isEmpty) return "Please select the Route No.";
    if (stoppageList.isNotEmpty && stoppage.value.trim().isEmpty) {
      return "Please select the Stoppage";
    }
    return null;
  }

  /// TransportUser / RouteNo / PickupPoint for the update request.
  void _putTransportFields(http.MultipartRequest request) {
    final isUser = transportUser.value.trim().toLowerCase() == 'yes';
    request.fields['TransportUser'] = transportUser.value.trim();
    if (isUser) {
      request.fields['RouteNo'] = routeNo.value.trim();
      request.fields['PickupPoint'] = stoppage.value.trim();
    } else {
      request.fields.remove('RouteNo');
      request.fields.remove('PickupPoint');
    }
  }

  Future<void> fetchPickupPoints(int routeNo) async {
    try {
      isStoppageLoading(true);

      final url = Uri.parse(
        'https://playschool.edubloom.in/api/StudentApp/GetPikPointApp/$schoolId/$routeNo',
      );

      final response = await http.get(
        url,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        AppSnackbar.apiError('GetPikPointApp failed: ${response.body}',
            statusCode: response.statusCode);
        return;
      }

      final jsonResponse = json.decode(response.body);
      final routePointResponse = RoutePoint.fromJson(jsonResponse);

      final points = (routePointResponse.data ?? [])
          .map((e) => (e.pickupPoint ?? '').trim())
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();

      // Ignore a late answer for a route that is no longer selected.
      if (this.routeNo.value != routeNo.toString()) return;

      // Empty list => UI shows "No stoppages for this route".
      stoppageList.assignAll(points);
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isStoppageLoading(false);
    }
  }

  Future<void> registerStudent() async {
    if (isSubmitting.value) return; // ✅ already submitting, ignore extra taps
    isSubmitting.value = true;
    try {
      final uri = Uri.parse("${AppUrl.base_url}api/StudentApp/PostStudentApp");
      final request = http.MultipartRequest('POST', uri);

      request.headers['Authorization'] = 'Bearer $token';

      request.fields['StudentName'] = studentName.value;
      request.fields['FatherName'] = fatherName.value;
      request.fields['MotherName'] = motherName.value;
      request.fields['AdmissionNo'] = admissionNo.value.trim();
      request.fields['Gender'] = gender.value;
      request.fields['DateOfBirth'] = dob.text;
      request.fields['BloodGroup'] = bloodGroup.value;
      request.fields['Religion'] = religion.value;
      request.fields['Phone'] = phone.value;
      request.fields['GuardianPhone'] = guardianPhone.value;
      request.fields['WhatsAppNo'] = whatsappNo.value;
      request.fields['EmergencyNo'] = emergencyNo.value;
      request.fields['FatherOccupation'] = fatherOccupation.value;
      request.fields['CreateDate'] = DateTime.now().toIso8601String();
      request.fields['AdmissionDate'] = admissionDate.value.trim().isEmpty
          ? DateTime.now().toIso8601String()
          : admissionDate.value.trim();

      final emailTxt = emailController.text.trim();
      request.fields['Email'] = emailTxt;
      request.fields['email'] = emailTxt;
      request.fields['EmailId'] = emailTxt;
      request.fields['emailId'] = emailTxt;

      request.fields['SchoolId'] = schoolId;
      request.fields['Session'] = session.value;
      request.fields['Action'] =
      actionStatus.value.trim().isEmpty ? '1' : actionStatus.value.trim();
      request.fields['Roll'] = rollNo.value.trim();
      request.fields['AdmissionNo'] = admissionNo.value.trim();
      request.fields['Address'] = address.value;
      request.fields['AadharNo'] = aAdharNo.value;

      if (isClassEnabled.value && isSectionEnabled.value) {
        request.fields['Status'] = "0";
        request.fields['Class'] =
            selectedClass.value?.classId.toString() ?? '';
        request.fields['Section'] =
            selectedSection.value?.sectionId.toString() ?? '';
      } else {
        request.fields['Status'] = "1";
      }

      request.fields['TransportUser'] = transportUser.value;
      if (transportUser.value.trim().toLowerCase() == 'yes') {
        request.fields['RouteNo'] = routeNo.value;
        request.fields['PickupPoint'] = stoppage.value;
      }

      if (fileImage.value != null) {
        request.files.add(await http.MultipartFile.fromPath(
            'File', fileImage.value!.path));
      }
      if (fatherPic.value != null) {
        request.files.add(await http.MultipartFile.fromPath(
            'FatherPic', fatherPic.value!.path));
      }
      if (motherPic.value != null) {
        request.files.add(await http.MultipartFile.fromPath(
            'MotherPic', motherPic.value!.path));
      }
      if (guardianImage.value != null) {
        request.files.add(await http.MultipartFile.fromPath(
            'GuardianImage', guardianImage.value!.path));
      }

      // 🆕 Aadhaar photos
      if (studentAadharPic.value != null) {
        request.files.add(await http.MultipartFile.fromPath(
            studentAadharField, studentAadharPic.value!.path));
      }
      if (fatherAadharPic.value != null) {
        request.files.add(await http.MultipartFile.fromPath(
            fatherAadharField, fatherAadharPic.value!.path));
      }
      if (motherAadharPic.value != null) {
        request.files.add(await http.MultipartFile.fromPath(
            motherAadharField, motherAadharPic.value!.path));
      }

      // 🔍 DEBUG
      print('ADD FILES: ${request.files.map((f) => f.field).toList()}');

      final response = await request.send();
      final responseBody = await http.Response.fromStream(response);
      final body = responseBody.body;

      print('ADD STATUS: ${responseBody.statusCode}');
      print('ADD BODY: $body');

      if (responseBody.statusCode == 200) {
        final data = jsonDecode(body);
        if (data['isSuccess'] == true) {
          // 🆕 Agle student me purani Aadhaar photo na chali jaye
          studentAadharPic.value = null;
          fatherAadharPic.value = null;
          motherAadharPic.value = null;

          ShortMessage.toast(title: "Student Added Successfully");
          Get.offAllNamed(RouteName.dashboard_screen);
        } else {
          final popup =
              data['popupMessage'] ?? data['messages'] ?? "Unknown error";
          AppSnackbar.error(popup.toString());
        }
      } else {
        AppSnackbar.apiError('PostStudentApp failed: $body',
            statusCode: responseBody.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isSubmitting.value = false;
    }
  }

  // 🆕 Purani image download karke wapas upload karta hai, taaki backend null na kare.
  // Nayi image pick hui ho to wahi bhejta hai.
  Future<void> _attachImage(
      http.MultipartRequest request,
      String field,
      String folder,
      String? oldName,
      Rx<File?> picked, {
        String? baseUrl, // 🆕 Aadhaar folders ka path alag hai
      }) async {
    if (picked.value != null) {
      request.files
          .add(await http.MultipartFile.fromPath(field, picked.value!.path));
      return;
    }
    final name = (oldName ?? '').trim();
    if (name.isEmpty || name.toLowerCase() == 'null') return;
    try {
      final res = await http.get(Uri.parse(baseUrl != null
          ? '$baseUrl$name'
          : 'https://playschool.edubloom.in/Upload/$folder/images/$name'));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        // Server har upload par naam ke aage GUID jodta hai, isliye purane GUID hata do
        final cleanName = name.replaceFirst(
            RegExp(r'^([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}_)+'),
            '');
        request.files.add(http.MultipartFile.fromBytes(field, res.bodyBytes,
            filename: cleanName));
      } else {
        print('⚠️ old image not found: $folder/$name (${res.statusCode})');
      }
    } catch (e) {
      print('⚠️ old image download failed: $folder/$name => $e');
    }
  }

  // EditStudentApp poora record overwrite karta hai, isliye har update me
  // student ke purane saare values bhejne padte hain; caller phir sirf
  // edited fields override karta hai. (Admin app jaisa)
  void _putExistingStudentFields(http.MultipartRequest request, StudentData s) {
    void put(String key, dynamic value) {
      final v = value?.toString().trim() ?? '';
      if (v.isNotEmpty && v != 'null') request.fields[key] = v;
    }

    request.fields['StudentId'] = s.studentID.toString();
    request.fields['SchoolId'] = schoolId;
    request.fields['Session'] = (s.session ?? session.value).trim();
    request.fields['Action'] =
    (s.action ?? '').trim().isEmpty ? '1' : s.action!.trim();

    put('StudentName', s.studentName);
    put('FatherName', s.fatherName);
    put('MotherName', s.motherName);
    put('FatherOccupation', s.fatherOccupation);
    put('Gender', s.gender);
    put('DateOfBirth', s.dateOfBirth);
    put('BloodGroup', s.bloodGroup);
    put('Religion', s.religion);
    put('Phone', s.phone);
    put('WhatsAppNo', s.whatsAppNo);
    put('EmergencyNo', s.emergencyNo);
    put('Email', s.email);
    put('Roll', s.rollNo);
    put('AdmissionNo', s.admissionNo);
    put('RegistrationNo', s.registrationNo);
    put('Address', s.address);
    put('AAdharNo', s.aAdharNo);
    put('ParentID', s.parentId);
    put('AdmissionDate', s.admissionDate);
    put('CreateDate', s.createDate);
    put('Password', s.ppassword);
    put('Remark', s.remark);

    put('FromTime', s.fromTime);
    put('ToTime', s.toTime);
    put('AddDaycare', s.addDaycare);
    put('IsDayCare', s.isDaycare);
    put('DaycareDurations', s.daycareDurations);
    put('TransportUser', s.transportUser);
    put('TransportType', s.transportType);
    put('RouteNo', s.routeNo);
    put('PickupPoint', s.pickupPoint);

    // Class/Section hamesha bhejna zaroori hai, warna student list se gayab ho jata hai
    if ((s.classId ?? 0) > 0 && (s.sectionId ?? 0) > 0) {
      request.fields['Status'] = "0";
      request.fields['Class'] = s.classId.toString();
      request.fields['Section'] = s.sectionId.toString();
    }

    // 🆕 Raw record ki baaki sab keys bhi bhejo (jo model me nahi hain),
    // taaki backend koi bhi field null na kare
    const skip = {
      'studentpic', 'fatherpic', 'motherpic', 'guardianimage', 'file',
      'aadharpic', 'faadharpic', 'maadharpic',
      'classname', 'sectionname', 'classid', 'sectionid',
      'schoolname', 'affiliated', 'schooladdress', 'schoolphone',
      'schoolemail', 'schoolwebsite', 'logo', 'logowithname',
    };
    s.raw?.forEach((k, v) {
      if (v == null || v is Map || v is List) return;
      final val = v.toString().trim();
      if (val.isEmpty || val == 'null') return;
      if (skip.contains(k.toLowerCase())) return;
      final key = k[0].toUpperCase() + k.substring(1);
      final already = request.fields.keys
          .any((e) => e.toLowerCase() == key.toLowerCase());
      if (!already) request.fields[key] = val;
    });
  }

  // Backend kabhi isSuccess:true ke saath bhi save reject kar deta hai
  // (e.g. "A student with the same name and parents already exists").
  bool _saveRefused(Map data) {
    final msg = (data['messages'] ?? data['popupMessage'] ?? '').toString();
    return msg.toLowerCase().contains('already exists');
  }

  // ✅ Admin app jaisa update — ab EditStudentApp API use hoti hai
  Future<void> updateStudentByPostApi({required StudentData student}) async {
    if (isSubmitting.value) return; // double tap guard

    final transportMissing = transportError();
    if (transportMissing != null) {
      AppSnackbar.error(transportMissing);
      return;
    }

    isSubmitting.value = true;
    try {
      // 🆕 PostStudentApp nayi entry banata hai, update ke liye EditStudentApp
      final uri =
      Uri.parse("${AppUrl.base_url}api/StudentApp/EditStudentApp");
      final request = http.MultipartRequest('POST', uri);

      // 1) Start from the full existing record, then apply the edited fields
      _putExistingStudentFields(request, student);

      // 2) Edited fields: sirf tab override jab nayi value empty na ho
      //    (khali value se purana data overwrite nahi hoga)
      void setIf(String key, String v) {
        final t = v.trim();
        if (t.isNotEmpty) request.fields[key] = t;
      }

      setIf('StudentName', studentName.value);
      setIf('FatherName', fatherName.value);
      setIf('MotherName', motherName.value);
      setIf('FatherOccupation', fatherOccupation.value);
      setIf('Roll', rollNo.value);
      setIf('AdmissionNo', admissionNo.value);
      setIf('WhatsAppNo', whatsappNo.value);
      setIf('EmergencyNo', emergencyNo.value);
      setIf('Gender', gender.value);
      setIf('DateOfBirth', dob.text);
      setIf('BloodGroup', bloodGroup.value);
      setIf('Religion', religion.value);
      setIf('Phone', phone.value);
      setIf('Email', emailController.text);
      setIf('AAdharNo', aAdharNo.value);
      setIf('Address', address.value);
      setIf('Action', actionStatus.value);
      _putTransportFields(request);

      // 3) Images: nayi mili to nayi, nahi to purani wapas upload
      await _attachImage(
          request, 'File', 'student', student.studentPic, fileImage);
      await _attachImage(
          request, 'FatherPic', 'father', student.fatherPic, fatherPic);
      await _attachImage(
          request, 'MotherPic', 'mother', student.motherPic, motherPic);
      await _attachImage(request, 'GuardianImage', 'guardian',
          student.guardianImage, guardianImage);

      // 🆕 Aadhaar photos: nayi mili to nayi, nahi to purani wapas upload
      await _attachImage(request, studentAadharField, 'SAadhar',
          student.aadharPic, studentAadharPic,
          baseUrl: studentAadharUrl);
      await _attachImage(request, fatherAadharField, 'FAadharPic',
          student.fAadharPic, fatherAadharPic,
          baseUrl: fatherAadharUrl);
      await _attachImage(request, motherAadharField, 'MAadharPic',
          student.mAadharPic, motherAadharPic,
          baseUrl: motherAadharUrl);

      // 🔍 DEBUG
      print('UPDATE URL: $uri');
      print('UPDATE FIELDS: ${request.fields}');
      print('UPDATE FILES: ${request.files.map((f) => f.field).toList()}');

      final response = await request.send();
      final responseBody = await http.Response.fromStream(response);

      print('UPDATE STATUS: ${responseBody.statusCode}');
      print('UPDATE BODY: ${responseBody.body}');

      if (responseBody.statusCode == 200) {
        final data = jsonDecode(responseBody.body);
        if (data['isSuccess'] == true && !_saveRefused(data)) {
          // Edit ke baad Add Student form me purani transport values na dikhein
          transportUser.value = '';
          routeNo.value = '';
          stoppage.value = '';
          stoppageList.clear();
          // 🆕 Edit wali Aadhaar photo Add Student form me na chali jaye
          studentAadharPic.value = null;
          fatherAadharPic.value = null;
          motherAadharPic.value = null;

          // Reload first so the list shows the updated student on return
          await fetchVStudents();
          Get.until((route) => route.settings.name == RouteName.student_screen);
          AppSnackbar.success("Student updated successfully!");
        } else {
          final errorMessage =
              data['popupMessage'] ?? data['messages'] ?? "Unknown error";
          AppSnackbar.error(errorMessage.toString());
        }
      } else {
        AppSnackbar.apiError('Update student failed: ${responseBody.body}',
            statusCode: responseBody.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> toggleStudentStatus(StudentData s) async {
    try {
      if (s.studentID == null) {
        AppSnackbar.apiError('toggleStudentStatus: StudentID missing');
        return;
      }

      final current = (s.action ?? '').trim().toLowerCase();
      final nextAction = (current == '1' || current == 'active') ? '0' : '1';

      isLoading(true);

      final uri = Uri.parse(
        '${AppUrl.base_url}api/StudentApp/StudentActiveandInactive'
            '?SchoolId=$schoolId&sId=${s.studentID}',
      );

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final idx = listData.indexWhere((x) => x.studentID == s.studentID);
        if (idx != -1) {
          listData[idx].action = nextAction;
          listData.refresh();
        }
        final idx2 =
        filteredData.indexWhere((x) => x.studentID == s.studentID);
        if (idx2 != -1) {
          filteredData[idx2].action = nextAction;
          filteredData.refresh();
        }

        Get.snackbar(
          nextAction == '1' ? "✅ Activated" : "🔴 Inactivated",
          nextAction == '1'
              ? "Student has been activated successfully."
              : "Student has been inactivated successfully.",
          backgroundColor:
          nextAction == '1' ? const Color(0xFF43A047) : Colors.red.shade600,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(12),
          borderRadius: 12,
          duration: const Duration(seconds: 2),
        );
      } else {
        AppSnackbar.apiError('StudentActiveandInactive failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  /// ---------------------- FETCH CLASSES (3-way, no fallback) ----------------------
  // 1️⃣ STAFF -> ViewClass API | 2️⃣ CLASS TEACHER -> ClassTeacher API (mapped)
  // | 3️⃣ NORMAL TEACHER -> GetClassTeacher API
  Future<void> fetchClasses() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchClassesStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER — class dropdown ClassTeacher API ke data se hi banao
    if (isClassTeacherLogin.value && classTeacherList.isNotEmpty) {
      try {
        classes.value = classTeacherList.map((e) {
          return ClassItem(
            classId: e.classId ?? 0,
            className: e.className ?? 'Unknown',
            studentClassId: e.studentClassId?.toString() ?? 'N/A',
          );
        }).toList();
        selectedClass.value = classes.isNotEmpty ? classes.first : null;

        // allowedClassNames already set in fetchClassTeacherFilter(), no change needed here
      } catch (e, st) {
        AppSnackbar.apiError(e, stackTrace: st);
        classes.value = [];
        selectedClass.value = null;
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER — GetClassTeacher API (existing)
    try {
      isLoading(true);

      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/GetClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId ?? '')}',
      );

      final response = await http.get(
        url,
        headers: {
          'accept': '*/*',
          'Content-Type': 'application/json',
        },
      );

      print('GetClassTeacher status: ${response.statusCode}');
      print('GetClassTeacher body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['data'] != null) {
          List<dynamic> data = jsonResponse['data'] ?? [];

          // ❌ action filter hata diya — GetClassTeacher me action null aata hai
          classes.value = data.map((e) => ClassItem.fromJson(e)).toList();

          // 🆕 FIX: teacher ko jo classes assigned hain unke naam allowedClassNames me daalo
          allowedClassNames.value = classes
              .map((e) => e.className.trim().toLowerCase())
              .where((s) => s.isNotEmpty)
              .toList();

          if (classes.isNotEmpty) {
            selectedClass.value = classes.first;
          } else {
            selectedClass.value = null;
          }
        } else {
          classes.value = [];
          selectedClass.value = null;
          allowedClassNames.value = []; // 🆕 stale data clear
        }
      } else {
        AppSnackbar.apiError('GetClassTeacher failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  // 🔁 Staff-only path (no fallback)
  Future<void> _fetchClassesStaffApi() async {
    try {
      isLoading(true);

      final url = Uri.parse("${AppUrl.base_url}api/MasterApp/ViewClass/$schoolId");
      final response = await http.get(url);

      print('ViewClass (staff) status: ${response.statusCode}');
      print('ViewClass (staff) body: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final List<dynamic> data = decoded['listData'] ?? [];

        final activeData = data
            .where((e) => (e['action']?.toString().trim() ?? '') == '1')
            .toList();

        classes.value = activeData.map((e) => ClassItem.fromJson(e)).toList();
        selectedClass.value = classes.isNotEmpty ? classes.first : null;
      } else {
        AppSnackbar.apiError('ViewClass (staff) failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  void setSelectedClass(ClassItem? classItem) {
    selectedClass.value = classItem;
  }

  Future<void> fetchSessions() async {
    final String apiUrl =
        '${AppUrl.base_url}api/MasterApp/ViewSessionApp/$schoolId';

    try {
      isLoading(true);

      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        var jsonData = json.decode(response.body);
        sessionList.clear();

        if (jsonData['currentSession'] != null) {
          final cs = session_model.sListDdata(
            sessionId: jsonData['currentSession']['currentSessionId'],
            session: jsonData['currentSession']['currentSession'],
            action: jsonData['currentSession']['action'],
            schoolId: jsonData['currentSession']['schoolId'],
          );
          sessionList.add(cs);
          selectedSession.value = cs;
        }
      } else {
        AppSnackbar.apiError('ViewSessionApp failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  void setSelectedSession(session_model.sListDdata session) {
    selectedSession.value = session;
  }

  /// ---------------------- FETCH SECTIONS (3-way, no fallback) ----------------------
  // 1️⃣ STAFF -> ViewSectionApp API | 2️⃣ CLASS TEACHER -> SectionTeacher API
  // | 3️⃣ NORMAL TEACHER -> GetSectionTeacher API
  Future<void> fetchSections() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchSectionsStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER — SectionTeacher API
    if (isClassTeacherLogin.value) {
      try {
        isLoading(true);

        final userId = await PrefManager().readValue(key: PrefConst.Userid);

        final url = Uri.parse(
          '${AppUrl.base_url}api/TeacherApp/SectionTeacher'
              '?schoolId=${Uri.encodeComponent(schoolId)}'
              '&Session=${Uri.encodeComponent(session.value)}'
              '&userId=${Uri.encodeComponent(userId ?? '')}',
        );

        final response = await http.get(
          url,
          headers: {
            'accept': '*/*',
            'Content-Type': 'application/json',
          },
        );

        print('SectionTeacher status: ${response.statusCode}');
        print('SectionTeacher body: ${response.body}');

        if (response.statusCode == 200) {
          final decoded = json.decode(response.body);
          final List<dynamic> data = decoded['data'] ?? [];

          sectionList.value = data.map((e) => ListDatta.fromJson(e)).toList();
          if (sectionList.isNotEmpty) {
            selectedSection.value = sectionList.first;
          } else {
            selectedSection.value = null;
          }

          allowedSectionNames.value = sectionList
              .map((e) => (e.section ?? '').trim().toLowerCase())
              .where((s) => s.isNotEmpty)
              .toList();
        } else {
          AppSnackbar.apiError('SectionTeacher failed: ${response.body}',
              statusCode: response.statusCode);
        }
      } catch (e, st) {
        AppSnackbar.apiError(e, stackTrace: st);
      } finally {
        isLoading(false);
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER — GetSectionTeacher API (existing)
    try {
      isLoading(true);

      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/GetSectionTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId ?? '')}',
      );

      final response = await http.get(
        url,
        headers: {
          'accept': '*/*',
          'Content-Type': 'application/json',
        },
      );

      print('GetSectionTeacher status: ${response.statusCode}');
      print('GetSectionTeacher body: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        List<dynamic> data = decoded['data'] ?? decoded['listData'] ?? [];
        sectionList.value = data.map((e) => ListDatta.fromJson(e)).toList();
        if (sectionList.isNotEmpty) {
          selectedSection.value = sectionList.first;
        } else {
          selectedSection.value = null;
        }

        // 🆕 teacher ko jo sections assigned hain unke naam nikal lo (student filter ke liye)
        allowedSectionNames.value = sectionList
            .map((e) => (e.section ?? '').trim().toLowerCase())
            .where((s) => s.isNotEmpty)
            .toList();
      } else {
        AppSnackbar.apiError('GetSectionTeacher failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  // 🔁 Staff-only path (no fallback)
  Future<void> _fetchSectionsStaffApi() async {
    try {
      isLoading(true);

      final url = Uri.parse("${AppUrl.base_url}api/MasterApp/ViewSectionApp/$schoolId");
      final response = await http.get(url);

      print('ViewSectionApp (staff) status: ${response.statusCode}');
      print('ViewSectionApp (staff) body: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final List<dynamic> data = decoded['listData'] ?? [];

        sectionList.value = data.map((e) => ListDatta.fromJson(e)).toList();
        selectedSection.value = sectionList.isNotEmpty ? sectionList.first : null;

        allowedSectionNames.value = sectionList
            .map((e) => (e.section ?? '').trim().toLowerCase())
            .where((s) => s.isNotEmpty)
            .toList();
      } else {
        AppSnackbar.apiError('ViewSectionApp (staff) failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading(false);
    }
  }

  void setSelectedSection(ListDatta? section) {
    selectedSection.value = section;
  }

  // ============================================================
  // 🆕 STUDENTS IMPORT (Excel)
  // ============================================================

  /// Format file: pehle server URL se, na mile to app ki assets wali file se.
  /// Phir share sheet khulta hai (save / WhatsApp / Excel me open).
  Future<void> downloadImportFormat() async {
    if (isDownloadingFormat.value) return;
    isDownloadingFormat.value = true;
    try {
      List<int>? bytes;

      // 1️⃣ Server URL
      try {
        final res = await http
            .get(Uri.parse(importFormatUrl))
            .timeout(const Duration(seconds: 20));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          bytes = res.bodyBytes;
          print('✅ Import format: from server');
        } else {
          print('⚠️ Import format server status: ${res.statusCode}');
        }
      } catch (e) {
        print('⚠️ Import format server fail: $e');
      }

      // 2️⃣ Fallback: assets
      if (bytes == null) {
        final data = await rootBundle.load(importFormatAsset);
        bytes = data.buffer.asUint8List();
        print('✅ Import format: from assets');
      }

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/StudentImportFormat.xlsx');
      await file.writeAsBytes(bytes, flush: true);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Student Import Format',
      );
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isDownloadingFormat.value = false;
    }
  }

  Future<void> pickImportFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );
      if (result != null && result.files.single.path != null) {
        importFile.value = File(result.files.single.path!);
        importFileName.value = result.files.single.name;
        importErrors.clear();
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  void clearImportFile() {
    importFile.value = null;
    importFileName.value = '';
    importErrors.clear();
  }

  // ---------- Excel helpers ----------

  /// Excel cell ko hamesha clean String me badalta hai (date => DD-MM-YYYY,
  /// 12 digit Aadhar jaise numbers => bina ".0" ke).
  String _cell(List<xl.Data?> row, int i) {
    if (i >= row.length) return '';
    final v = row[i]?.value;
    if (v == null) return '';
    if (v is xl.DateCellValue) {
      return '${v.day.toString().padLeft(2, '0')}-'
          '${v.month.toString().padLeft(2, '0')}-${v.year}';
    }
    if (v is xl.DateTimeCellValue) {
      return '${v.day.toString().padLeft(2, '0')}-'
          '${v.month.toString().padLeft(2, '0')}-${v.year}';
    }
    if (v is xl.IntCellValue) return v.value.toString();
    if (v is xl.DoubleCellValue) {
      final d = v.value;
      return d == d.truncateToDouble() ? d.toInt().toString() : d.toString();
    }
    final s = v.toString().trim();
    return s == 'null' ? '' : s;
  }

  /// DD-MM-YYYY (ya DD/MM/YYYY, YYYY-MM-DD) => DateTime. Galat ho to null.
  DateTime? _parseDate(String s) {
    final nums = RegExp(r'\d+')
        .allMatches(s)
        .map((m) => int.parse(m.group(0)!))
        .toList();
    if (nums.length < 3) return null;
    int d, m, y;
    if (nums[0] > 31) {
      y = nums[0];
      m = nums[1];
      d = nums[2];
    } else {
      d = nums[0];
      m = nums[1];
      y = nums[2];
    }
    if (y < 100) y += 2000;
    if (m < 1 || m > 12 || d < 1 || d > 31 || y < 1900) return null;
    return DateTime(y, m, d);
  }

  String _norm(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  /// Mobile number: sirf digits, +91 / 0 hata ke last 10 digit.
  String _phone(String s) {
    final d = s.replaceAll(RegExp(r'\D'), '');
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  String _yesNo(String s) {
    final t = s.trim().toLowerCase();
    if (t == 'yes' || t == 'y' || t == 'true' || t == '1') return 'Yes';
    return 'No';
  }

  String _gender(String s) {
    final t = s.trim().toLowerCase();
    if (t.startsWith('g')) return 'Girl';
    if (t.startsWith('b')) return 'Boy';
    return s.trim();
  }

  xl.Excel _decodeExcel(List<int> bytes) {
    try {
      return xl.Excel.decodeBytes(bytes);
    } catch (e) {
      print('⚠️ Excel direct decode failed ($e) — clean styles then retry');
      return xl.Excel.decodeBytes(_cleanXlsxStyles(bytes));
    }
  }


  List<int> _cleanXlsxStyles(List<int> bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final cleaned = Archive();

    for (final f in archive.files) {
      if (f.isFile && f.name == 'xl/styles.xml') {
        var xml = utf8.decode(f.content as List<int>, allowMalformed: true);
        xml = xml.replaceAllMapped(
          RegExp(r'''<numFmt\s[^>]*?numFmtId=["'](\d+)["'][^>]*?/>'''),
              (m) => (int.tryParse(m.group(1) ?? '') ?? 164) < 164 ? '' : m.group(0)!,
        );
        final data = utf8.encode(xml);
        cleaned.addFile(ArchiveFile(f.name, data.length, data));
      } else {
        cleaned.addFile(f);
      }
    }

    final out = ZipEncoder().encode(cleaned);
    if (out == null) return bytes;
    return out;
  }

  /// Importer: Excel padho => har row ko StudentImport API ke JSON me badlo
  /// => ek hi baar me poori array POST karo.
  Future<void> importStudents() async {
    if (isImporting.value) return; // double tap guard
    if (importFile.value == null) {
      AppSnackbar.error('Please select an Excel file first');
      return;
    }

    importErrors.clear();
    isImporting.value = true;
    try {
      // ---- 1) Excel read ----
      final bytes = await importFile.value!.readAsBytes();
      final excel = _decodeExcel(bytes);
      if (excel.tables.isEmpty) {
        AppSnackbar.error('The Excel file is empty');
        return;
      }
      final sheet = excel.tables[excel.tables.keys.first]!;
      final userId =
      ((await PrefManager().readValue(key: PrefConst.Userid)) ?? '')
          .toString();

      final nowIso = DateTime.now().toIso8601String();
      final students = <Map<String, dynamic>>[];
      final errors = <String>[];
      final seenAdmission = <String>{};

      // ---- 2) Rows => JSON (row 1 = header, isliye index 1 se) ----
      for (int r = 1; r < sheet.rows.length; r++) {
        final row = sheet.rows[r];

        // Column order = StudentImportFormat.xlsx (A..Y)
        final admNo = _cell(row, 1); // B
        final name = _cell(row, 2); // C
        final genderTxt = _cell(row, 3); // D
        final dobTxt = _cell(row, 4); // E
        final yearTxt = _cell(row, 5); // F
        final classTxt = _cell(row, 6); // G
        final sectionTxt = _cell(row, 7); // H
        final admDateTxt = _cell(row, 8); // I
        final fName = _cell(row, 9); // J
        final fOcc = _cell(row, 10); // K
        final fMobile = _cell(row, 11); // L
        final mName = _cell(row, 12); // M
        final mMobile = _cell(row, 13); // N
        final waNo = _cell(row, 14); // O
        final pEmail = _cell(row, 15); // P
        final guardian = _cell(row, 16); // Q
        final daycare = _cell(row, 17); // R
        final addr = _cell(row, 18); // S
        final blood = _cell(row, 19); // T
        final aadhar = _cell(row, 20); // U
        final transport = _cell(row, 21); // V
        final transType = _cell(row, 22); // W
        final routeTxt = _cell(row, 23); // X
        final pickup = _cell(row, 24); // Y

        // Bilkul khali row skip
        final anyData = [
          admNo, name, genderTxt, dobTxt, classTxt, sectionTxt, fName,
          fMobile, mName, mMobile, addr
        ].any((e) => e.trim().isNotEmpty);
        if (!anyData) continue;

        final line = r + 1; // Excel me jo row number dikhta hai
        final missing = <String>[];
        if (admNo.isEmpty) missing.add('Admission No');
        if (name.isEmpty) missing.add('Student Name');
        if (genderTxt.isEmpty) missing.add('Gender');
        if (dobTxt.isEmpty) missing.add('DOB');
        if (classTxt.isEmpty) missing.add('Class');
        if (sectionTxt.isEmpty) missing.add('Section');
        if (admDateTxt.isEmpty) missing.add('Date of Admission');
        if (fName.isEmpty) missing.add('Father Name');
        if (missing.isNotEmpty) {
          errors.add('Row $line: ${missing.join(', ')} required');
          continue;
        }

        final dobDate = _parseDate(dobTxt);
        if (dobDate == null) {
          errors.add('Row $line: DOB "$dobTxt" is invalid (use DD-MM-YYYY)');
          continue;
        }
        final admDate = _parseDate(admDateTxt);
        if (admDate == null) {
          errors.add(
              'Row $line: Date of Admission "$admDateTxt" is invalid (use DD-MM-YYYY)');
          continue;
        }

        // Class / Section name => id (app me jo classes/sections available hain unhi me se)
        ClassItem? cls;
        for (final c in classes) {
          if (_norm(c.className) == _norm(classTxt)) {
            cls = c;
            break;
          }
        }
        if (cls == null) {
          errors.add('Row $line: Class "$classTxt" not found');
          continue;
        }
        ListDatta? sec;
        for (final s in sectionList) {
          if (_norm(s.section ?? '') == _norm(sectionTxt)) {
            sec = s;
            break;
          }
        }
        if (sec == null) {
          errors.add('Row $line: Section "$sectionTxt" not found');
          continue;
        }

        if (!seenAdmission.add(_norm(admNo))) {
          errors.add('Row $line: Admission No "$admNo" is repeated in the file');
          continue;
        }

        final isDaycare = _yesNo(daycare) == 'Yes';
        final isTransport = _yesNo(transport) == 'Yes';
        final yearClean = yearTxt.replaceAll(RegExp(r'\s+'), '');
        final routeMatch = RegExp(r'\d+').firstMatch(routeTxt);

        students.add({
          "addDaycare": _yesNo(daycare),
          "isDaycare": isDaycare,
          "studentId": 0,
          "admissionNo": admNo.trim(),
          "session": yearClean.isEmpty ? session.value : yearClean,
          "studentName": name.trim(),
          "sex": _gender(genderTxt),
          "dob": dobDate.toIso8601String(),
          "classId": cls.classId,
          "sectionId": int.tryParse(sec.sectionId.toString()) ?? 0,
          "dateOfAdmission": admDate.toIso8601String(),
          "fatherName": fName.trim(),
          "foccupation": fOcc.trim(),
          "fmobileno": _phone(fMobile),
          "motherName": mName.trim(),
          "mmobileno": _phone(mMobile),
          "whatsAppNo": _phone(waNo),
          "femail": pEmail.trim().toLowerCase(),
          "guardianName": guardian.trim(),
          "faddressRes": addr.trim(),
          "bloodGroup": blood.trim(),
          "aAdharNo": aadhar.replaceAll(RegExp(r'\s+'), ''),
          "transportUser": isTransport ? 'Yes' : 'No',
          "transportType": isTransport ? transType.trim() : '',
          "routeNo": isTransport && routeMatch != null
              ? int.parse(routeMatch.group(0)!)
              : 0,
          "pickupPoint": isTransport ? pickup.trim() : '',
          "action": "1",
          "createDate": nowIso,
          "createBy": userId,
          "schoolId": schoolId,
        });
      }

      // ---- 3) Galti mili to API call nahi, pehle Excel theek karwao ----
      if (errors.isNotEmpty) {
        importErrors.assignAll(errors);
        AppSnackbar.error(
            '${errors.length} problem(s) found in the Excel file. Please fix and try again.');
        return;
      }
      if (students.isEmpty) {
        AppSnackbar.error('No student rows found in the Excel file');
        return;
      }

      // ---- 4) API call ----
      final uri = Uri.parse('${AppUrl.base_url}$importApiPath');

      // 🔍 DEBUG
      print('IMPORT URL: $uri');
      print('IMPORT COUNT: ${students.length}');
      print('IMPORT FIRST ROW: ${students.first}');

      final res = await http
          .post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(students),
      )
          .timeout(const Duration(minutes: 3));

      print('IMPORT STATUS: ${res.statusCode}');
      print('IMPORT BODY: ${res.body}');

      if (res.statusCode == 200) {
        dynamic data;
        try {
          data = jsonDecode(res.body);
        } catch (_) {
          data = null;
        }

        if ((data is Map && data['isSuccess'] == true) || data == true) {
          final msg = (data is Map
              ? (data['popupMessage'] ?? data['messages'])
              : null) ??
              '${students.length} students imported successfully';
          clearImportFile();
          await fetchVStudents();
          AppSnackbar.success(msg.toString());
        } else if (data is Map) {
          final msg = (data['popupMessage'] ?? data['messages'] ??
              'Import failed')
              .toString();
          AppSnackbar.error(msg);
        } else {
          AppSnackbar.error('Unexpected response: ${res.body}');
        }
      } else {
        AppSnackbar.apiError('Import failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isImporting.value = false;
    }
  }

  // ============================================================
  // 🆕 EXPORT CLASS STUDENTS (Excel)
  // ============================================================

  /// Selected Class + Section ke students ki Excel server se lekar share sheet kholta hai.
  Future<void> exportClassStudents() async {
    if (isExporting.value) return;
    final cls = exportClass.value;
    final sec = exportSection.value;
    if (cls == null) {
      AppSnackbar.error('Please select a class');
      return;
    }
    if (sec == null) {
      AppSnackbar.error('Please select a section');
      return;
    }

    isExporting.value = true;
    try {
      final uri = Uri.parse('${AppUrl.base_url}$exportApiPath');
      final body = {
        "schoolId": schoolId,
        "classId": cls.classId,
        "sectionId": int.tryParse(sec.sectionId.toString()) ?? 0,
        "session": session.value,
        "clasName": cls.className,
      };

      // 🔍 DEBUG
      print('EXPORT URL: $uri');
      print('EXPORT BODY: $body');

      final res = await http
          .post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      )
          .timeout(const Duration(minutes: 2));

      print('EXPORT STATUS: ${res.statusCode}');

      if (res.statusCode != 200) {
        AppSnackbar.apiError('Export failed: ${res.body}',
            statusCode: res.statusCode);
        return;
      }

      List<int>? bytes;
      final b = res.bodyBytes;

      // A) Server seedha xlsx file bhejta hai (xlsx = zip => "PK")
      if (b.length > 4 && b[0] == 0x50 && b[1] == 0x4B) {
        bytes = b;
      } else {
        // B) JSON me file ka link ya base64 aata hai
        dynamic data;
        try {
          data = jsonDecode(res.body);
        } catch (_) {
          data = null;
        }

        if (data is Map) {
          String candidate = '';
          for (final k in [
            'fileUrl', 'url', 'filePath', 'path', 'file', 'fileName', 'data'
          ]) {
            final v = data[k];
            if (v is String && v.trim().isNotEmpty) {
              candidate = v.trim();
              break;
            }
          }

          if (candidate.isNotEmpty) {
            if (candidate.startsWith('http')) {
              final f = await http.get(Uri.parse(candidate));
              if (f.statusCode == 200 && f.bodyBytes.isNotEmpty) {
                bytes = f.bodyBytes;
              }
            } else if (candidate.length > 200 && !candidate.contains(' ')) {
              try {
                bytes = base64Decode(candidate);
              } catch (_) {}
            } else {
              final rel = candidate.startsWith('/')
                  ? candidate.substring(1)
                  : candidate;
              final f = await http.get(Uri.parse('${AppUrl.base_url}$rel'));
              if (f.statusCode == 200 && f.bodyBytes.isNotEmpty) {
                bytes = f.bodyBytes;
              }
            }
          }

          if (bytes == null) {
            final msg = (data['popupMessage'] ?? data['messages'] ??
                'Export failed')
                .toString();
            AppSnackbar.error(msg);
            return;
          }
        }
      }

      if (bytes == null) {
        AppSnackbar.error('Unexpected export response');
        return;
      }

      final safeName = '${cls.className}_${sec.section ?? ''}'
          .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Students_$safeName.xlsx');
      await file.writeAsBytes(bytes, flush: true);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Students - ${cls.className} ${sec.section ?? ''}',
      );
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isExporting.value = false;
    }
  }

  // ============================================================
  // 🆕 EXPORT ALL / DAYCARE STUDENTS (Excel)
  // ============================================================

  Future<void> exportAllStudents() async {
    if (isExportingAll.value) return;
    isExportingAll.value = true;
    try {
      await _exportSessionExcel(
        apiPath: exportAllApiPath,
        fileName: 'All_Students',
        shareText: 'All Students',
      );
    } finally {
      isExportingAll.value = false;
    }
  }

  Future<void> exportDaycareStudents() async {
    if (isExportingDaycare.value) return;
    isExportingDaycare.value = true;
    try {
      await _exportSessionExcel(
        apiPath: exportDaycareApiPath,
        fileName: 'Daycare_Students',
        shareText: 'Daycare Students',
      );
    } finally {
      isExportingDaycare.value = false;
    }
  }

  /// GET {base}{apiPath}/{schoolId}/{session} => xlsx => share sheet.
  /// Session wahi jo Session dropdown me selected hai.
  Future<void> _exportSessionExcel({
    required String apiPath,
    required String fileName,
    required String shareText,
  }) async {
    try {
      final sess = (selectedSession.value?.session ?? session.value)
          .toString()
          .trim();
      if (sess.isEmpty) {
        AppSnackbar.error('Please select a session');
        return;
      }

      final uri = Uri.parse(
          '${AppUrl.base_url}$apiPath/${Uri.encodeComponent(schoolId)}/${Uri.encodeComponent(sess)}');

      // 🔍 DEBUG
      print('EXPORT ($fileName) URL: $uri');

      final res = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(minutes: 2));

      print('EXPORT ($fileName) STATUS: ${res.statusCode}');

      if (res.statusCode != 200) {
        AppSnackbar.apiError('Export failed: ${res.body}',
            statusCode: res.statusCode);
        return;
      }

      List<int>? bytes;
      final b = res.bodyBytes;

      // A) Server seedha xlsx file bhejta hai (xlsx = zip => "PK")
      if (b.length > 4 && b[0] == 0x50 && b[1] == 0x4B) {
        bytes = b;
      } else {
        // B) JSON me file ka link ya base64 aata hai
        dynamic data;
        try {
          data = jsonDecode(res.body);
        } catch (_) {
          data = null;
        }

        if (data is Map) {
          String candidate = '';
          for (final k in [
            'fileUrl', 'url', 'filePath', 'path', 'file', 'fileName', 'data'
          ]) {
            final v = data[k];
            if (v is String && v.trim().isNotEmpty) {
              candidate = v.trim();
              break;
            }
          }

          if (candidate.isNotEmpty) {
            if (candidate.startsWith('http')) {
              final f = await http.get(Uri.parse(candidate));
              if (f.statusCode == 200 && f.bodyBytes.isNotEmpty) {
                bytes = f.bodyBytes;
              }
            } else if (candidate.length > 200 && !candidate.contains(' ')) {
              try {
                bytes = base64Decode(candidate);
              } catch (_) {}
            } else {
              final rel = candidate.startsWith('/')
                  ? candidate.substring(1)
                  : candidate;
              final f = await http.get(Uri.parse('${AppUrl.base_url}$rel'));
              if (f.statusCode == 200 && f.bodyBytes.isNotEmpty) {
                bytes = f.bodyBytes;
              }
            }
          }

          if (bytes == null) {
            final msg = (data['popupMessage'] ?? data['messages'] ??
                'Export failed')
                .toString();
            AppSnackbar.error(msg);
            return;
          }
        }
      }

      if (bytes == null) {
        AppSnackbar.error('Unexpected export response');
        return;
      }

      final safeSession = sess.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${fileName}_$safeSession.xlsx');
      await file.writeAsBytes(bytes, flush: true);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: '$shareText - $sess',
      );
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }
}

// ClassItem Model
class ClassItem {
  final int classId;
  final String className;
  final String studentClassId;

  ClassItem({
    required this.classId,
    required this.className,
    required this.studentClassId,
  });

  factory ClassItem.fromJson(Map<String, dynamic> json) {
    return ClassItem(
      classId: json['classId'] ?? 0,
      className: json['class'] ?? 'Unknown',
      studentClassId: json['studentClassId']?.toString() ?? 'N/A',
    );
  }
}

// Session Model
class Session {
  int sessionId;
  String session;
  String action;
  String createDate;
  String updatedate;
  String createBy;
  String updateBy;
  String schoolId;

  Session({
    required this.sessionId,
    required this.session,
    required this.action,
    required this.createDate,
    required this.updatedate,
    required this.createBy,
    required this.updateBy,
    required this.schoolId,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      sessionId: json['sessionId'] ?? 0,
      session: json['session'] ?? '',
      action: json['action'] ?? '',
      createDate: json['createDate'] ?? '',
      updatedate: json['updatedate'] ?? '',
      createBy: json['createBy'] ?? '',
      updateBy: json['updateBy'] ?? '',
      schoolId: json['schoolId'] ?? '',
    );
  }
}