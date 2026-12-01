import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/lead_source_type_model.dart';
import '../res/app_url.dart';
import '../utils/app_snackbar.dart';

class LeadSourceTypeController extends GetxController {
  String schoolId = "";
  String userName = "";

  final nameController = TextEditingController();
  final isActive = true.obs;

  final searchController = TextEditingController();
  final searchText = ''.obs;

  final isSaving = false.obs;
  final isListLoading = false.obs;

  final sourceTypeList = <LeadSourceType>[].obs;

  /// 0 = Add mode, otherwise the id of the row being edited
  final editingSourceId = 0.obs;

  /// Row whose status is currently being toggled
  final statusLoadingId = RxnInt();

  static const _headers = {"Content-Type": "application/json"};

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    schoolId = await PrefManager().readValue(key: PrefConst.schollId) ?? "";
    userName =
        await PrefManager().readValue(key: PrefConst.UserName) ?? "";

    if (schoolId.trim().isEmpty) {
      AppSnackbar.error("SchoolId is missing.");
      return;
    }
    await fetchSourceTypes();
  }

  bool _looksLikeHtml(String body) => body.trimLeft().startsWith('<');

  void _showNotAvailable() {
    AppSnackbar.error(
      "Lead Source Type is not available on this server yet.",
      title: "Not available",
    );
  }

  // ───────────────── FETCH ─────────────────
  Future<void> fetchSourceTypes() async {
    if (schoolId.trim().isEmpty) return;
    try {
      isListLoading(true);
      final url = Uri.parse(
          '${AppUrl.base_url}${AppUrl.viewLeadSourceType}$schoolId');
      final res = await http.get(url, headers: _headers);

      if (res.statusCode == 200) {
        if (_looksLikeHtml(res.body)) {
          _showNotAvailable();
          return;
        }
        final list = LeadSourceType.listFromJson(jsonDecode(res.body));
        list.sort((a, b) => b.sourceId.compareTo(a.sourceId)); // newest first
        sourceTypeList.assignAll(list);
      } else {
        AppSnackbar.apiError(
          "Failed to load source types: ${res.statusCode}",
          statusCode: res.statusCode,
        );
      }
    } catch (e, stack) {
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      isListLoading(false);
    }
  }

  // ───────────────── STATUS TOGGLE ─────────────────
  Future<void> toggleStatus(LeadSourceType t,
      {bool showSnackbar = true}) async {
    if (statusLoadingId.value != null) return;
    statusLoadingId.value = t.sourceId;

    try {
      final url = Uri.parse(
        '${AppUrl.base_url}${AppUrl.leadSourceTypeActiveandInactive}'
            '?SchoolId=$schoolId&Id=${t.sourceId}',
      );
      final res = await http.get(url, headers: _headers);

      if (_looksLikeHtml(res.body)) {
        _showNotAvailable();
        return;
      }
      if (res.statusCode != 200) {
        AppSnackbar.apiError(
          "Failed to update status: ${res.statusCode}",
          statusCode: res.statusCode,
        );
        return;
      }

      await fetchSourceTypes();
      if (showSnackbar) AppSnackbar.success("Status updated successfully");
    } catch (e, stack) {
      AppSnackbar.apiError(e, stackTrace: stack);
    } finally {
      statusLoadingId.value = null;
    }
  }

  /// The Post endpoint always saves the row as Active. After saving, if the
  /// list shows a status different from what the user picked, correct it
  /// using the toggle endpoint.
  Future<void> _syncStatusIfNeeded({
    required int idBeingSaved,
    required String name,
    required bool wantActive,
  }) async {
    LeadSourceType? match;
    if (idBeingSaved != 0) {
      match =
          sourceTypeList.firstWhereOrNull((t) => t.sourceId == idBeingSaved);
    } else {
      for (final t in sourceTypeList) {
        if (t.sourceType.trim().toLowerCase() == name.trim().toLowerCase()) {
          if (match == null || t.sourceId > match.sourceId) match = t;
        }
      }
    }
    if (match == null || match.isActive == wantActive) return;
    await toggleStatus(match, showSnackbar: false);
  }

  // ───────────────── SEARCH ─────────────────
  List<LeadSourceType> get filteredList {
    final q = searchText.value.trim().toLowerCase();
    if (q.isEmpty) return sourceTypeList;
    return sourceTypeList
        .where((t) => t.sourceType.toLowerCase().contains(q))
        .toList();
  }

  void onSearchChanged(String v) => searchText.value = v;

  // ───────────────── FORM ─────────────────
  void resetForm() {
    nameController.clear();
    isActive.value = true;
    editingSourceId.value = 0;
  }

  void loadForEdit(LeadSourceType t) {
    editingSourceId.value = t.sourceId;
    nameController.text = t.sourceType;
    isActive.value = t.isActive;
  }

  // ───────────────── SAVE ─────────────────
  Future<bool> save() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      AppSnackbar.error("Please enter a Source Type", title: "Validation");
      return false;
    }

    final wasEditingId = editingSourceId.value;
    final wantActive = isActive.value;

    final item = LeadSourceType(
      sourceId: wasEditingId,
      sourceType: name,
      action: wantActive ? 1 : 0,
      schoolId: schoolId,
      createBy: userName,
      updateBy: userName,
    );

    try {
      isSaving(true);
      final url = Uri.parse('${AppUrl.base_url}${AppUrl.postLeadSourceType}');
      final res = await http.post(
        url,
        headers: _headers,
        body: jsonEncode(item.toJson()),
      );

      if (_looksLikeHtml(res.body)) {
        _showNotAvailable();
        return false;
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        resetForm();
        await fetchSourceTypes();
        await _syncStatusIfNeeded(
          idBeingSaved: wasEditingId,
          name: name,
          wantActive: wantActive,
        );
        AppSnackbar.success(wasEditingId == 0
            ? "Source type added successfully"
            : "Source type updated successfully");
        return true;
      } else {
        AppSnackbar.apiError(
          "Failed to save source type: ${res.body}",
          statusCode: res.statusCode,
        );
        return false;
      }
    } catch (e, stack) {
      AppSnackbar.apiError(e, stackTrace: stack);
      return false;
    } finally {
      isSaving(false);
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    searchController.dispose();
    super.onClose();
  }
}