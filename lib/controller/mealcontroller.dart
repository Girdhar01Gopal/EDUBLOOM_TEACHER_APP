import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/Daycaremodel.dart';
import '../models/activitystudentmodel.dart';
import '../models/class_list_model.dart';   // 🔄 Naya import correct classes ke saath
import '../models/classmodel.dart';
import '../models/mealactivitymodel.dart';
import '../models/new model teacher section attendance.dart';
import '../models/pre school student teach stu filter api model.dart'; // ClassTeacherFilterModel / ClassTeacherFilterData
import '../models/sectionmodel.dart';
import '../models/student_model.dart' as stu; // students list (class/section filter ke liye)
import '../models/viewactivitymodel.dart';
import '../models/viewsectionmodel.dart';
import '../res/app_url.dart';
import '../utils/app_snackbar.dart'; // 🆕 ADDED: common snackbar

class Mealcontroller extends GetxController {
  // ✅ HOST (ek hi jagah)
  static const String _host = "https://playschool.edubloom.in";
  // static const String _host = "https://playschool.edubloom.in"; // PRODUCTION

  // -----------------------
  // OBSERVABLE STATE
  // -----------------------

  RxString selecttype = "".obs;

  var listDataa = <ClassData>[].obs;
  RxList<ClassData> selectedClasses = <ClassData>[].obs;

  var sectionList = <ListDatta>[].obs;
  RxList<ListDatta> selectedSections = <ListDatta>[].obs;

  RxList<Data> selectedStudent = <Data>[].obs;
  RxList<int> selectedStudentIds = <int>[].obs;

  // Picker me dikhne wali list (filter ke baad)
  RxList<Data> studentList = <Data>[].obs;

  // Poori unfiltered list (selected type ki) + har student ka class/section data
  final List<Data> _allStudents = <Data>[];
  final Map<int, stu.StudentData> _meta = {};

  TextEditingController activityController = TextEditingController();

  RxString fromTime = "".obs;
  RxString toTime = "".obs;
  RxString searchQuery = "".obs;

  // ── Raw picked hour/minute, needed to build a real ISO DateTime for fromTime/toTime ──
  TimeOfDay? _fromTimeOfDay;
  TimeOfDay? _toTimeOfDay;

  var isLoading = true.obs;
  var isSubmitting = false.obs;
  var schoolId = "".obs;
  var session = "".obs;

  // 🆕 NEW: userId + roleName (GET aur POST dono me chahiye)
  var userId = "".obs;
  var roleName = "".obs;

  // 🆕 token (normal teacher APIs ke liye)
  String token = "";

  // -----------------------
  // 🆕 CLASS / SECTION ACCESS STATE
  // -----------------------
  var isMastersLoading = false.obs;
  var isStudentsLoading = false.obs;
  var isStaffLogin = false.obs; // "schoolstaff"
  var isClassTeacherLogin = false.obs; // ClassTeacher API se data mila
  var classTeacherList = <ClassTeacherFilterData>[].obs;

  bool get isPreSchool => selecttype.value == "Pre School";

  // -----------------------
  // VIEW ACTIVITY LIST
  // -----------------------
  RxList<MData> activityList = <MData>[].obs;
  List<MData> get filteredActivityList {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return activityList;
    return activityList.where((act) {
      final name = (act.studentName ?? "").toLowerCase();
      final date = (act.createDate ?? "").toLowerCase();
      final text = (act.meal ?? "").toLowerCase();
      final cls = (act.className ?? "").toLowerCase();
      final sec = (act.sectionName ?? "").toLowerCase();
      return name.contains(q) ||
          date.contains(q) ||
          text.contains(q) ||
          cls.contains(q) ||
          sec.contains(q);
    }).toList();
  }

  @override
  void onInit() async {
    super.onInit();

    schoolId.value = await PrefManager().readValue(key: PrefConst.schollId) ?? "";
    session.value = await PrefManager().readValue(key: PrefConst.session) ?? "";
    // 🆕 NEW: userId + roleName prefs se
    userId.value = await PrefManager().readValue(key: PrefConst.Userid) ?? "";
    roleName.value = await PrefManager().readValue(key: PrefConst.RName) ?? "";
    token = (await PrefManager().readValue(key: PrefConst.token)) ?? "";
    fetchActivityList();
    _loadClassSectionMasters(); // 🆕 class + section (students ab type select hone par aate hain)
  }

