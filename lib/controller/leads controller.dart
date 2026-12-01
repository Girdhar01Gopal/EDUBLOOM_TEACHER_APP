import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/class_list_model.dart';
import '../models/classmodel.dart';
import '../models/lead_source_type_model.dart';
import '../models/leads follow up model.dart';
import '../models/leads model.dart';
import '../models/leads status model.dart';
import '../models/pre school student teach stu filter api model.dart';
import '../res/app_url.dart';
import '../utils/app_snackbar.dart';
import 'student_controller.dart' hide ClassItem; // ClassTeacherFilterModel / ClassTeacherFilterData

class LeadsController extends GetxController {
  String schoolId = "";
  String session = "";
  String userName = "";
  String userId = "";
  String token = "";

  static const _headers = {"Content-Type": "application/json"};

  // ── Role detection (same logic as Parent Id screen) ────────────────────
  final isStaffLogin = false.obs; // "schoolstaff" role
  final isClassTeacherLogin = false.obs; // ClassTeacher API returned data
  final classTeacherList = <ClassTeacherFilterData>[].obs;

  // ── Dropdown data ──────────────────────────────────────────────────────
  final classList = <ClassData>[].obs;
  final sourceTypeList = <LeadSourceType>[].obs;
  final followUpByList = <LeadFollowUpBy>[].obs;
  final statusList = <LeadStatus>[].obs;

  // ── Add Lead form state ────────────────────────────────────────────────
  final selectedClassId = RxnInt();
  final childNameController = TextEditingController();
  final parentsNameController = TextEditingController();
  final emailController = TextEditingController();
  final mobileNoController = TextEditingController();
  final contactNoController = TextEditingController();
  final ageController = TextEditingController();
  final leadNoController = TextEditingController();
  final detailsEnquiryController = TextEditingController();
  final selectedDob = Rx<DateTime?>(null);

  final selectedSourceType = Rx<String?>(null);
  final selectedFollowUpby = Rx<String?>(null);
  final followUpNameController = TextEditingController();
  final selectedDateFollowUp = Rx<DateTime?>(null);
  final followUpActionController = TextEditingController();
  final followUpDetailsController = TextEditingController();
  final selectedStatus = Rx<String?>(null);

  /// 0 = Add mode, otherwise leadId of the lead being edited
  final editingLeadId = 0.obs;
  Lead? _editingLead;

  final isSaving = false.obs;
  final isFormLoading = false.obs;

  // ── View Leads state ───────────────────────────────────────────────────
  final leadsList = <Lead>[].obs;
  final isListLoading = false.obs;
  final searchController = TextEditingController();
  final searchText = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  @override
  void onClose() {
    childNameController.dispose();
    parentsNameController.dispose();
    emailController.dispose();
    mobileNoController.dispose();
    contactNoController.dispose();
    ageController.dispose();
    leadNoController.dispose();
    detailsEnquiryController.dispose();
    followUpNameController.dispose();
    followUpActionController.dispose();
    followUpDetailsController.dispose();
    searchController.dispose();
    super.onClose();
  }

  Future<String> _pref(String key) async {
    final v = await PrefManager().readValue(key: key);
    return v?.toString() ?? "";
  }

  Future<void> _init() async {
    schoolId = await _pref(PrefConst.schollId);
    session = await _pref(PrefConst.session);
    userId = await _pref(PrefConst.Userid);
    token = await _pref(PrefConst.token);
    final name = await _pref(PrefConst.UserName);
    userName = name.trim().isEmpty ? "" : name;

    if (schoolId.trim().isEmpty) {
      AppSnackbar.error("SchoolId is missing.");
      return;
    }

    isFormLoading(true);
    try {
      // Teacher APIs need the current session, so fetch it first.
      await _fetchCurrentSession();
      await Future.wait([
        fetchClasses(),
        fetchSourceTypes(),
        fetchFollowUpBy(),
        fetchStatuses(),
        fetchLeads(),
      ]);
    } finally {
      isFormLoading(false);
    }
  }

  bool _looksLikeHtml(String body) => body.trimLeft().startsWith('<');

  void _showNotAvailable() {
    AppSnackbar.error(
      "Leads is not available on this server yet.",
      title: "Not available",
    );
  }

