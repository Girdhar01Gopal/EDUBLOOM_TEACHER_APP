import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/AttendanceModel.dart';
import '../models/classmodel.dart';
import '../models/new model teacher section attendance.dart';
import '../models/pre school student teach stu filter api model.dart';
import '../models/sectionmodel.dart';
import '../models/session_model.dart' as session_model;
import '../models/viewsectionmodel.dart';
import '../res/app_url.dart';
import '../utils/app_snackbar.dart';
import 'student_controller.dart' hide ClassItem; // 🆕 ClassTeacherFilterModel / ClassTeacherFilterData reuse ke liye

class AttendanceController extends GetxController {
  // ── Observables ────────────────────────────────────────────────────────────
  RxList<session_model.sListDdata> sessionList =
      <session_model.sListDdata>[].obs;
  Rx<session_model.sListDdata?> selectedSession =
  Rx<session_model.sListDdata?>(null);
  var session = ''.obs;

  var listDataa = <ListDataa>[].obs;
  var selectedClass = Rx<ListDataa?>(null);

  var sectionList = <ListDatta>[].obs;
  var selectedSection = Rx<ListDatta?>(null);

  var students = <ListData>[].obs;

  var isLoading = false.obs;
  var isSubmitting = false.obs;

  // ── NEW: Per-student saving state (for the small Save button on each card) ──
  var savingStudentIds = <dynamic>{}.obs;

  // ── Search ─────────────────────────────────────────────────────────────────
  var isSearching = false.obs;
  var searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  // ── Already-submitted date keys ────────────────────────────────────────────
  final Set<String> _submittedKeys = {};

  // FIX #4: Sirf tab true karo jab API se already-marked data aaye (special flag)
  var isAttendanceAlreadyMarked = false.obs;

  String schoolId = "";
  String token = "";

  TextEditingController dateController = TextEditingController();
  var selectedRawDate = ''.obs;

  // 🆕 Role / Teacher-type detection (class & section dropdown ke liye)
  var isStaffLogin = false.obs; // true => "schoolstaff" role
  var isClassTeacherLogin = false.obs; // true agar ClassTeacher API se data mile
  var classTeacherList = <ClassTeacherFilterData>[].obs;
  var allowedClassNames = <String>[].obs;

  static const List<String> validStatuses = [
    "Present",
    "Absent",
    "WeekOff",
    "Halfday",
  ];

  String get _currentKey =>
      "${selectedClass.value?.classId}-"
          "${selectedSection.value?.sectionId}-"
          "${selectedRawDate.value.trim()}";

  List<ListData> get filteredStudents {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return students;
    return students
        .where((s) => (s.studentName ?? '').toLowerCase().contains(q))
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    _setDefaultDate(); // 🆕 current date default set karo
    _initData();
  }

  // 🆕 Default current date: UI me dd-mm-yyyy, API ke liye yyyy-mm-dd
  void _setDefaultDate() {
    final now = DateTime.now();
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    final y = now.year.toString();
    dateController.text = "$d-$m-$y"; // e.g. 16-12-2026
    selectedRawDate.value = "$y-$m-$d"; // e.g. 2026-12-16
  }

  @override
  void onClose() {
    searchController.dispose();
    dateController.dispose();
    super.onClose();
  }

  void toggleSearch() {
    isSearching.value = !isSearching.value;
    if (!isSearching.value) {
      searchQuery.value = '';
      searchController.clear();
    }
  }

  void onSearchChanged(String value) => searchQuery.value = value;
  void clearSearch() {
    searchQuery.value = '';
    searchController.clear();
  }