  // ======================================================
  // 🆕 CLASS & SECTION (3-way access logic)
  // ======================================================
  Future<void> _loadClassSectionMasters() async {
    try {
      isMastersLoading(true);

      final role = roleName.value.trim().toLowerCase();
      isStaffLogin.value = role == "schoolstaff";
      debugPrint("👤 Role: '$role' | isStaffLogin: ${isStaffLogin.value}");

      if (!isStaffLogin.value) {
        await fetchClassTeacherFilter();
      }

      await Future.wait([
        fetchClasses(),
        fetchSections(),
      ]);
    } finally {
      isMastersLoading(false);
      isLoading(false);
    }
  }

  List<ClassData> _dedupeClasses(List<ClassData> input) {
    final seen = <String>{};
    return input.where((c) => seen.add(c.classId.toString())).toList();
  }

  List<ListDatta> _dedupeSections(List<ListDatta> input) {
    final seen = <String>{};
    return input.where((s) => seen.add(s.sectionId.toString())).toList();
  }

  Future<void> fetchClassTeacherFilter() async {
    try {
      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/ClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId.value)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId.value)}',
      );

      final res = await http.get(
        url,
        headers: {'accept': '*/*', 'Content-Type': 'application/json'},
      );

      debugPrint('ClassTeacher status: ${res.statusCode}');
      debugPrint('ClassTeacher body: ${res.body}');

      if (res.statusCode == 200) {
        final model = ClassTeacherFilterModel.fromJson(jsonDecode(res.body));
        classTeacherList.value = model.data ?? [];
        isClassTeacherLogin.value = classTeacherList.isNotEmpty;
      } else {
        AppSnackbar.apiError('ClassTeacher failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // 1️⃣ STAFF | 2️⃣ CLASS TEACHER | 3️⃣ NORMAL TEACHER
  Future<void> fetchClasses() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchClassesStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER
    if (isClassTeacherLogin.value && classTeacherList.isNotEmpty) {
      try {
        listDataa.value = _dedupeClasses(classTeacherList.map((e) {
          return ClassData.fromJson({
            'classId': e.classId,
            'class': e.className,
            'studentClassId': e.studentClassId,
            'action': e.action,
            'createDate': e.createDate,
            'updateDate': e.updateDate,
            'createBy': e.createBy,
            'updateBy': e.updateBy,
            'schoolId': e.schoolId,
            'sqno': e.sqno,
          });
        }).toList());
        selectedClasses.clear();
      } catch (e, st) {
        AppSnackbar.apiError(e, stackTrace: st);
        listDataa.value = [];
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER
    try {
      final String apiUrl =
          '${AppUrl.base_url}api/TeacherApp/GetClassTeacher?schoolId=${schoolId.value}&Session=${session.value}&userId=${userId.value}';

      final res = await http.get(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      if (res.statusCode == 200) {
        final parsed = ClassListModel.fromJson(jsonDecode(res.body));
        listDataa.value = _dedupeClasses(parsed.listData);
        selectedClasses.clear();
      } else {
        AppSnackbar.apiError('GetClassTeacher failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  Future<void> _fetchClassesStaffApi() async {
    try {
      final url = Uri.parse(
          "${AppUrl.base_url}api/MasterApp/ViewClass/${schoolId.value}");
      final response = await http.get(url);

      debugPrint('ViewClass (staff) status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final classItem = ClassItem.fromJson(jsonDecode(response.body));

        listDataa.value = _dedupeClasses((classItem.listData ?? [])
            .where((e) => e.action == "1")
            .map((e) => ClassData.fromJson({
          'classId': e.classId,
          'class': e.className,
          'action': e.action,
          'createDate': e.createDate,
          'updateDate': e.updateDate,
          'createBy': e.createBy,
          'updateBy': e.updateBy,
          'schoolId': e.schoolId,
        }))
            .toList());
        selectedClasses.clear();
      } else {
        AppSnackbar.apiError('ViewClass (staff) failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  Future<void> fetchSections() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchSectionsStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER
    if (isClassTeacherLogin.value) {
      try {
        final url = Uri.parse(
          '${AppUrl.base_url}api/TeacherApp/SectionTeacher'
              '?schoolId=${Uri.encodeComponent(schoolId.value)}'
              '&Session=${Uri.encodeComponent(session.value)}'
              '&userId=${Uri.encodeComponent(userId.value)}',
        );

        final res = await http.get(
          url,
          headers: {'accept': '*/*', 'Content-Type': 'application/json'},
        );

        debugPrint('SectionTeacher status: ${res.statusCode}');

        if (res.statusCode == 200) {
          final model =
          SectionForAttendanceModel.fromJson(jsonDecode(res.body));

          sectionList.value = _dedupeSections((model.data ?? []).map((e) {
            return ListDatta.fromJson({
              'sectionId': e.sectionId,
              'section': e.section,
              'action': e.action,
              'createDate': e.createDate,
              'updateDate': e.updateDate,
              'createBy': e.createBy,
              'updateBy': e.updateBy,
              'schoolId': e.schoolId,
            });
          }).toList());
          selectedSections.clear();
        } else {
          AppSnackbar.apiError('SectionTeacher failed: ${res.body}',
              statusCode: res.statusCode);
        }
      } catch (e, st) {
        AppSnackbar.apiError(e, stackTrace: st);
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER
    try {
      final String url =
          '${AppUrl.base_url}api/TeacherApp/GetSectionTeacher?schoolId=${schoolId.value}&Session=${session.value}&userId=${userId.value}';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> data =
            decoded['data'] ?? decoded['listData'] ?? [];
        sectionList.value =
            _dedupeSections(data.map((e) => ListDatta.fromJson(e)).toList());
        selectedSections.clear();
      } else {
        AppSnackbar.apiError('GetSectionTeacher failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  Future<void> _fetchSectionsStaffApi() async {
    try {
      final url = Uri.parse(
          "${AppUrl.base_url}api/MasterApp/ViewSectionApp/${schoolId.value}");
      final response = await http.get(url);

      debugPrint('ViewSectionApp (staff) status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final staffSections = (jsonDecode(response.body)['listData'] as List)
            .map((e) => stListData.fromJson(e))
            .toList();

        sectionList.value = _dedupeSections(staffSections.map((e) {
          return ListDatta.fromJson({
            'sectionId': e.sectionId,
            'section': e.section,
            'action': e.action,
            'createDate': e.createDate,
            'updateDate': e.updateDate,
            'createBy': e.createBy,
            'updateBy': e.updateBy,
            'schoolId': e.schoolId,
          });
        }).toList());
        selectedSections.clear();
      } else {
        AppSnackbar.apiError('ViewSectionApp (staff) failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // ======================================================
  // 🆕 MULTI SELECT (Class / Section chips)
  // ======================================================
  void toggleClassSelection(ClassData c) {
    final id = c.classId.toString();
    final exists = selectedClasses.any((x) => x.classId.toString() == id);
    if (exists) {
      selectedClasses.removeWhere((x) => x.classId.toString() == id);
    } else {
      selectedClasses.add(c);
    }
    _applyFilter();
  }

  void clearSelectedClasses() {
    selectedClasses.clear();
    _applyFilter();
  }

  void toggleSectionSelection(ListDatta s) {
    final id = s.sectionId.toString();
    final exists = selectedSections.any((x) => x.sectionId.toString() == id);
    if (exists) {
      selectedSections.removeWhere((x) => x.sectionId.toString() == id);
    } else {
      selectedSections.add(s);
    }
    _applyFilter();
  }

  void clearSelectedSections() {
    selectedSections.clear();
    _applyFilter();
  }

  // -----------------------
  // STUDENT TYPE CHANGE
  // -----------------------
  void onTypeChanged(String value) {
    selecttype.value = value;
    selectedStudent.clear();
    selectedStudentIds.clear();
    selectedClasses.clear();
    selectedSections.clear();
    fetchStudents();
  }

  // -----------------------
  // SELECT ALL STUDENTS
  // -----------------------
  bool get isAllStudentsSelected =>
      studentList.isNotEmpty &&
          selectedStudentIds.length == studentList.length;

  void toggleSelectAllStudents(bool selectAll) {
    if (selectAll) {
      selectedStudent.value = List<Data>.from(studentList);
      selectedStudentIds.value =
          studentList.map((e) => e.studentId!).toList();
    } else {
      selectedStudent.clear();
      selectedStudentIds.clear();
    }
  }

  // -----------------------
  // FETCH STUDENTS (type ke hisaab se)
  // -----------------------
  Future<void> fetchStudents() async {
    studentList.clear();
    _allStudents.clear();
    _meta.clear();
    selectedStudent.clear();
    selectedStudentIds.clear();

    if (selecttype.value == "Day Care") {
      await _fetchDaycareStudents();
    } else if (selecttype.value == "Pre School") {
      await _fetchPreSchoolStudents();
    }
  }

  Future<void> _fetchDaycareStudents() async {
    const apiPath = "api/DaycareFeePaymentApp/ViewDaycareFeeStudentApp";
    final url = Uri.parse("$_host/$apiPath");

    final body = jsonEncode({
      "session": session.value,
      "schoolId": schoolId.value,
    });

    debugPrint("📥 Day Care Students POST => $url");
    debugPrint("📦 Body => $body");

    try {
      isStudentsLoading(true);
      final res = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      debugPrint("Day Care STATUS: ${res.statusCode}");

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);
        final parsed = DaycareStudentModel.fromJson(jsonBody);
        final list = parsed.listData ?? [];

        _allStudents
          ..clear()
          ..addAll(list.map((s) {
            return Data(
              studentId: s.studentID ?? 0,
              studentName: s.studentName ?? "Unknown",
            );
          }));

        // Day Care me class concept nahi — list as-is
        studentList.value = List<Data>.from(_allStudents);

        debugPrint("✅ Day Care students loaded: ${studentList.length}");
      } else {
        AppSnackbar.apiError(
          "Unable to load Day Care students: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("❌ Day Care fetch error => $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      isStudentsLoading(false);
    }
  }

  String _norm(String? s) =>
      (s ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  // ✅ Pre School: sab students ek baar laao, phir selected classes + sections se filter
  Future<void> _fetchPreSchoolStudents() async {
    try {
      isStudentsLoading(true);

      final url = Uri.parse(
          '${AppUrl.base_url}api/StudentApp/GetAllStudentAsynsApp');

      final body = jsonEncode({
        "schoolId": schoolId.value,
        "currentSession": session.value,
      });

      debugPrint("📥 Pre School Students POST => $url");

      final res = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: body,
      );

      debugPrint("Pre School STATUS: ${res.statusCode}");

      if (res.statusCode == 200) {
        final parsed = stu.StudentModel.fromJson(jsonDecode(res.body));
        final all = parsed.data ?? [];

        _allStudents.clear();
        _meta.clear();

        for (final s in all) {
          // inactive students nahi
          final a = (s.action ?? '').trim().toLowerCase();
          if (a == '0' || a == 'inactive') continue;

          final id = s.studentID ?? 0;
          _allStudents.add(Data(
            studentId: id,
            studentName: s.studentName ?? "Unknown",
          ));
          _meta[id] = s;
        }

        debugPrint("✅ Pre School students loaded: ${_allStudents.length}");
        _applyFilter();
      } else {
        AppSnackbar.apiError(
          "Unable to load Pre School students: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("❌ Pre School fetch error => $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      isStudentsLoading(false);
    }
  }

  // studentList ko _allStudents se dobara banata hai.
  // Pre School: class AND section dono select hone par hi students.
  // Day Care: full list.
  void _applyFilter() {
    if (selecttype.value == "Pre School") {
      if (selectedClasses.isEmpty || selectedSections.isEmpty) {
        studentList.value = <Data>[];
      } else {
        final classIds =
        selectedClasses.map((c) => c.classId.toString()).toSet();
        final classNames = selectedClasses.map((c) => _norm(c.className)).toSet();
        final secIds =
        selectedSections.map((s) => s.sectionId.toString()).toSet();
        final secNames = selectedSections.map((s) => _norm(s.section)).toSet();

        studentList.value = _allStudents.where((d) {
          final s = _meta[d.studentId];
          if (s == null) return false;

          final classMatch =
              (s.classId != null && classIds.contains(s.classId.toString())) ||
                  classNames.contains(_norm(s.className));
          final sectionMatch = (s.sectionId != null &&
              secIds.contains(s.sectionId.toString())) ||
              secNames.contains(_norm(s.sectionName));

          return classMatch && sectionMatch;
        }).toList();

        debugPrint(
            "🔍 Filter classIds=$classIds sectionIds=$secIds → ${studentList.length}/${_allStudents.length}");
      }
    } else {
      studentList.value = List<Data>.from(_allStudents);
    }

    // Jo selected students ab list me nahi hain unhe hata do
    selectedStudent.removeWhere((s) => !studentList.contains(s));
    selectedStudentIds.value = selectedStudent.map((s) => s.studentId!).toList();
  }

  // -----------------------
  // FETCH ALL ACTIVITIES (VIEW ACTIVITY)
  // 🆕 UPDATED URL: ...GetAllMealAsyncApp?schoolId=..&session=..&UserId=..&RoleName=..
  // -----------------------
  Future<void> fetchActivityList() async {
    final url =
        "$_host/api/DailyActiviesApp/GetAllMealAsyncApp"
        "?schoolId=${schoolId.value}&session=${session.value}"
        "&UserId=${userId.value}&RoleName=${roleName.value}";

    debugPrint("📥 Fetching All Meal Activities: $url");

    try {
      final res = await http.get(Uri.parse(url));
      debugPrint("Meal GET STATUS: ${res.statusCode}");
      debugPrint("Meal GET BODY: ${res.body}"); // 🆕 ADDED: GET ka asli response dekhne ke liye

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);
        if (jsonBody["data"] != null) {
          activityList.value = (jsonBody["data"] as List)
              .map((e) => MData.fromJson(e))
              .toList();
          debugPrint("✅ Meal activities parsed: ${activityList.length}"); // 🆕 ADDED
        } else {
          activityList.clear();
        }
      } else {
        // 🆕 ADDED: user ko "Something went wrong", console me asli error
        AppSnackbar.apiError(
          "Meal GET failed: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("❌ fetchActivityList error => $e");
      // 🆕 ADDED: user ko "Something went wrong", console me asli error
      AppSnackbar.apiError(e, stackTrace: stack);
    }
  }

  // -----------------------
  // PICK TIME
  // -----------------------
  Future<void> pickTime(RxString target) async {
    TimeOfDay? picked = await showTimePicker(
      context: Get.context!,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      final formattedTime = DateFormat("hh:mm a")
          .format(DateTime(2025, 1, 1, picked.hour, picked.minute));

      target.value = formattedTime;

      if (identical(target, fromTime)) {
        _fromTimeOfDay = picked;
      } else if (identical(target, toTime)) {
        _toTimeOfDay = picked;
      }
    }
  }

  // ── Combines today's date with the picked time into a full ISO DateTime string ──
  String? _isoDateTimeFor(TimeOfDay? t) {
    if (t == null) return null;
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, t.hour, t.minute, 0);
    return dt.toIso8601String();
  }

  // 🆕 NEW: TimeOfDay ko 24-hour "HH:mm" string me badalta hai (e.g. "10:00")
  String _to24h(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return "$h:$m";
  }

  void resetForm() {
    activityController.clear();
    fromTime.value = "";
    toTime.value = "";
    _fromTimeOfDay = null;
    _toTimeOfDay = null;
    selectedStudent.clear();
    selectedStudentIds.clear();
  }

  // ==========================
  // SEND MEAL ACTIVITY TO API
  // Pre School: students ko (class, section) ke hisaab se group karke
  // har group ke liye ek POST (API me classId / sectionId single int hai)
  // ==========================
  Future<bool> postActivityToApi(List<int> studentIds) async {
    const url = "$_host/api/DailyActiviesApp/PostMealApp";

    // 🆕 Student type zaroori
    if (selecttype.value.isEmpty) {
      AppSnackbar.error("Please select student type.");
      return false;
    }

    // 🆕 Pre School me class & section zaroori
    if (isPreSchool) {
      if (selectedClasses.isEmpty) {
        AppSnackbar.error("Please select class.");
        return false;
      }
      if (selectedSections.isEmpty) {
        AppSnackbar.error("Please select section.");
        return false;
      }
    }

    if (studentIds.isEmpty) {
      AppSnackbar.error("Please select at least one student.");
      return false;
    }

    if (studentIds.any((id) => id == 0)) {
      AppSnackbar.error("Invalid student selected. Please re-select the student.");
      return false;
    }

    if (activityController.text.trim().isEmpty) {
      AppSnackbar.error("Please describe the meal activity.");
      return false;
    }

    if (fromTime.value.isEmpty || toTime.value.isEmpty) {
      AppSnackbar.error("Please select From and To time.");
      return false;
    }

    final fromIso = _isoDateTimeFor(_fromTimeOfDay);
    final toIso = _isoDateTimeFor(_toTimeOfDay);

    if (fromIso == null || toIso == null) {
      AppSnackbar.error("Please pick both From Time and To Time again.");
      return false;
    }

    // 🆕 24-hour "HH:mm" format (API body me yahi expected hai)
    final from24 = _to24h(_fromTimeOfDay!);
    final to24 = _to24h(_toTimeOfDay!);

    final nowIso = DateTime.now().toUtc().toIso8601String();

    // ── Groups: "classId|sectionId" => student ids ──
    final Map<String, List<int>> groups = {};
    for (final id in studentIds) {
      final s = isPreSchool ? _meta[id] : null;
      final key = "${s?.classId ?? 0}|${s?.sectionId ?? 0}";
      groups.putIfAbsent(key, () => <int>[]).add(id);
    }

    try {
      isSubmitting(true);

      for (final entry in groups.entries) {
        final ids = entry.value;
        final keyParts = entry.key.split('|');

        final body = {
          "mealId": 0,
          "meal": activityController.text.trim(),
          "fromTime": from24,
          "toTime": to24,
          "action": "1",
          "createDate": nowIso,
          "updateDate": nowIso,
          "createBy": userId.value, // 🆕 CHANGED: pehle "" tha
          "updateBy": userId.value, // 🆕 CHANGED: pehle "" tha
          "schoolId": schoolId.value,
          "studentId": ids,
          "startTime": from24,
          "endTime": to24,
          "session": session.value,
          "classId": int.parse(keyParts[0]),
          "sectionId": int.parse(keyParts[1]),
          "userId": int.tryParse(userId.value) ?? 0,
          "roleName": roleName.value,
        };

        debugPrint("📤 POST Meal Activity => $url");
        debugPrint("📦 Body => ${jsonEncode(body)}");

        final res = await http.post(
          Uri.parse(url),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode(body),
        );

        debugPrint("Meal POST STATUS: ${res.statusCode}");
        debugPrint("Meal POST BODY: ${res.body}");

        if (res.statusCode != 200) {
          debugPrint("❌ Meal post failed => ${res.body}");
          AppSnackbar.apiError(
            "Meal post failed: ${res.body}",
            statusCode: res.statusCode,
          );
          await fetchActivityList();
          return false;
        }

        // Jo group save ho gaya use selection se hata do (retry par duplicate na bane)
        selectedStudent.removeWhere((s) => ids.contains(s.studentId));
        selectedStudentIds.removeWhere((id) => ids.contains(id));
      }

      await fetchActivityList();
      resetForm();
      return true;
    } catch (e, stack) {
      debugPrint("❌ Exception while posting meal => $e");
      AppSnackbar.apiError(e, stackTrace: stack);
      await fetchActivityList();
      return false;
    } finally {
      isSubmitting(false);
    }
  }
}