  // ───────────────── CURRENT SESSION ─────────────────
  Future<void> _fetchCurrentSession() async {
    try {
      final res = await http.get(
        Uri.parse('${AppUrl.base_url}api/MasterApp/ViewSessionApp/$schoolId'),
        headers: _headers,
      );
      if (res.statusCode == 200 && !_looksLikeHtml(res.body)) {
        final decoded = jsonDecode(res.body);
        final cs = decoded is Map ? decoded['currentSession'] : null;
        final name = cs is Map ? cs['currentSession']?.toString() : null;
        if (name != null && name.trim().isNotEmpty) {
          session = name;
        }
      }
    } catch (e) {
      debugPrint("[Leads] fetchCurrentSession error: $e");
    }
  }

  // ───────────────── CLASSES (3-way, same as Parent Id) ─────────────────
  // 1. STAFF          -> ViewClass API
  // 2. CLASS TEACHER  -> ClassTeacher API
  // 3. NORMAL TEACHER -> GetClassTeacher API
  int classIdOf(ClassData c) => int.tryParse(c.classId.toString()) ?? 0;

  /// Unique (classId, className) pairs for the dropdown.
  List<MapEntry<int, String>> get classOptions {
    final seen = <int>{};
    final out = <MapEntry<int, String>>[];
    for (final c in classList) {
      final id = classIdOf(c);
      if (seen.add(id)) out.add(MapEntry(id, c.className.toString()));
    }
    return out;
  }

  String? classNameOf(int? id) {
    if (id == null) return null;
    for (final o in classOptions) {
      if (o.key == id) return o.value;
    }
    return null;
  }

