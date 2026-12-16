import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../infrastructures/utils/utils.dart';
import '../models/classmodel.dart';
import '../models/pre school student teach stu filter api model.dart';
import '../models/viewsectionmodel.dart';
import '../models/vevent_model.dart';
import '../models/new model teacher section attendance.dart'; // SectionForAttendanceModel
import '../res/app_url.dart';
import '../utils/app_snackbar.dart';
import 'student_controller.dart'
    show ClassTeacherFilterModel, ClassTeacherFilterData;

class EventController extends GetxController {
  var eventId = 0.obs;
  var eventName = ''.obs;
  var eventClass = ''.obs;
  var eventDate = DateTime.now().obs;
  var description = ''.obs;
  var eventPlace = ''.obs;
  var createdBy = ''.obs;

  var file = ''.obs;
  var imageFile = Rx<File?>(null);

  var session = "".obs;

  var classList = <ListDataa>[].obs;
  var selectedClassIds = <int>[].obs;

  var sectionList = <stListData>[].obs;
  var selectedSectionIds = <int>[].obs;

  var isLoading = false.obs;

  var token = "";
  var schoolId = "";

  final RxList<ListData> eventList = <ListData>[].obs;

  var schoolIdController = TextEditingController();
  var sessionController = TextEditingController();

  var isStaffLogin = false.obs; // true => "schoolstaff" role
  var isClassTeacherLogin = false.obs; // true => ClassTeacher API se data mila
  var classTeacherList = <ClassTeacherFilterData>[].obs;
  var roleName = ''.obs;

  // Prefs load hone ka wait karne ke liye
  late final Future<void> _ready;

  // Ek saath chal rahi requests ki ginti, taaki loader jaldi band na ho
  int _pendingRequests = 0;
  bool _isSubmitting = false;

  void _startLoading() {
    _pendingRequests++;
    isLoading.value = true;
  }

  void _stopLoading() {
    if (_pendingRequests > 0) _pendingRequests--;
    isLoading.value = _pendingRequests > 0;
  }

  // Server kabhi JSON ki jagah HTML (login page) bhej deta hai
  bool _isHtml(String body) => body.trimLeft().startsWith('<');

  @override
  void onInit() {
    super.onInit();
    _ready = _loadPrefs();
    _loadClassesAndSections();
  }

  @override
  void onClose() {
    schoolIdController.dispose();
    sessionController.dispose();
    super.onClose();
  }

