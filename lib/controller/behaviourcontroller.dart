import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/Daycaremodel.dart';
import '../models/activitystudentmodel.dart';
import '../models/behaviourmodel.dart';
import '../models/pre school student teach stu filter api model.dart';
import '../models/stationary_action1.dart';
import '../res/app_url.dart';
import '../infrastructures/routes/page_constants.dart';
import '../models/classmodel.dart' show ClassItem, ListDataa;
import '../models/sectionmodel.dart'; // 🆕 ListDatta
import '../models/new model teacher section attendance.dart'; // 🆕 SectionForAttendanceModel
import '../models/viewsectionmodel.dart'; // 🆕 stListData
import '../utils/app_snackbar.dart'; // 🆕 ADDED: common snackbar

// ── EXTENSIONS USING EXPANDO TO DYNAMICALLY ADD FIELDS WITHOUT ALTERING THE MODEL FILES ──
extension DataClassFields on Data {
  static final _classIds = Expando<int>();
  static final _classNames = Expando<String>();
  static final _sectionIds = Expando<int>(); // 🆕
  static final _sectionNames = Expando<String>(); // 🆕

  int? get classId => _classIds[this];
  set classId(int? value) => _classIds[this] = value;

  String? get className => _classNames[this];
  set className(String? value) => _classNames[this] = value;

  // 🆕 Section
  int? get sectionId => _sectionIds[this];
  set sectionId(int? value) => _sectionIds[this] = value;

  String? get sectionName => _sectionNames[this];
  set sectionName(String? value) => _sectionNames[this] = value;
}

class Behaviourcontroller extends GetxController {
  // ✅ HOST (ek hi jagah)
  static const String _host = "https://playschool.edubloom.in";
  // static const String _host = "https://playschool.edubloom.in"; // PRODUCTION

  RxString selecttype = "".obs;

  var classes = <ClassItem>[].obs;
  var listDataa = <ListDataa>[].obs;
  var selectedClass = Rx<ListDataa?>(null);

  // ── Multiple class selection (mirrors NotificationController /
  // Mealcontroller pattern) ──
  RxList<ListDataa> selectedClasses = <ListDataa>[].obs;

  // 🆕 Section list + multiple section selection (class jaisa hi)
  var sectionList = <ListDatta>[].obs;
  RxList<ListDatta> selectedSections = <ListDatta>[].obs;
  var isSectionLoading = false.obs;

  RxList<Data> selectedStudent = <Data>[].obs;
  RxList<int> selectedStudentIds = <int>[].obs;

  // ── This is the list actually shown in the student picker. It is
  // recomputed from _allStudents whenever the type or the selected
  // class(es)/section(s) change. ──
  RxList<Data> studentList = <Data>[].obs;

  // ── Full unfiltered student list for the currently selected type.
  // Pre School: filtered down into `studentList` based on
  // `selectedClasses` + `selectedSections`. Day Care: copied into
  // `studentList` as-is (no class concept for Day Care). ──
  final RxList<Data> _allStudents = <Data>[].obs;

  TextEditingController activityController = TextEditingController();

  RxString fromTime = "".obs;
  RxString toTime = "".obs;
  var isLoading = true.obs;
  var schoolId = "".obs;
  var session = "".obs;

  // 🆕 NEW: post chal raha hai ya nahi (double tap rokne ke liye)
  var isPosting = false.obs;

  // 🆕 NEW: last post error message (agar chahiye to snackbar me dikha sakte ho)
  String lastError = "";

  // 🆕 NEW: userId + roleName (GET aur POST dono me chahiye)
  var userId = "".obs;
  var roleName = "".obs;

  var isStaffLogin = false.obs;
  var isClassTeacherLogin = false.obs;
  var classTeacherList = <ClassTeacherFilterData>[].obs;

  bool get isPreSchool => selecttype.value == "Pre School";

  // -----------------------
  // VIEW ACTIVITY LIST
  // -----------------------
  RxList<beData> activityList = <beData>[].obs;

  // ── search box on the "View Behaviour" tab. Filters by student
  // name, class, section, date, or the behaviour text (the card heading). ──
  RxString searchQuery = "".obs;

