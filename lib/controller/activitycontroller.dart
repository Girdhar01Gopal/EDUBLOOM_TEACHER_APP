import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/Daycaremodel.dart';
import '../models/activitystudentmodel.dart';
import '../models/viewactivitymodel.dart';
import '../utils/app_snackbar.dart';

// Class / Section access (ParentIdController jaisa)
import '../models/pre school student teach stu filter api model.dart'; // ClassTeacherFilterModel / ClassTeacherFilterData
import '../models/class_list_model.dart';
import '../models/classmodel.dart';
import '../models/new model teacher section attendance.dart';
import '../models/sectionmodel.dart';
import '../models/viewsectionmodel.dart';
import '../models/student_model.dart' as stu; // students list (class/section filter ke liye)
import '../res/app_url.dart';

class Activitycontroller extends GetxController {
  // ======================================================
  // ✅ HOST (ek hi jagah) — production me jaate waqt sirf ye badlo
  // ======================================================
  static const String _host = "https://playschool.edubloom.in";
  // static const String _host = "https://playschool.edubloom.in"; // PRODUCTION

  // -----------------------
  // OBSERVABLE STATE
  // -----------------------
  RxString selecttype = "".obs;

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

  var schoolId = "".obs;
  var session = "".obs;
  var userId = "".obs;
  var roleName = "".obs;

  String token = "";

  // -----------------------
  // CLASS / SECTION STATE
  // -----------------------
  var isMastersLoading = false.obs;
  var isStudentsLoading = false.obs;
  var isStaffLogin = false.obs; // "schoolstaff"
  var isClassTeacherLogin = false.obs; // ClassTeacher API se data mila
  var classTeacherList = <ClassTeacherFilterData>[].obs;

  var classList = <ClassData>[].obs;
  RxList<ClassData> selectedClasses = <ClassData>[].obs;

  var sectionList = <ListDatta>[].obs;
  RxList<ListDatta> selectedSections = <ListDatta>[].obs;

  bool get isPreSchool => selecttype.value == "Pre School";

  // -----------------------
  // VIEW ACTIVITY LIST
  // -----------------------
  RxList<vData> activityList = <vData>[].obs;

  RxBool saveAsDailyActivity = false.obs;

  RxString searchQuery = "".obs;

  // dd-MM-yyyy (card me jo date dikhti hai, search usi se match ho)
  String _fmtDate(String? raw) {
    final s = (raw ?? '').trim();
    final dt = DateTime.tryParse(s);
    if (dt == null) return s;
    return "${dt.day.toString().padLeft(2, '0')}-"
        "${dt.month.toString().padLeft(2, '0')}-"
        "${dt.year}";
  }

  // ✅ Search: name, date (raw + dd-MM-yyyy), activity text, class, section, admission no
  List<vData> get filteredActivityList {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return activityList;
    return activityList.where((act) {
      final name = (act.studentName ?? "").toLowerCase();
      final dateRaw = (act.createDate ?? "").toLowerCase();
      final dateFmt = _fmtDate(act.createDate).toLowerCase();
      final text = (act.activity ?? "").toLowerCase();
      final cls = (act.className ?? "").toLowerCase();
      final sec = (act.sectionName ?? "").toLowerCase();
      final adm = (act.admissionNo ?? "").toLowerCase();
      return name.contains(q) ||
          dateRaw.contains(q) ||
          dateFmt.contains(q) ||
          text.contains(q) ||
          cls.contains(q) ||
          sec.contains(q) ||
          adm.contains(q);
    }).toList();
  }

  @override
  void onInit() async {
    super.onInit();
    schoolId.value =
        (await PrefManager().readValue(key: PrefConst.schollId)) ?? "";
    session.value =
        (await PrefManager().readValue(key: PrefConst.session)) ?? "";
    userId.value =
        (await PrefManager().readValue(key: PrefConst.Userid)) ?? "";
    roleName.value =
        (await PrefManager().readValue(key: PrefConst.RName)) ?? "";
    token = (await PrefManager().readValue(key: PrefConst.token)) ?? "";
    fetchActivityList();
    _loadClassSectionMasters();
  }