  Future<void> fetchClasses() async {
    try {
      final role = (await _pref(PrefConst.RName)).trim().toLowerCase();
      isStaffLogin.value = role == "schoolstaff";
      debugPrint("[Leads] role: '$role' | isStaffLogin: ${isStaffLogin.value}");

      isClassTeacherLogin.value = false;
      classTeacherList.value = [];

      if (!isStaffLogin.value) {
        await _fetchClassTeacherFilter();
      }

      // 1. STAFF
      if (isStaffLogin.value) {
        await _fetchClassesStaffApi();
        return;
      }

      // 2. CLASS TEACHER
      if (isClassTeacherLogin.value && classTeacherList.isNotEmpty) {
        classList.value = classTeacherList.map((e) {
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
        }).toList();
        return;
      }

      // 3. NORMAL TEACHER
      await _fetchClassesNormalTeacherApi();
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  Future<void> _fetchClassTeacherFilter() async {
    try {
      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/ClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session)}'
            '&userId=${Uri.encodeComponent(userId)}',
      );

      final res = await http.get(
        url,
        headers: {'accept': '*/*', 'Content-Type': 'application/json'},
      );

      debugPrint('[Leads] ClassTeacher status: ${res.statusCode}');

      if (res.statusCode == 200 && !_looksLikeHtml(res.body)) {
        final model = ClassTeacherFilterModel.fromJson(jsonDecode(res.body));
        classTeacherList.value = model.data ?? [];
        isClassTeacherLogin.value = classTeacherList.isNotEmpty;
      } else {
        AppSnackbar.apiError(
          'ClassTeacher failed: ${res.body}',
          statusCode: res.statusCode,
        );
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  Future<void> _fetchClassesStaffApi() async {
    try {
      final res = await http.get(
        Uri.parse('${AppUrl.base_url}api/MasterApp/ViewClass/$schoolId'),
      );

      debugPrint('[Leads] ViewClass (staff) status: ${res.statusCode}');

      if (res.statusCode == 200 && !_looksLikeHtml(res.body)) {
        final classItem = ClassItem.fromJson(jsonDecode(res.body));

        classList.value = (classItem.listData ?? [])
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
            .toList();
      } else {
        AppSnackbar.apiError(
          'ViewClass (staff) failed: ${res.body}',
          statusCode: res.statusCode,
        );
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  Future<void> _fetchClassesNormalTeacherApi() async {
    try {
      final apiUrl =
          '${AppUrl.base_url}api/TeacherApp/GetClassTeacher'
          '?schoolId=$schoolId&Session=$session&userId=$userId';

      final res = await http.get(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      if (res.statusCode == 200 && !_looksLikeHtml(res.body)) {
        final parsed = ClassListModel.fromJson(jsonDecode(res.body));
        classList.value = parsed.listData;
      } else {
        AppSnackbar.apiError(
          'GetClassTeacher failed: ${res.body}',
          statusCode: res.statusCode,
        );
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // ───────────────── OTHER DROPDOWN MASTERS ─────────────────
  Future<void> fetchSourceTypes() async {
    try {
      final res = await http.get(
        Uri.parse('${AppUrl.base_url}${AppUrl.viewLeadSourceType}$schoolId'),
        headers: _headers,
      );
      if (res.statusCode == 200 && !_looksLikeHtml(res.body)) {
        sourceTypeList
            .assignAll(LeadSourceType.listFromJson(jsonDecode(res.body)));
      }
    } catch (e) {
      debugPrint("[Leads] fetchSourceTypes error: $e");
    }
  }

  Future<void> fetchFollowUpBy() async {
    try {
      final res = await http.get(
        Uri.parse('${AppUrl.base_url}${AppUrl.viewLeadFollowUp}$schoolId'),
        headers: _headers,
      );
      if (res.statusCode == 200 && !_looksLikeHtml(res.body)) {
        followUpByList
            .assignAll(LeadFollowUpBy.listFromJson(jsonDecode(res.body)));
      }
    } catch (e) {
      debugPrint("[Leads] fetchFollowUpBy error: $e");
    }
  }

  Future<void> fetchStatuses() async {
    try {
      final res = await http.get(
        Uri.parse('${AppUrl.base_url}${AppUrl.viewLeadStatus}$schoolId'),
        headers: _headers,
      );
      if (res.statusCode == 200 && !_looksLikeHtml(res.body)) {
        statusList.assignAll(LeadStatus.listFromJson(jsonDecode(res.body)));
      }
    } catch (e) {
      debugPrint("[Leads] fetchStatuses error: $e");
    }
  }

  /// Active names only. While editing, the lead's current value is kept in
  /// the list even if it is now inactive/missing, so the dropdown never
  /// crashes on a value that has no matching item.
  List<String> _options(Iterable<String> names, String? selected) {
    final set = <String>{};
    for (final n in names) {
      if (n.trim().isNotEmpty) set.add(n);
    }
    if (selected != null && selected.trim().isNotEmpty) set.add(selected);
    return set.toList();
  }

  List<String> get sourceTypeOptions => _options(
    sourceTypeList.where((e) => e.isActive).map((e) => e.sourceType),
    selectedSourceType.value,
  );

  List<String> get followUpByOptions => _options(
    followUpByList.where((e) => e.isActive).map((e) => e.followUpby),
    selectedFollowUpby.value,
  );

  List<String> get statusOptions => _options(
    statusList.where((e) => e.isActive).map((e) => e.status),
    selectedStatus.value,
  );

  // ───────────────── VIEW LEADS ─────────────────
  Future<void> fetchLeads() async {
    if (schoolId.trim().isEmpty) return;
    try {
      isListLoading(true);
      final res = await http.get(
        Uri.parse('${AppUrl.base_url}${AppUrl.viewLeads}$schoolId'),
        headers: _headers,
      );

      if (res.statusCode == 200) {
        if (_looksLikeHtml(res.body)) {
          _showNotAvailable();
          return;
        }
        final list = Lead.listFromJson(jsonDecode(res.body));
        list.sort((a, b) => b.leadId.compareTo(a.leadId)); // newest first
        leadsList.assignAll(list);
      } else {
        AppSnackbar.apiError(
          "Failed to load leads: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    } finally {
      isListLoading(false);
    }
  }

  List<Lead> get filteredLeads {
    final q = searchText.value.trim().toLowerCase();
    if (q.isEmpty) return leadsList;
    return leadsList.where((l) {
      final haystack = [
        l.leadId.toString(),
        l.childName,
        l.parentsName,
        l.mobileNo ?? '',
        l.email ?? '',
        l.status ?? '',
        l.sourceType ?? '',
        l.className ?? '',
      ].join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  void onSearchChanged(String v) => searchText.value = v;

  // ───────────────── FORM ─────────────────
  void resetForm() {
    editingLeadId.value = 0;
    _editingLead = null;
    selectedClassId.value = null;
    childNameController.clear();
    parentsNameController.clear();
    emailController.clear();
    mobileNoController.clear();
    contactNoController.clear();
    ageController.clear();
    leadNoController.clear();
    detailsEnquiryController.clear();
    selectedDob.value = null;
    selectedSourceType.value = null;
    selectedFollowUpby.value = null;
    followUpNameController.clear();
    selectedDateFollowUp.value = null;
    followUpActionController.clear();
    followUpDetailsController.clear();
    selectedStatus.value = null;
  }

  String? _nullIfEmpty(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v;

  void loadForEdit(Lead l) {
    _editingLead = l;
    editingLeadId.value = l.leadId;
    selectedClassId.value = l.classId;
    childNameController.text = l.childName;
    parentsNameController.text = l.parentsName;
    emailController.text = l.email ?? '';
    mobileNoController.text = l.mobileNo ?? '';
    contactNoController.text = l.contactNo ?? '';
    ageController.text = l.age ?? '';
    // Lead No = leadId
    leadNoController.text = l.leadId.toString();
    detailsEnquiryController.text = l.detailsEnquiry ?? '';
    selectedDob.value = l.dob;
    selectedSourceType.value = _nullIfEmpty(l.sourceType);
    selectedFollowUpby.value = _nullIfEmpty(l.followUpby);
    followUpNameController.text = l.followUpName ?? '';
    selectedDateFollowUp.value = l.dateFollowUp;
    followUpActionController.text = l.followUpAction ?? '';
    followUpDetailsController.text = l.followUpDetails ?? '';
    selectedStatus.value = _nullIfEmpty(l.status);
  }

  // ───────────────── SAVE ─────────────────
  Future<bool> saveLead() async {
    final classId = selectedClassId.value;
    if (classId == null) {
      AppSnackbar.error("Please select a Class", title: "Validation");
      return false;
    }
    final child = childNameController.text.trim();
    if (child.isEmpty) {
      AppSnackbar.error("Please enter Child Name", title: "Validation");
      return false;
    }
    final parents = parentsNameController.text.trim();
    if (parents.isEmpty) {
      AppSnackbar.error("Please enter Parents Name", title: "Validation");
      return false;
    }
    final mobile = mobileNoController.text.trim();
    if (mobile.isEmpty) {
      AppSnackbar.error("Please enter Mobile No", title: "Validation");
      return false;
    }
    if (mobile.length != 10) {
      AppSnackbar.error("Mobile No must be exactly 10 digits",
          title: "Validation");
      return false;
    }
    final contact = contactNoController.text.trim();
    if (contact.isNotEmpty && contact.length != 10) {
      AppSnackbar.error("Contact No must be exactly 10 digits",
          title: "Validation");
      return false;
    }

    final wasEditingId = editingLeadId.value;

    final lead = Lead(
      leadId: wasEditingId,
      classId: classId,
      session: session,
      childName: child,
      parentsName: parents,
      email: emailController.text.trim(),
      mobileNo: mobile,
      contactNo: contact.isEmpty ? mobile : contact,
      dob: selectedDob.value,
      detailsEnquiry: detailsEnquiryController.text.trim(),
      sourceType: selectedSourceType.value ?? '',
      followUpby: selectedFollowUpby.value ?? '',
      followUpName: followUpNameController.text.trim(),
      dateFollowUp: selectedDateFollowUp.value,
      followUpAction: followUpActionController.text.trim(),
      followUpDetails: followUpDetailsController.text.trim(),
      status: selectedStatus.value ?? '',
      action: 1,
      schoolId: schoolId,
      age: ageController.text.trim(),
      leadNo: leadNoController.text.trim(),
      createDate: _editingLead?.createDate,
      createdDate: _editingLead?.createdDate,
      createBy: _editingLead?.createBy ?? userName,
      updateBy: userName,
    );

    try {
      isSaving(true);
      final res = await http.post(
        Uri.parse('${AppUrl.base_url}${AppUrl.postAddLead}'),
        headers: _headers,
        body: jsonEncode(lead.toJson()),
      );

      if (_looksLikeHtml(res.body)) {
        _showNotAvailable();
        return false;
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        resetForm();
        await fetchLeads();
        AppSnackbar.success(wasEditingId == 0
            ? "Lead added successfully"
            : "Lead updated successfully");
        return true;
      } else {
        AppSnackbar.apiError(
          "Failed to save lead: ${res.body}",
          statusCode: res.statusCode,
        );
        return false;
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
      return false;
    } finally {
      isSaving(false);
    }
  }
}