  List<beData> get filteredActivityList {
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return activityList;
    return activityList.where((act) {
      final name = (act.studentName ?? "").toLowerCase();
      final className = (act.className ?? "").toLowerCase();
      final sectionName = (act.sectionName ?? "").toLowerCase();
      final date = (act.createDate ?? "").toLowerCase();
      final text = (act.behaviour ?? "").toLowerCase();
      return name.contains(q) ||
          className.contains(q) ||
          sectionName.contains(q) ||
          date.contains(q) ||
          text.contains(q);
    }).toList();
  }

  @override
  void onInit() async {
    super.onInit();

    schoolId.value = await PrefManager().readValue(key: PrefConst.schollId) ?? "";
    session.value = await PrefManager().readValue(key: PrefConst.session) ?? "";

    // 🆕 NEW: userId + roleName prefs se (API ko original value chahiye,
    // lowercase nahi)
    userId.value = await PrefManager().readValue(key: PrefConst.Userid) ?? "";
    final rawRole = ((await PrefManager().readValue(key: PrefConst.RName)) ?? "")
        .toString()
        .trim();
    roleName.value = rawRole;

    // 🆕 Staff vs Teacher role check — PrefConst.RName == "schoolstaff"
    // (identical detection to NotificationController.onInit).
    final role = rawRole.toLowerCase();
    isStaffLogin.value = role == "schoolstaff";
    debugPrint("👤 Role read: '$role' | isStaffLogin: ${isStaffLogin.value}");

    // 🆕 Activity list parallel me load hone do — classes ko block na kare
    fetchActivityList(); // Load view activity on screen open

    if (isStaffLogin.value) {
      // 🟢 STAFF — direct staff API
      await fetchClasses();
      await fetchSections(); // 🆕
    } else {
      // 🟡 TEACHER — pehle ClassTeacher filter check, phir uske hisaab se class
      await fetchClassTeacherFilter();
      await fetchClasses(); // 🆕 await added
      await fetchSections(); // 🆕
    }

    // ── NOTE: students are no longer fetched unconditionally here.
    // Student list now depends on the selected Student Type — see
    // onTypeChanged(). ──
  }

  // 🆕 NEW: classId ke basis pe duplicate classes hatata hai
  // (ClassTeacher API ne LKG 2 baar bheja tha)
  List<ListDataa> _dedupeClasses(List<ListDataa> input) {
    final seen = <Object?>{};
    return input.where((c) => seen.add(c.classId)).toList();
  }

  // 🆕 sectionId ke basis pe duplicate sections hatata hai
  List<ListDatta> _dedupeSections(List<ListDatta> input) {
    final seen = <String>{};
    return input.where((s) => seen.add(s.sectionId.toString())).toList();
  }