  // ======================================================
  // CLASS & SECTION (3-way access logic)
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
        classList.value = _dedupeClasses(classTeacherList.map((e) {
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
        classList.value = [];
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
        classList.value = _dedupeClasses(parsed.listData);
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

        classList.value = _dedupeClasses((classItem.listData ?? [])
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
  // MULTI SELECT (Class / Section chips)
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
  // FETCH STUDENTS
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
  // FETCH ALL ACTIVITIES
  // -----------------------
  Future<void> fetchActivityList() async {
    final url =
        "$_host/api/DailyActiviesApp/GetAllDailyActivityAsynsApp"
        "/${schoolId.value}/${session.value}/${userId.value}/${roleName.value}";

    debugPrint("📥 GET Activities => $url");

    try {
      final res = await http.get(Uri.parse(url));
      debugPrint("GET STATUS: ${res.statusCode}");
      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);
        if (jsonBody["data"] != null) {
          final list =
          (jsonBody["data"] as List).map((e) => vData.fromJson(e)).toList();

          list.sort((a, b) {
            final dateA =
                DateTime.tryParse(a.createDate ?? '') ?? DateTime(1970);
            final dateB =
                DateTime.tryParse(b.createDate ?? '') ?? DateTime(1970);
            return dateB.compareTo(dateA);
          });

          activityList.value = list;
        } else {
          // data null aaya to purani list screen par na rahe
          activityList.clear();
        }
      } else {
        AppSnackbar.apiError(
          "GET Activities failed: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("fetchActivityList error => $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    }
  }

  // -----------------------
  // PICK TIME
  // -----------------------
  Future<void> pickTime(RxString target) async {
    final picked = await showTimePicker(
      context: Get.context!,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      target.value = DateFormat("hh:mm a")
          .format(DateTime(2025, 1, 1, picked.hour, picked.minute));
    }
  }

  // Post ke baad form clear (type, class, section wahi rehte hain,
  // students list bhi wahi rehti hai taaki dobara post kar sakein)
  void resetForm() {
    activityController.clear();
    fromTime.value = "";
    toTime.value = "";
    selectedStudent.clear();
    selectedStudentIds.clear();
  }

  // -----------------------
  // ✅ POST ACTIVITY
  // Pre School: students ko (class, section) ke hisaab se group karke
  // har group ke liye ek POST (backend ko single classId/sectionId jaata hai)
  // -----------------------
  Future<bool> postActivityToApi(List<int> studentIds) async {
    if (selecttype.value.isEmpty) {
      AppSnackbar.error("Please select student type.");
      return false;
    }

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
      debugPrint("❌ One or more studentId = 0. Aborting.");
      AppSnackbar.error(
          "Invalid student selected. Please re-select the student.");
      return false;
    }

    if (activityController.text.trim().isEmpty) {
      AppSnackbar.error("Please enter activity description.");
      return false;
    }

    if (fromTime.value.isEmpty || toTime.value.isEmpty) {
      AppSnackbar.error("Please select From and To time.");
      return false;
    }

    final url = "$_host/api/DailyActiviesApp/PostActivitiesApp";

    String to24h(String timeStr) {
      try {
        final parsed = DateFormat("hh:mm a").parse(timeStr);
        return DateFormat("HH:mm").format(parsed);
      } catch (e) {
        debugPrint("⚠️ Time parse failed for '$timeStr' => $e");
        return timeStr;
      }
    }

    final from24 = to24h(fromTime.value);
    final to24 = to24h(toTime.value);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    // ── Groups: key => {classId, sectionId, ids} ──
    final Map<String, Map<String, dynamic>> groups = {};

    if (isPreSchool) {
      for (final id in studentIds) {
        final s = _meta[id];
        final cId = s?.classId ?? 0;
        final sId = s?.sectionId ?? 0;
        final key = "$cId|$sId";
        groups.putIfAbsent(
          key,
              () => {
            "classId": cId,
            "sectionId": sId,
            "ids": <int>[],
          },
        );
        (groups[key]!["ids"] as List<int>).add(id);
      }
    } else {
      groups["0|0"] = {
        "classId": 0,
        "sectionId": 0,
        "ids": List<int>.from(studentIds),
      };
    }

    bool allOk = true;

    for (final g in groups.values) {
      // ✅ Nayi API body (className / sectionName ab nahi bhejna)
      final body = {
        "activityId": 0,
        "activity": activityController.text.trim(),
        "fromTime": from24,
        "toTime": to24,
        "action": "1",
        "createDate": nowIso,
        "updateDate": nowIso,
        "createBy": "",
        "updateBy": "",
        "schoolId": schoolId.value,
        "studentId": g["ids"],
        "userId": int.tryParse(userId.value) ?? 0,
        "roleName": roleName.value,
        "startTime": from24,
        "endTime": to24,
        "session": session.value,
        "classId": g["classId"],
        "sectionId": g["sectionId"],
      };

      debugPrint("📤 POST Activity => $url");
      debugPrint("📦 Body => ${jsonEncode(body)}");

      try {
        final res = await http.post(
          Uri.parse(url),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode(body),
        );

        debugPrint("POST STATUS: ${res.statusCode}");
        debugPrint("POST BODY: ${res.body}");

        if (res.statusCode != 200) {
          debugPrint("❌ Failed => ${res.body}");
          AppSnackbar.apiError(
            "Post activity failed: ${res.body}",
            statusCode: res.statusCode,
          );
          allOk = false;
          break;
        }
      } catch (e, stack) {
        debugPrint("❌ Post activity error => $e");
        AppSnackbar.apiError(e, stackTrace: stack);
        allOk = false;
        break;
      }
    }

    // Success ho ya partial — list refresh karo
    await fetchActivityList();

    if (allOk) {
      resetForm();
    }
    return allOk;
  }
}