  Future<void> _initData() async {
    isLoading.value = true;
    try {
      schoolId = await PrefManager().readValue(key: PrefConst.schollId) ?? "";
      token = await PrefManager().readValue(key: PrefConst.token) ?? "";

      if (schoolId.trim().isEmpty) {
        AppSnackbar.apiError('SchoolId not found in storage');
        return;
      }

      // 🆕 Staff vs Teacher role check — PrefConst.RName == "schoolstaff"
      final role =
      ((await PrefManager().readValue(key: PrefConst.RName)) ?? "")
          .toString()
          .trim()
          .toLowerCase();
      isStaffLogin.value = role == "schoolstaff";
      debugPrint("👤 Role read: '$role' | isStaffLogin: ${isStaffLogin.value}");

      await fetchSessions();

      if (!isStaffLogin.value) {
        await fetchClassTeacherFilter(); // 🆕 teacher ke allowed classes le lo
      }

      await Future.wait(
          [fetchClasses(), fetchSections()]);
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchSessions() async {
    try {
      final res = await http.get(
        Uri.parse('${AppUrl.base_url}api/MasterApp/ViewSessionApp/$schoolId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        sessionList.clear();
        if (json['currentSession'] != null) {
          final cs = session_model.sListDdata(
            sessionId: json['currentSession']['currentSessionId'],
            session: json['currentSession']['currentSession'],
            action: json['currentSession']['action'],
            schoolId: json['currentSession']['schoolId'],
          );
          sessionList.add(cs);
          selectedSession.value = cs;
          session.value = cs.session ?? "";
        }
      } else {
        AppSnackbar.apiError('ViewSessionApp failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // 🆕 Logged-in teacher ke assigned classes fetch karo (access filter ke liye)
  Future<void> fetchClassTeacherFilter() async {
    try {
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      if (userId == null || userId.trim().isEmpty) {
        debugPrint("⚠️ userId empty — skipping class teacher filter fetch");
        return;
      }

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/ClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId)}',
      );

      final res = await http.get(
        url,
        headers: {
          'accept': '*/*',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('ClassTeacher status: ${res.statusCode}');
      debugPrint('ClassTeacher body: ${res.body}');

      if (res.statusCode == 200) {
        final jsonResponse = jsonDecode(res.body);
        final model = ClassTeacherFilterModel.fromJson(jsonResponse);

        classTeacherList.value = model.data ?? [];

        allowedClassNames.value = classTeacherList
            .map((e) => (e.className ?? '').trim().toLowerCase())
            .where((s) => s.isNotEmpty)
            .toList();

        // 🆕 Agar ClassTeacher API se class data mila, to matlab ye class teacher hai
        isClassTeacherLogin.value = classTeacherList.isNotEmpty;
      } else {
        AppSnackbar.apiError('ClassTeacher failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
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
        listDataa.value = classTeacherList.map((e) {
          return ListDataa.fromJson({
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
        }).toList();
        selectedClass.value = null;
      } catch (e, st) {
        AppSnackbar.apiError(e, stackTrace: st);
        listDataa.value = [];
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER — GetClassTeacher API (existing)
    try {
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      if (userId == null || userId.trim().isEmpty) {
        AppSnackbar.apiError('UserId not found in storage');
        return;
      }

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/GetClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId)}',
      );

      final res = await http.get(
        url,
        headers: {
          'accept': '*/*',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('GetClassTeacher status: ${res.statusCode}');
      debugPrint('GetClassTeacher body: ${res.body}');

      if (res.statusCode == 200) {
        final jsonResponse = jsonDecode(res.body);

        if (jsonResponse['data'] != null) {
          final List<dynamic> data = jsonResponse['data'] ?? [];

          // ❌ action filter hata diya — GetClassTeacher me action null aata hai
          listDataa.value = data.map((e) => ListDataa.fromJson(e)).toList();
          selectedClass.value = null;
        } else {
          listDataa.value = [];
          selectedClass.value = null;
        }
      } else {
        AppSnackbar.apiError('GetClassTeacher failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // 🔁 Staff-only path (no fallback)
  Future<void> _fetchClassesStaffApi() async {
    try {
      final url = Uri.parse("${AppUrl.base_url}api/MasterApp/ViewClass/$schoolId");
      final response = await http.get(url);

      debugPrint('ViewClass (staff) status: ${response.statusCode}');
      debugPrint('ViewClass (staff) body: ${response.body}');

      if (response.statusCode == 200) {
        final classItem = ClassItem.fromJson(jsonDecode(response.body));

        listDataa.value = classItem.listData
            ?.where((e) => e.action == "1")
            .toList() ?? [];
        selectedClass.value = null;
      } else {
        AppSnackbar.apiError('ViewClass (staff) failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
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

    // 2️⃣ CLASS TEACHER — SectionTeacher API, SectionForAttendanceModel se parse
    if (isClassTeacherLogin.value) {
      try {
        final userId = await PrefManager().readValue(key: PrefConst.Userid);

        if (userId == null || userId.trim().isEmpty) {
          AppSnackbar.apiError('UserId not found in storage');
          return;
        }

        final url = Uri.parse(
          '${AppUrl.base_url}api/TeacherApp/SectionTeacher'
              '?schoolId=${Uri.encodeComponent(schoolId)}'
              '&Session=${Uri.encodeComponent(session.value)}'
              '&userId=${Uri.encodeComponent(userId)}',
        );

        final res = await http.get(
          url,
          headers: {
            'accept': '*/*',
            'Content-Type': 'application/json',
          },
        );

        debugPrint('SectionTeacher status: ${res.statusCode}');
        debugPrint('SectionTeacher body: ${res.body}');

        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body);
          final model = SectionForAttendanceModel.fromJson(decoded);

          // ✅ existing ListDatta type me hi map kar rahe hai taaki screen untouched rahe
          sectionList.value = (model.data ?? []).map((e) {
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
          }).toList();

          selectedSection.value = null;
        } else {
          AppSnackbar.apiError('SectionTeacher failed: ${res.body}',
              statusCode: res.statusCode);
        }
      } catch (e, st) {
        AppSnackbar.apiError(e, stackTrace: st);
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER — GetSectionTeacher API
    try {
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      if (userId == null || userId.trim().isEmpty) {
        AppSnackbar.apiError('UserId not found in storage');
        return;
      }

      final url = Uri.parse(
        '${AppUrl.base_url}${AppUrl.getSectionTeacher}'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId)}',
      );

      final res = await http.get(
        url,
        headers: {
          'accept': '*/*',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('GetSectionTeacher status: ${res.statusCode}');
      debugPrint('GetSectionTeacher body: ${res.body}');

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List<dynamic> data = decoded['data'] ?? decoded['listData'] ?? [];
        sectionList.value = data.map((e) => ListDatta.fromJson(e)).toList();
        selectedSection.value = null;
      } else {
        AppSnackbar.apiError('GetSectionTeacher failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // 🔁 Staff-only path (no fallback)
  Future<void> _fetchSectionsStaffApi() async {
    try {
      final url =
      Uri.parse("${AppUrl.base_url}api/MasterApp/ViewSectionApp/$schoolId");
      final response = await http.get(url);

      debugPrint('ViewSectionApp (staff) status: ${response.statusCode}');
      debugPrint('ViewSectionApp (staff) body: ${response.body}');

      if (response.statusCode == 200) {
        final staffSections =
        (jsonDecode(response.body)['listData'] as List)
            .map((e) => stListData.fromJson(e))
            .toList();

        // ✅ existing ListDatta type me hi map kar rahe hai taaki screen untouched rahe
        sectionList.value = staffSections.map((e) {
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
        }).toList();

        selectedSection.value = null;
      } else {
        AppSnackbar.apiError('ViewSectionApp (staff) failed: ${response.body}',
            statusCode: response.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  void setSelectedSection(ListDatta? s) => selectedSection.value = s;
  void setSelectedClass(ListDataa? c) => selectedClass.value = c;
  void setSelectedSession(session_model.sListDdata? s) {
    selectedSession.value = s;
    session.value = s?.session ?? '';
  }

  bool _validateFilters() {
    if (schoolId.isEmpty) {
      AppSnackbar.error("School ID not found", title: 'Validation');
      return false;
    }
    if ((selectedSession.value?.session ?? "").isEmpty) {
      AppSnackbar.error("Please select a session", title: 'Validation');
      return false;
    }
    if (selectedClass.value?.classId == null ||
        selectedClass.value!.classId == 0) {
      AppSnackbar.error("Please select a class", title: 'Validation');
      return false;
    }
    if (selectedSection.value?.sectionId == null ||
        selectedSection.value!.sectionId == 0) {
      AppSnackbar.error("Please select a section", title: 'Validation');
      return false;
    }
    if (selectedRawDate.value.trim().isEmpty) {
      AppSnackbar.error("Please select a date", title: 'Validation');
      return false;
    }
    return true;
  }

  Future<void> viewStudent() async {
    if (!_validateFilters()) return;

    clearSearch();
    isSearching.value = false;
    isAttendanceAlreadyMarked.value = false;

    isLoading.value = true;
    students.clear();

    try {
      final url = Uri.parse(
          '${AppUrl.base_url}api/StudentApp/ViewStudentAttendenceApp');

      final body = {
        "session": selectedSession.value?.session ?? session.value,
        "classId": selectedClass.value?.classId,
        "sectionId": selectedSection.value?.sectionId,
        "date": selectedRawDate.value.trim(),
        "schoolId": schoolId,
      };

      debugPrint("🔹 viewStudent POST => $url");
      debugPrint("📦 Body => ${jsonEncode(body)}");

      final res = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      debugPrint("📥 Code => ${res.statusCode}");
      debugPrint("📥 Body => ${res.body}");

      if (res.statusCode == 200) {
        final parsed = attendencestudent.fromJson(jsonDecode(res.body));
        List<ListData> loaded = parsed.listData ?? [];

        // 🆕 sirf teacher ke assigned class ke students dikhao
        if (allowedClassNames.isNotEmpty) {
          loaded = loaded.where((s) {
            final cName = (s.className ?? '').trim().toLowerCase();
            return allowedClassNames.contains(cName);
          }).toList();
        }

        // ── FIX #4: Sirf tab already marked mano jab submitted key ho ──
        // Ya API se koi NON-default status aaya ho (Absent/WeekOff/Halfday)
        bool alreadyMarked = _submittedKeys.contains(_currentKey);

        if (!alreadyMarked && loaded.isNotEmpty) {
          // Sirf tab already-marked mano jab koi student Absent/WeekOff/Halfday ho
          // (agar sabka "Present" hai toh ye fresh list bhi ho sakti hai)
          alreadyMarked = loaded.any(
                (s) =>
            s.action == "Absent" ||
                s.action == "WeekOff" ||
                s.action == "Halfday",
          );
        }

        // ── Normalise action field ──────────────────────────────────────
        for (final s in loaded) {
          if (!validStatuses.contains(s.action ?? "")) {
            s.action = "Present";
          }
        }

        students.assignAll(loaded);
        isAttendanceAlreadyMarked.value = alreadyMarked;

        if (students.isEmpty) {
          _snack("Info", "No students found for selected filters",
              color: Colors.orange.shade600, icon: Icons.info_outline);
        } else if (alreadyMarked) {
          _snack(
            "Attendance Already Marked",
            "Attendance for this date has already been submitted.",
            color: Colors.blue.shade600,
            icon: Icons.event_available_rounded,
            duration: const Duration(seconds: 4),
          );
        } else {
          AppSnackbar.success(
            "${students.length} students loaded — select status & submit",
            title: "Students Loaded",
          );
        }
      } else {
        AppSnackbar.apiError('ViewStudentAttendenceApp failed: ${res.body}',
            statusCode: res.statusCode);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isLoading.value = false;
    }
  }

  // ── FIX #1 & #2: classId/sectionId properly set karo, date parse safely karo
  Future<bool> _saveOneStudent(ListData student) async {
    final String status = validStatuses.contains(student.action ?? "")
        ? student.action!
        : "Present";

    // FIX #1: Controller se classId/sectionId lo — model mein nahi hote
    final int classId =
        student.classId ?? selectedClass.value?.classId ?? 0;
    final int sectionId =
        student.sectionId ?? selectedSection.value?.sectionId ?? 0;

    // FIX #2: Date parse safely karo
    int month = DateTime.now().month;
    try {
      if (selectedRawDate.value.trim().isNotEmpty) {
        month = DateTime.parse(selectedRawDate.value.trim()).month;
      }
    } catch (_) {
      debugPrint("⚠️ Date parse error — using current month");
    }

    try {
      final url =
      Uri.parse('${AppUrl.base_url}api/StudentApp/SaveAttendenceApp');

      final body = <String, dynamic>{
        "studentId": student.studentID,
        "status": status,
        "months": month,
        "session": selectedSession.value?.session ?? session.value,
        "classId": classId,
        "sectionId": sectionId,
        "adate": selectedRawDate.value.trim(),
        "schoolId": schoolId,
        "userAttendance": "Admin",
      };

      debugPrint(
          "📤 [${student.studentName}] status=$status classId=$classId sectionId=$sectionId => ${jsonEncode(body)}");

      final res = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      debugPrint(
          "📥 Save [${student.studentID}] => ${res.statusCode} | ${res.body}");

      // FIX #3: Kuch APIs 201 ya 204 bhi deti hain success ke liye
      return res.statusCode == 200 ||
          res.statusCode == 201 ||
          res.statusCode == 204;
    } catch (e, st) {
      debugPrint("⚠️ Error saving [${student.studentID}]: $e\n$st");
      return false;
    }
  }

  // ── NEW: Ek particular student ki attendance individually save karne ke liye ──
  // Ye same _saveOneStudent() (same SaveAttendenceApp POST API) use karta hai,
  // sirf iss student ke liye — baaki students ko touch nahi karta.
  Future<void> saveSingleStudent(ListData student) async {
    if (!_validateFilters()) return;

    final id = student.studentID;

    if (id != null) {
      savingStudentIds.add(id);
      savingStudentIds.refresh();
    }

    try {
      final bool success = await _saveOneStudent(student);

      if (success) {
        AppSnackbar.success(
          "${student.studentName ?? 'Student'}'s attendance (${student.action ?? 'Present'}) saved successfully ✓",
          title: "Saved",
        );
      } else {
        AppSnackbar.apiError(
            'saveSingleStudent failed for studentId=${student.studentID} (${student.studentName})');
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      if (id != null) {
        savingStudentIds.remove(id);
        savingStudentIds.refresh();
      }
    }
  }

  Future<void> manageAttendance() async {
    if (!_validateFilters()) return;

    if (students.isEmpty) {
      AppSnackbar.error("No students loaded — tap 'Manage Attendance' first");
      return;
    }

    if (_submittedKeys.contains(_currentKey)) {
      _snack(
        "Already Submitted",
        "Attendance for this date is already marked.\nChange the date or class/section to submit again.",
        color: Colors.blue.shade600,
        icon: Icons.event_available_rounded,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    if (isSubmitting.value) return;
    isSubmitting.value = true;

    _snack(
      "Submitting…",
      "Saving attendance for ${students.length} students",
      color: Colors.teal.shade700,
      icon: Icons.cloud_upload_outlined,
      duration: const Duration(seconds: 2),
    );

    try {
      // FIX: Ek baar mein sab parallel mat karo — agar server rate limit kare
      // toh 5-5 ke batches mein bhejo
      final List<bool> results = [];
      const batchSize = 5;
      final studentList = students.toList();

      for (int i = 0; i < studentList.length; i += batchSize) {
        final batch = studentList.sublist(
          i,
          i + batchSize > studentList.length
              ? studentList.length
              : i + batchSize,
        );
        final batchResults = await Future.wait(batch.map(_saveOneStudent));
        results.addAll(batchResults);
        // Thoda ruko batches ke beech mein
        if (i + batchSize < studentList.length) {
          await Future.delayed(const Duration(milliseconds: 300));
        }
      }

      final int successCount = results.where((r) => r).length;
      final int failCount = results.where((r) => !r).length;

      if (failCount == 0) {
        _submittedKeys.add(_currentKey);
        isAttendanceAlreadyMarked.value = true;

        AppSnackbar.success(
          "Saved for all $successCount students successfully ✓",
          title: "Attendance Submitted",
        );
        await Future.delayed(const Duration(milliseconds: 900));
        Get.back();
      } else if (successCount > 0) {
        _snack(
          "Partial Success",
          "$successCount saved, $failCount failed — please retry",
          color: Colors.orange.shade600,
          icon: Icons.warning_amber_rounded,
        );
      } else {
        AppSnackbar.apiError(
            'manageAttendance: all $failCount saves failed (see logs above)');
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isSubmitting.value = false;
    }
  }

  void _snack(
      String title,
      String message, {
        Color? color,
        IconData? icon,
        Duration duration = const Duration(seconds: 3),
      }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: color ?? Colors.teal.shade700,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
      borderRadius: 14,
      margin: const EdgeInsets.all(12),
      duration: duration,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
      icon: icon != null ? Icon(icon, color: Colors.white, size: 24) : null,
    );
  }
}