  // 🆕 3-way class fetch: Staff -> existing ViewClass API | Class Teacher ->
  // ClassTeacher API | Normal Teacher -> GetClassTeacher API | fallback ->
  // existing (staff) API. Mirrors NotificationController.fetchClasses()
  // exactly, adapted to this controller's `listDataa` / `selectedClasses`
  // field names
  Future<void> fetchClasses() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchClassesStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER — assigned classes ClassTeacher API se hi
    if (isClassTeacherLogin.value && classTeacherList.isNotEmpty) {
      try {
        final mapped = classTeacherList.map((e) {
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
        // 🆕 duplicates hatao
        listDataa.value = _dedupeClasses(mapped);
      } catch (e, stack) {
        debugPrint("⚠️ Error mapping ClassTeacher classes: $e");
        listDataa.value = [];
        // 🆕 ADDED: user ko "Something went wrong", console me asli error
        AppSnackbar.apiError(e, stackTrace: stack);
      } finally {
        // 🆕 FIX: loader band karna zaroori hai (pehle yahan missing tha,
        // isliye chips ki jagah loader ghumta rehta tha)
        isLoading(false);
      }

      // Reset selection so dropdown/chips show a clean state.
      selectedClass.value = null;
      selectedClasses.clear();

      // if (listDataa.isEmpty) {
      //   debugPrint("↩️ ClassTeacher classes empty — falling back to staff API");
      //   await _fetchClassesStaffApi();
      // }
      return;
    }

    // 3️⃣ NORMAL TEACHER — GetClassTeacher API
    try {
      isLoading(true);
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/GetClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId.value)}'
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

      debugPrint('GetClassTeacher status: ${response.statusCode}');
      debugPrint('GetClassTeacher body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final data = jsonResponse['data'] as List<dynamic>? ?? [];

        // 🆕 duplicates hatao
        listDataa.value =
            _dedupeClasses(data.map((e) => ListDataa.fromJson(e)).toList());
      } else {
        listDataa.value = [];
        // 🆕 ADDED: user ko "Something went wrong", console me asli error
        AppSnackbar.apiError(
          "GetClassTeacher failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("⚠️ Error fetching GetClassTeacher classes: $e");
      listDataa.value = [];
      // 🆕 ADDED: user ko "Something went wrong", console me asli error
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      isLoading(false);
    }

    selectedClass.value = null;
    selectedClasses.clear();

    // if (listDataa.isEmpty) {
    //   debugPrint("↩️ GetClassTeacher classes empty — falling back to staff API");
    //   await _fetchClassesStaffApi();
    // }
  }

  // 🔁 Ye wahi ViewClass API hai — Staff ke liye main path, Teacher ke liye
  // fallback. (Was the original fetchClasses() body.)
  Future<void> _fetchClassesStaffApi() async {
    try {
      isLoading(true);

      final res = await http.get(
        Uri.parse('${AppUrl.base_url}api/MasterApp/ViewClass/${schoolId.value}'),
      );

      if (res.statusCode == 200) {
        final parsed = ClassItem.fromJson(jsonDecode(res.body));

        // Filter the listData to include only classes where action == "1"
        // 🆕 + duplicates hatao
        listDataa.value = _dedupeClasses(parsed.listData
            ?.where((e) => e.action == "1")
            .toList() ?? []);
      } else {
        listDataa.value = [];
        // 🆕 ADDED: user ko "Something went wrong", console me asli error
        AppSnackbar.apiError(
          "ViewClass failed: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("Error fetching classes: $e");
      // 🆕 ADDED: user ko "Something went wrong", console me asli error
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      isLoading(false);
    }

    // Set empty selection so dropdown/chips show a clean state.
    selectedClass.value = null;
    selectedClasses.clear();
  }

  // 🆕 Logged-in teacher ke assigned classes fetch karo (Notification wala
  // hi logic) — sets isClassTeacherLogin so fetchClasses() knows which
  // branch to take.
  Future<void> fetchClassTeacherFilter() async {
    try {
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      if (userId == null || userId.trim().isEmpty) {
        debugPrint("⚠️ userId empty — skipping class teacher filter fetch");
        return;
      }

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/ClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId.value)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId)}',
      );

      final response = await http.get(
        url,
        headers: {
          'accept': '*/*',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('ClassTeacher status: ${response.statusCode}');
      debugPrint('ClassTeacher body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final model = ClassTeacherFilterModel.fromJson(jsonResponse);

        classTeacherList.value = model.data ?? [];

        // 🆕 Agar ClassTeacher API se class data mila, to matlab ye class
        // teacher hai
        isClassTeacherLogin.value = classTeacherList.isNotEmpty;
      }
    } catch (e, stack) {
      debugPrint("Error loading ClassTeacher filter: $e");
      // 🆕 ADDED: user ko "Something went wrong", console me asli error
      AppSnackbar.apiError(e, stackTrace: stack);
    }
  }

  // ======================================================
  // 🆕 SECTIONS (3-way access logic)
  // 1️⃣ STAFF -> ViewSectionApp | 2️⃣ CLASS TEACHER -> SectionTeacher
  // | 3️⃣ NORMAL TEACHER -> GetSectionTeacher
  // ======================================================
  Future<void> fetchSections() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchSectionsStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER
    if (isClassTeacherLogin.value) {
      try {
        isSectionLoading(true);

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
        debugPrint('SectionTeacher body: ${res.body}');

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
        } else {
          sectionList.value = [];
          AppSnackbar.apiError(
            "SectionTeacher failed: ${res.statusCode}",
            statusCode: res.statusCode,
          );
        }
      } catch (e, stack) {
        sectionList.value = [];
        AppSnackbar.apiError(e, stackTrace: stack);
      } finally {
        isSectionLoading(false);
      }
      selectedSections.clear();
      return;
    }

