import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/leads follow up model.dart';
import '../res/app_url.dart';
import '../utils/app_snackbar.dart';

class LeadFollowUpController extends GetxController {
  String schoolId = "";
  String userName = "";

  final nameController = TextEditingController();
  final isActive = true.obs;

  final searchController = TextEditingController();
  final searchText = ''.obs;

  final isSaving = false.obs;
  final isListLoading = false.obs;

  final followUpList = <LeadFollowUpBy>[].obs;

  /// 0 = Add mode, otherwise the id of the row being edited
  final editingFollowUpId = 0.obs;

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
        await PrefManager().readValue(key: PrefConst.UserName) ?? "Admin";

    if (schoolId.trim().isEmpty) {
      AppSnackbar.error("SchoolId is missing.");
      return;
    }
    await fetchFollowUps();
  }

  bool _looksLikeHtml(String body) => body.trimLeft().startsWith('<');

  void _showNotAvailable() {
    AppSnackbar.error(
      "Lead Follow Up is not available on this server yet.",
      title: "Not available",
    );
  }

  // ───────────────── FETCH ─────────────────
  Future<void> fetchFollowUps() async {
    if (schoolId.trim().isEmpty) return;
    try {
      isListLoading(true);
      final url =
      Uri.parse('${AppUrl.base_url}${AppUrl.viewLeadFollowUp}$schoolId');
      final res = await http.get(url, headers: _headers);

      if (res.statusCode == 200) {
        if (_looksLikeHtml(res.body)) {
          _showNotAvailable();
          return;
        }
        final list = LeadFollowUpBy.listFromJson(jsonDecode(res.body));
        list.sort((a, b) => b.followUpId.compareTo(a.followUpId)); // newest first
        followUpList.assignAll(list);
      } else {
        AppSnackbar.apiError(
          "Failed to load follow ups: ${res.statusCode}",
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
  Future<void> toggleStatus(LeadFollowUpBy t,
      {bool showSnackbar = true}) async {
    if (statusLoadingId.value != null) return;
    statusLoadingId.value = t.followUpId;

    try {
      final url = Uri.parse(
        '${AppUrl.base_url}${AppUrl.leadFollowUpActiveandInactive}'
            '?SchoolId=$schoolId&Id=${t.followUpId}',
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

      await fetchFollowUps();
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
    LeadFollowUpBy? match;
    if (idBeingSaved != 0) {
      match = followUpList.firstWhereOrNull((t) => t.followUpId == idBeingSaved);
    } else {
      for (final t in followUpList) {
        if (t.followUpby.trim().toLowerCase() == name.trim().toLowerCase()) {
          if (match == null || t.followUpId > match.followUpId) match = t;
        }
      }
    }
    if (match == null || match.isActive == wantActive) return;
    await toggleStatus(match, showSnackbar: false);
  }

  // ───────────────── SEARCH ─────────────────
  List<LeadFollowUpBy> get filteredList {
    final q = searchText.value.trim().toLowerCase();
    if (q.isEmpty) return followUpList;
    return followUpList
        .where((t) => t.followUpby.toLowerCase().contains(q))
        .toList();
  }

  void onSearchChanged(String v) => searchText.value = v;

  // ───────────────── FORM ─────────────────
  void resetForm() {
    nameController.clear();
    isActive.value = true;
    editingFollowUpId.value = 0;
  }

  void loadForEdit(LeadFollowUpBy t) {
    editingFollowUpId.value = t.followUpId;
    nameController.text = t.followUpby;
    isActive.value = t.isActive;
  }

  // ───────────────── SAVE ─────────────────
  Future<bool> save() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      AppSnackbar.error("Please enter a Follow Up By", title: "Validation");
      return false;
    }

    final wasEditingId = editingFollowUpId.value;
    final wantActive = isActive.value;

    final item = LeadFollowUpBy(
      followUpId: wasEditingId,
      followUpby: name,
      action: wantActive ? 1 : 0,
      schoolId: schoolId,
      createBy: userName,
      updateBy: userName,
    );

    try {
      isSaving(true);
      final url = Uri.parse('${AppUrl.base_url}${AppUrl.postLeadFollowUp}');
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
        await fetchFollowUps();
        await _syncStatusIfNeeded(
          idBeingSaved: wasEditingId,
          name: name,
          wantActive: wantActive,
        );
        AppSnackbar.success(wasEditingId == 0
            ? "Follow up added successfully"
            : "Follow up updated successfully");
        return true;
      } else {
        AppSnackbar.apiError(
          "Failed to save follow up: ${res.body}",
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