  Future<void> _loadPrefs() async {
    try {
      session.value =
          (await PrefManager().readValue(key: PrefConst.session)) ?? "";
      schoolId =
          (await PrefManager().readValue(key: PrefConst.schollId)) ?? "";

      final storedName = await PrefManager().readValue(key: PrefConst.Name);
      createdBy.value = (storedName ?? "").toString().trim();

      // Staff vs Teacher role check
      final role = ((await PrefManager().readValue(key: PrefConst.RName)) ?? "")
          .toString()
          .trim();
      roleName.value = role;
      isStaffLogin.value = role.toLowerCase() == "schoolstaff";
      debugPrint("👤 Role: '$role' | isStaffLogin: ${isStaffLogin.value}");
    } catch (e, stack) {
      debugPrint("Error loading prefs: $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    }
  }

  Future<void> _loadClassesAndSections() async {
    _startLoading();
    try {
      await _ready;
      if (!isStaffLogin.value) {
        await fetchClassTeacherFilter();
      }
      await Future.wait([fetchClasses(), fetchSections()]);
    } finally {
      _stopLoading();
    }
  }

  String getDisplayDate() => DateFormat('dd-MM-yyyy').format(eventDate.value);

  String getApiDate() => DateFormat('yyyy-MM-dd').format(eventDate.value);

  void setEventDate(DateTime date) {
    eventDate.value = date;
  }

  void pickDate(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: eventDate.value,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null && pickedDate != eventDate.value) {
      setEventDate(pickedDate);
    }
  }

  // Logged-in teacher ke assigned classes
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

      final response = await http.get(
        url,
        headers: {'accept': '*/*', 'Content-Type': 'application/json'},
      );

      debugPrint('ClassTeacher status: ${response.statusCode}');
      debugPrint('ClassTeacher body: ${response.body}');

      if (response.statusCode == 200 && !_isHtml(response.body)) {
        final model =
        ClassTeacherFilterModel.fromJson(json.decode(response.body));
        classTeacherList.value = model.data ?? [];
        isClassTeacherLogin.value = classTeacherList.isNotEmpty;
      } else {
        AppSnackbar.apiError(
          "ClassTeacher failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("Error loading ClassTeacher filter: $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    }
  }

  // Staff -> ViewClass | Class Teacher -> ClassTeacher data | Teacher -> GetClassTeacher
  Future<void> fetchClasses() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchClassesStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER
    if (isClassTeacherLogin.value && classTeacherList.isNotEmpty) {
      try {
        classList.value = classTeacherList.map((e) {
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
      } catch (e, stack) {
        debugPrint("⚠️ Error mapping ClassTeacher classes: $e");
        classList.value = [];
        AppSnackbar.apiError(e, stackTrace: stack);
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER
    try {
      _startLoading();
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final url = Uri.parse(
        '${AppUrl.base_url}api/TeacherApp/GetClassTeacher'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId ?? '')}',
      );

      final response = await http.get(
        url,
        headers: {'accept': '*/*', 'Content-Type': 'application/json'},
      );

      debugPrint('GetClassTeacher status: ${response.statusCode}');
      debugPrint('GetClassTeacher body: ${response.body}');

      if (response.statusCode == 200 && !_isHtml(response.body)) {
        final jsonResponse = json.decode(response.body);
        final data = jsonResponse['data'] as List<dynamic>? ?? [];
        classList.value = data.map((e) => ListDataa.fromJson(e)).toList();
      } else {
        classList.value = [];
        AppSnackbar.apiError(
          "GetClassTeacher failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("⚠️ Error fetching GetClassTeacher classes: $e");
      classList.value = [];
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      _stopLoading();
    }
  }

  Future<void> _fetchClassesStaffApi() async {
    try {
      _startLoading();
      final url =
      Uri.parse("${AppUrl.base_url}api/MasterApp/ViewClass/$schoolId");
      final response = await http.get(url);

      debugPrint('ViewClass status: ${response.statusCode}');

      if (response.statusCode == 200 && !_isHtml(response.body)) {
        final classItem = ClassItem.fromJson(json.decode(response.body));
        classList.value =
            classItem.listData?.where((e) => e.action == "1").toList() ?? [];
      } else {
        AppSnackbar.apiError(
          "ViewClass failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("⚠️ Error fetching classes: $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      _stopLoading();
    }
  }

  // Staff -> ViewSectionApp | Class Teacher -> SectionTeacher | Teacher -> getSectionTeacher
  Future<void> fetchSections() async {
    // 1️⃣ STAFF
    if (isStaffLogin.value) {
      await _fetchSectionsStaffApi();
      return;
    }

    // 2️⃣ CLASS TEACHER
    if (isClassTeacherLogin.value) {
      try {
        _startLoading();
        final userId = await PrefManager().readValue(key: PrefConst.Userid);

        final url = Uri.parse(
          '${AppUrl.base_url}api/TeacherApp/SectionTeacher'
              '?schoolId=${Uri.encodeComponent(schoolId)}'
              '&Session=${Uri.encodeComponent(session.value)}'
              '&userId=${Uri.encodeComponent(userId ?? '')}',
        );

        final response = await http.get(
          url,
          headers: {'accept': '*/*', 'Content-Type': 'application/json'},
        );

        debugPrint('SectionTeacher status: ${response.statusCode}');
        debugPrint('SectionTeacher body: ${response.body}');

        if (response.statusCode == 200 && !_isHtml(response.body)) {
          final model =
          SectionForAttendanceModel.fromJson(json.decode(response.body));

          sectionList.value = (model.data ?? []).map((e) {
            return stListData.fromJson({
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

          selectedSectionIds.clear();
        } else {
          sectionList.value = [];
          AppSnackbar.apiError(
            "SectionTeacher failed: ${response.statusCode}",
            statusCode: response.statusCode,
          );
        }
      } catch (e, stack) {
        debugPrint("⚠️ Error fetching SectionTeacher sections: $e");
        sectionList.value = [];
        AppSnackbar.apiError(e, stackTrace: stack);
      } finally {
        _stopLoading();
      }
      return;
    }

    // 3️⃣ NORMAL TEACHER
    try {
      _startLoading();
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final url = Uri.parse(
        '${AppUrl.base_url}${AppUrl.getSectionTeacher}'
            '?schoolId=${Uri.encodeComponent(schoolId)}'
            '&Session=${Uri.encodeComponent(session.value)}'
            '&userId=${Uri.encodeComponent(userId ?? '')}',
      );

      final response = await http.get(
        url,
        headers: {'accept': '*/*', 'Content-Type': 'application/json'},
      );

      debugPrint('GetSectionTeacher status: ${response.statusCode}');
      debugPrint('GetSectionTeacher body: ${response.body}');

      if (response.statusCode == 200 && !_isHtml(response.body)) {
        final sectionModel = sectionmodel.fromJson(json.decode(response.body));
        sectionList.value = sectionModel.listData ?? [];
        selectedSectionIds.clear();
      } else {
        sectionList.value = [];
        AppSnackbar.apiError(
          "GetSectionTeacher failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("⚠️ Error fetching GetSectionTeacher sections: $e");
      sectionList.value = [];
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      _stopLoading();
    }
  }

  Future<void> _fetchSectionsStaffApi() async {
    try {
      _startLoading();
      final url = Uri.parse(
          "${AppUrl.base_url}api/MasterApp/ViewSectionApp/$schoolId");
      final response = await http.get(url);

      debugPrint('ViewSectionApp status: ${response.statusCode}');

      if (response.statusCode == 200 && !_isHtml(response.body)) {
        sectionList.value =
            (json.decode(response.body)['listData'] as List? ?? [])
                .map((e) => stListData.fromJson(e))
                .toList();
      } else {
        AppSnackbar.apiError(
          "ViewSectionApp failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("⚠️ Error fetching sections (staff): $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      _stopLoading();
    }
  }

  Future<void> pickImage(Rx<File?> imageFile) async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile =
    await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      imageFile.value = File(pickedFile.path);
      file.value = pickedFile.path;
    }
  }

  // Saari classes aur sections ek hi POST request me jaate hain
  Future<void> registerEvent() async {
    if (_isSubmitting) return; // double tap se duplicate event na bane

    String? error;
    if (selectedClassIds.isEmpty) {
      error = "Please select at least one class.";
    } else if (selectedSectionIds.isEmpty) {
      error = "Please select at least one section.";
    } else if (eventName.value.trim().isEmpty) {
      error = "Please enter a valid Event Name.";
    } else if (eventPlace.value.trim().isEmpty) {
      error = "Please enter a valid Event Place.";
    } else if (description.value.trim().isEmpty) {
      error = "Please enter a valid Description.";
    } else if (imageFile.value == null) {
      error = "Please select an image.";
    }

    if (error != null) {
      AppSnackbar.error(error);
      return;
    }

    _isSubmitting = true;
    _startLoading();

    try {
      await _ready;
      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final uri = Uri.parse(
          "https://playschool.edubloom.in/api/CommumicationApp/PostEventApp");
      final request = http.MultipartRequest('POST', uri);

      request.fields['EventName'] = eventName.value.trim();
      request.fields['EventDate'] = getApiDate();
      request.fields['EventPlace'] = eventPlace.value.trim();
      request.fields['Descripation'] = description.value.trim();
      request.fields['Session'] = session.value;
      request.fields['SchoolId'] = schoolId;
      request.fields['schoolId'] = schoolId;
      request.fields['CreateBy'] = createdBy.value.trim();
      request.fields['Action'] = '1';
      request.fields['action'] = '1';
      request.fields['UserId'] = (userId ?? '').toString();
      request.fields['RoleName'] = roleName.value;

      // Same field name multiple baar, taaki backend list bind kare
      for (final classId in selectedClassIds) {
        request.files.add(
          http.MultipartFile.fromString('Class', classId.toString()),
        );
      }
      for (final sectionId in selectedSectionIds) {
        request.files.add(
          http.MultipartFile.fromString('Section', sectionId.toString()),
        );
      }

      final f = imageFile.value!;
      if (!await f.exists()) {
        AppSnackbar.error("Please select an image.");
        return;
      }
      request.files.add(await http.MultipartFile.fromPath('file', f.path));

      debugPrint(
          "📤 POST EVENT -> Classes:$selectedClassIds Sections:$selectedSectionIds");

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      debugPrint("📥 Status: ${response.statusCode}");
      debugPrint("📥 Body: $responseBody");

      // 200 + HTML matlab login page aaya, event save nahi maana jayega
      if (response.statusCode == 200 && !_isHtml(responseBody)) {
        eventName.value = '';
        description.value = '';
        eventPlace.value = '';
        imageFile.value = null;
        file.value = '';
        selectedClassIds.clear();
        selectedSectionIds.clear();

        await fetchVEvents();
        Get.back();
        AppSnackbar.success("Events Added Successfully");
      } else {
        String? backendTitle;
        try {
          final decoded = jsonDecode(responseBody);
          if (decoded is Map && decoded['title'] != null) {
            backendTitle = decoded['title'].toString();
          }
        } catch (_) {}

        if (backendTitle != null && backendTitle.trim().isNotEmpty) {
          AppSnackbar.error(backendTitle);
        } else {
          AppSnackbar.apiError(
            "Post event failed: $responseBody",
            statusCode: response.statusCode,
          );
        }
      }
    } catch (e, stack) {
      debugPrint('⚠️ POST EVENT EXCEPTION -> $e');
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      _isSubmitting = false;
      _stopLoading();
    }
  }

  Future<void> fetchVEvents() async {
    try {
      _startLoading();
      await _ready; // pehle schoolId, session, role load hone do

      final userId = await PrefManager().readValue(key: PrefConst.Userid);

      final uri = Uri.parse(
        'https://playschool.edubloom.in/api/CommumicationApp/ViewEventApp/$schoolId',
      ).replace(queryParameters: {
        'session': session.value,
        'UserId': userId ?? '',
        'RoleName': roleName.value,
      });

      debugPrint('ViewEventApp URL: $uri');
      final response = await http.get(uri);
      debugPrint('ViewEventApp status: ${response.statusCode}');

      if (response.statusCode == 200 && !_isHtml(response.body)) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        final vEventResponse = VEventResponse.fromJson(jsonResponse);

        final events = (vEventResponse.listData ?? []).toList();
        final epoch = DateTime.fromMillisecondsSinceEpoch(0);

        events.sort((a, b) {
          final da = DateTime.tryParse(a.createDate ?? "") ?? epoch;
          final db = DateTime.tryParse(b.createDate ?? "") ?? epoch;
          return db.compareTo(da);
        });

        eventList.assignAll(events);
        debugPrint("📊 FETCHED EVENT COUNT -> ${eventList.length}");
      } else {
        AppSnackbar.apiError(
          "fetchVEvents failed: ${response.statusCode}",
          statusCode: response.statusCode,
        );
      }
    } catch (e, stack) {
      debugPrint("fetchVEvents error: $e");
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      _stopLoading();
    }
  }
}