    // 3️⃣ NORMAL TEACHER
    try {
      isSectionLoading(true);

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/GetSectionTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId.value)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId.value)}',
      );

      final response = await http.get(
        url,
        headers: {'accept': '*/*', 'Content-Type': 'application/json'},
      );

      debugPrint('GetSectionTeacher status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> data =
            decoded['data'] ?? decoded['listData'] ?? [];
        sectionList.value =
            _dedupeSections(data.map((e) => ListDatta.fromJson(e)).toList());
      } else {
        sectionList.value = [];
        AppSnackbar.apiError(
          "GetSectionTeacher failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      sectionList.value = [];
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      isSectionLoading(false);
    }
    selectedSections.clear();
  }

  Future<void> _fetchSectionsStaffApi() async {
    try {
      isSectionLoading(true);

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
      } else {
        sectionList.value = [];
        AppSnackbar.apiError(
          "ViewSectionApp failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      sectionList.value = [];
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      isSectionLoading(false);
    }
    selectedSections.clear();
  }

  // Function to set selected class
  void setSelectedClass(ListDataa? studentClassId) {
    selectedClass.value = studentClassId;
  }

  // ── Toggle a class in/out of the multi-selection (mirrors
  // NotificationController.toggleClassSelection) ──
  void toggleClassSelection(ListDataa classItem) {
    final exists =
    selectedClasses.any((c) => c.classId == classItem.classId);
    if (exists) {
      selectedClasses.removeWhere((c) => c.classId == classItem.classId);
    } else {
      selectedClasses.add(classItem);
    }
    // ── Re-apply the class filter to the student list every time the
    // class selection changes. Only meaningful for Pre School. ──
    _applyClassFilter();
  }

  // ── Clears all selected classes and re-applies the filter.
  // Use this from the view's "Clear" button instead of clearing
  // selectedClasses directly, so studentList stays in sync. ──
  void clearSelectedClasses() {
    selectedClasses.clear();
    _applyClassFilter();
  }

  // 🆕 Toggle a section in/out of the multi-selection
  void toggleSectionSelection(ListDatta sectionItem) {
    final id = sectionItem.sectionId.toString();
    final exists = selectedSections.any((s) => s.sectionId.toString() == id);
    if (exists) {
      selectedSections.removeWhere((s) => s.sectionId.toString() == id);
    } else {
      selectedSections.add(sectionItem);
    }
    _applyClassFilter();
  }

  // 🆕 Clears all selected sections and re-applies the filter
  void clearSelectedSections() {
    selectedSections.clear();
    _applyClassFilter();
  }

  // ── Comma separated selected class ids (mirrors
  // NotificationController.getSelectedClassIds) ──
  String getSelectedClassIds() {
    return selectedClasses
        .map((classItem) => classItem.classId.toString())
        .join(',');
  }

  // -----------------------
  // STUDENT TYPE CHANGE (mirrors Mealcontroller's type dropdown
  // onChanged: resets students/classes and fetches the right list) ──
  // -----------------------
  void onTypeChanged(String value) {
    // 🆕 Same type dobara select hua aur data already loaded hai → skip
    if (selecttype.value == value && _allStudents.isNotEmpty) return;

    selecttype.value = value;

    // Reset student, class & section selection whenever type changes
    selectedStudent.clear();
    selectedStudentIds.clear();
    studentList.clear();
    _allStudents.clear();
    selectedClasses.clear();
    selectedSections.clear(); // 🆕
    selectedClass.value = null;

    if (value == "Day Care") {
      _fetchDaycareStudents();
    } else {
      // Pre School — class list should already be loaded from onInit,
      // but refresh in case it hasn't loaded yet / school changed.
      if (listDataa.isEmpty && !isLoading.value) {
        fetchClasses();
      }
      if (sectionList.isEmpty && !isSectionLoading.value) {
        fetchSections(); // 🆕
      }
      fetchStudents();
    }
  }

  // ✅ Day Care students — mirrors Mealcontroller._fetchDaycareStudents
  // word for word (same endpoint, same mapping into Data).
  Future<void> _fetchDaycareStudents() async {
    const apiPath =
        "api/DaycareFeePaymentApp/ViewDaycareFeeStudentApp";
    final url = Uri.parse("$_host/$apiPath");

    final body = jsonEncode({
      "session": session.value,
      "schoolId": schoolId.value,
    });

    debugPrint("📥 Day Care Students POST => $url");
    debugPrint("📦 Body => $body");

    try {
      final res = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      debugPrint("Day Care STATUS: ${res.statusCode}");
      debugPrint("Day Care BODY: ${res.body}");

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);
        final parsed = DaycareStudentModel.fromJson(jsonBody);
        final list = parsed.listData ?? [];

        // ✅ ListdData.studentID → Data.studentId (capital ID fix)
        _allStudents.value = list.map((s) {
          return Data(
            studentId: s.studentID ?? 0,       // ← capital ID
            studentName: s.studentName ?? "Unknown",
          );
        }).toList();

        // Day Care has no class concept — show list as-is.
        studentList.value = List<Data>.from(_allStudents);

        debugPrint("✅ Day Care students loaded: ${studentList.length}");

        final zeroIds = studentList.where((s) => (s.studentId ?? 0) == 0).length;
        if (zeroIds > 0) {
          debugPrint("⚠️ $zeroIds students have studentId=0");
        }
      } else {
        // 🆕 CHANGED: raw message nahi, sirf "Something went wrong" dikhega
        AppSnackbar.apiError(
          "Unable to load Day Care students: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("❌ Day Care fetch error => $e");
      // 🆕 CHANGED: user ko "Something went wrong", console me asli error
      AppSnackbar.apiError(e, stackTrace: stack);
    }
  }

  // ✅ Pre School students — api/StudentApp/GetAllStudentAsynsApp
  // (POST, same endpoint & body shape as StudentController.fetchVStudents()).
  // Returns classId/className/sectionId/sectionName per student, so
  // class + section based filtering works.
  Future<void> fetchStudents() async {
    final url = Uri.parse('${AppUrl.base_url}api/StudentApp/GetAllStudentAsynsApp');

    final body = {
      "schoolId": schoolId.value,
      "currentSession": session.value,
    };

    debugPrint("📥 Pre School Students POST => $url");
    debugPrint("📦 Body => ${jsonEncode(body)}");

    try {
      final res = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      debugPrint("Pre School Students STATUS: ${res.statusCode}");

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);
        final parsed = StudentModel.fromJson(jsonBody);
        final list = parsed.data ?? [];

        // Map StudentData (student_model.dart) → Data (this controller's
        // student type), carrying class/section across so
        // _applyClassFilter() has something real to filter on.
        _allStudents.value = list.map((s) {
          final d = Data(
            studentId: s.studentID ?? 0,
            studentName: s.studentName ?? "Unknown",
          );
          d.classId = s.classId;
          d.className = s.className;
          d.sectionId = s.sectionId; // 🆕
          d.sectionName = s.sectionName; // 🆕
          return d;
        }).toList();

        debugPrint("✅ Pre School students loaded: ${_allStudents.length}");
        debugPrint(
            "Parsed class/section per student: ${_allStudents.map((s) => '${s.studentName}=class:${s.classId},sec:${s.sectionId}').toList()}");

        // Apply whatever class/section filter is currently selected.
        _applyClassFilter();
      } else {
        // 🆕 CHANGED: raw message nahi, sirf "Something went wrong" dikhega
        AppSnackbar.apiError(
          "Unable to load students: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("❌ Pre School fetch error => $e");
      // 🆕 CHANGED: user ko "Something went wrong", console me asli error
      AppSnackbar.apiError(e, stackTrace: stack);
    }
  }

  String _norm(String? s) =>
      (s ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  // ── Recomputes `studentList` from `_allStudents` based on the
  // current type + selected class(es) + selected section(s).
  // Pre School: jab tak class AND section dono select na ho, list khali.
  // Dono select hone par sirf wahi students jo selected class aur
  // selected section me hain. Day Care: full list. ──
  void _applyClassFilter() {
    if (selecttype.value == "Pre School") {
      if (selectedClasses.isEmpty || selectedSections.isEmpty) {
        studentList.value = <Data>[];
      } else {
        final classIds = selectedClasses.map((c) => c.classId.toString()).toSet();
        final classNames = selectedClasses.map((c) => _norm(c.className)).toSet();
        final secIds = selectedSections.map((s) => s.sectionId.toString()).toSet();
        final secNames = selectedSections.map((s) => _norm(s.section)).toSet();

        studentList.value = _allStudents.where((s) {
          final classMatch =
              (s.classId != null && classIds.contains(s.classId.toString())) ||
                  classNames.contains(_norm(s.className));
          final sectionMatch =
              (s.sectionId != null && secIds.contains(s.sectionId.toString())) ||
                  secNames.contains(_norm(s.sectionName));
          return classMatch && sectionMatch;
        }).toList();

        // 🔍 DEBUG
        debugPrint(
            "🔍 Filtering by classIds=$classIds sectionIds=$secIds → matched ${studentList.length} of ${_allStudents.length} students");
      }
    } else {
      studentList.value = List<Data>.from(_allStudents);
    }

    // Drop any previously selected students that fell out of the
    // now-visible list (e.g. class/section filter changed).
    selectedStudent.removeWhere((s) => !studentList.contains(s));
    selectedStudentIds.value =
        selectedStudent.map((s) => s.studentId!).toList();
  }

  // -----------------------
  // FETCH ALL ACTIVITIES (VIEW ACTIVITY)
  // 🆕 UPDATED URL: ...GetAllBehaviourAsyncApp?schoolId=..&session=..&UserId=..&RoleName=..
  // -----------------------
  Future<void> fetchActivityList() async {
    final url =
        "$_host/api/DailyActiviesApp/GetAllBehaviourAsyncApp"
        "?schoolId=${schoolId.value}&session=${session.value}"
        "&UserId=${userId.value}&RoleName=${roleName.value}";

    debugPrint("Fetching All Activities: $url");

    // 🆕 ADDED: try/catch — pehle yahan koi error handling nahi thi,
    // isliye internet na hone par raw exception bahar aa jata tha
    try {
      final res = await http.get(Uri.parse(url));
      debugPrint("Behaviour GET STATUS: ${res.statusCode}");
      debugPrint("Behaviour GET BODY: ${res.body}"); // 🆕 ADDED: GET ka asli response dekhne ke liye

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);

        if (jsonBody["data"] != null) {
          // class / section ab beData.fromJson khud padhta hai
          activityList.value = (jsonBody["data"] as List)
              .map((e) => beData.fromJson(e))
              .toList();
          debugPrint("✅ Behaviour activities parsed: ${activityList.length}"); // 🆕 ADDED
        } else {
          // data null aaya to purani list screen par na rahe
          activityList.clear();
        }
      } else {
        // 🆕 ADDED: user ko "Something went wrong", console me asli error
        AppSnackbar.apiError(
          "Behaviour GET failed: ${res.statusCode}",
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
    }
  }

  // ── clear the "Add Behaviour" form after a successful post ──
  void resetForm() {
    activityController.clear();
    fromTime.value = "";
    toTime.value = "";
    selectedStudent.clear();
    selectedStudentIds.clear();
    selectedClasses.clear();
    selectedSections.clear(); // 🆕
    selectedClass.value = null;
    // Class/section filter cleared → studentList refresh
    _applyClassFilter();
  }

  // 🆕 NEW: "hh:mm a" (e.g. "10:00 AM") ko 24-hour "HH:mm" (e.g. "10:00")
  // me convert karta hai, jaisa API body me expected hai.
  String _to24h(String timeStr) {
    try {
      final parsed = DateFormat("hh:mm a").parse(timeStr);
      return DateFormat("HH:mm").format(parsed);
    } catch (e) {
      debugPrint("⚠️ Time parse failed for '$timeStr' => $e");
      return timeStr;
    }
  }

  // -----------------------


  Future<bool> postActivityToApi(List<int> studentIds) async {
    if (isPosting.value) return false; // already chal raha hai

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

    isPosting.value = true;
    lastError = "";

    const url = "$_host/api/DailyActiviesApp/PostBehaviourApp";

    bool allSuccess = true;  // Track if all requests are successful

    // Loop ke beech selection se hatayenge, isliye list ki copy par chalo
    final ids = List<int>.from(studentIds);

    try {
      // 🆕 24-hour "HH:mm" format (API body me yahi expected hai)
      final from24 = _to24h(fromTime.value);
      final to24 = _to24h(toTime.value);

      final nowIso = DateTime.now().toUtc().toIso8601String();

      for (int studentId in ids) {
        // 🆕 is student ki class / section (Pre School me)
        Data? stu;
        for (final s in _allStudents) {
          if (s.studentId == studentId) {
            stu = s;
            break;
          }
        }

        final body = {
          "behaviourId": 0,
          "behaviour": activityController.text,
          "fromTime": from24,
          "toTime": to24,
          "action": "1",
          "createDate": nowIso,
          "updateDate": nowIso,
          "createBy": userId.value, // 🆕 CHANGED: pehle "" tha
          "updateBy": userId.value, // 🆕 CHANGED: pehle "" tha
          "schoolId": schoolId.value,
          "studentId": studentId,
          "admissionNo": "",
          "startTime": from24,
          "endTime": to24,
          "session": session.value,
          "userId": int.tryParse(userId.value) ?? 0,   // 🆕 NEW
          "roleName": roleName.value,                  // 🆕 NEW
          // 🆕 CLASS / SECTION (className / sectionName ab nahi bhejna)
          "classId": isPreSchool ? (stu?.classId ?? 0) : 0,
          "sectionId": isPreSchool ? (stu?.sectionId ?? 0) : 0,
        };

        bool studentOk = false;

        // 🆕 max 2 attempts per student
        for (int attempt = 1; attempt <= 2; attempt++) {
          debugPrint("📤 POST Behaviour (attempt $attempt) => $url");
          debugPrint("📦 Body => ${jsonEncode(body)}");

          try {
            final res = await http.post(
              Uri.parse(url),
              headers: {"Content-Type": "application/json"},
              body: jsonEncode(body),
            );

            debugPrint("Behaviour POST STATUS: ${res.statusCode}");
            debugPrint("Behaviour POST BODY: ${res.body}");

            if (res.statusCode == 200) {
              Map<String, dynamic>? json;
              try {
                json = jsonDecode(res.body) as Map<String, dynamic>;
              } catch (_) {
                json = null;
              }

              final code = json?['statusCode'];
              // success: body nahi mila / isSuccess != false / 409 duplicate
              final ok = json == null ||
                  json['isSuccess'] != false ||
                  code == 409;

              if (ok) {
                debugPrint("✔ Behaviour posted for student $studentId");
                studentOk = true;
              } else {
                // server ne clearly reject kiya (validation etc.) — retry nahi
                lastError = json['messages']?.toString() ?? "";
                debugPrint("❌ Rejected for student $studentId → $lastError");
              }
              break;
            } else {
              // 500 etc. → retry
              lastError = "Server error ${res.statusCode}";
              debugPrint("❌ Failed for student $studentId → ${res.body}");
            }
          } catch (e) {
            lastError = e.toString();
            debugPrint("❌ Exception while posting for student $studentId → $e");
          }
        }

        if (studentOk) {
          // Save ho gaya — selection se hata do (retry par duplicate na bane)
          selectedStudent.removeWhere((s) => s.studentId == studentId);
          selectedStudentIds.remove(studentId);
        } else {
          allSuccess = false;  // Set false if any student failed
        }
      }

      if (allSuccess) {
        await fetchActivityList();
        resetForm();
        Get.offNamed(RouteName.behaviour);
      } else {
        await fetchActivityList();
        AppSnackbar.apiError(
          lastError.isEmpty ? "Failed to post Behaviour" : lastError,
        );
      }
    } finally {
      isPosting.value = false;
    }

    return allSuccess;  // Return true if all requests were successful
  }
}