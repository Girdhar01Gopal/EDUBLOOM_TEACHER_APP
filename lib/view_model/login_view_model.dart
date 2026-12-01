import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as https;
import '../infrastructures/routes/page_constants.dart';
import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../infrastructures/utils/utils.dart';
import '../models/login_model.dart';
import '../repo/repo.dart';
import '../res/app_url.dart';
import 'accessmodel.dart';

class LoginViewModel with ChangeNotifier {
  final myRepo = LoginRepository();
  final enquiryRepo = EnquiryRepository();
  final isLoading = false.obs;

  Future<void> loginApi(dynamic data) async {
    isLoading.value = true;
    myRepo.loginApi(data: data).then((value) async {
      var data = Login_Model.fromJson(value);

      if (data.data == null) {
        ShortMessage.toast(title: data.messages.toString());
        isLoading.value = false;
      } else if (data.data!.webandApp == "Web") {
        ShortMessage.toast(
          title: "Please login through web ! You are not authorized to login through app",
        );
        isLoading.value = false;
      } else if (![
        'teacher',
        'schoolstaff'
      ].contains(data.data!.role?.roleName?.trim().toLowerCase())) {
        // Sirf 'Teacher' aur 'SchoolStaff' allow — Admin/kisi aur role ko block kar dega
        ShortMessage.toast(
          title: "You are not authorized to login through Teacher/Staff app",
        );
        isLoading.value = false;
      } else if (data.data != null) {
        ShortMessage.toast(title: data.messages.toString());

        debugPrint("please proceed ! path is clear");
        PrefManager().writeValue(key: PrefConst.isLoggedIn, value: "Yes");
        PrefManager().writeValue(
            key: PrefConst.token,
            value: data.data!.accessToker!.token.toString());
        PrefManager().writeValue(
            key: PrefConst.expireDate,
            value: data.data!.accessToker!.expireIn.toString());
        PrefManager().writeValue(
            key: PrefConst.schoolname,
            value: data.data!.schoolName.toString());
        PrefManager().writeValue(
            key: PrefConst.schoollogo,
            value: data.data!.logoWithName.toString());
        PrefManager().writeValue(
            key: PrefConst.Name,
            value: data.data!.name.toString());
        PrefManager().writeValue(
            key: PrefConst.Userid,
            value: data.data!.userId.toString());
        PrefManager().writeValue(
            key: PrefConst.RName,
            value: data.data?.role?.roleName.toString());
        PrefManager().writeValue(
            key: PrefConst.roleId,
            value: data.data?.role?.roleId.toString());
        PrefManager().writeValue(
            key: PrefConst.session,
            value: data.data!.currentSession.toString());
        var user = PrefManager().writeValue(
            key: PrefConst.schollId, value: data.data!.schoolId.toString());

        print(data.data!.accessToker!.expireIn.toString());
        print("school id  is ${user}");

        // Navigate se pehle module access fetch karo taaki
        // dashboard/drawer menu pehli render pe hi sahi filter ho
        await fetchModuleAccess(data.data!.userId, data.data!.schoolId);

        Get.offAllNamed(RouteName.dashboard_screen);
        isLoading.value = false;

        if (kDebugMode) {
          print(" no error this side");
        }
      } else if (data.statusCode == 400) {
        debugPrint("chakkar hai yahi pr re ");
        ShortMessage.toast(title: data.messages.toString());
      }
    }).onError((error, stackTrace) {
      ShortMessage.toast(title: "Something went wrong!\n Please Try again ");
      isLoading.value = false;
      if (kDebugMode) {
        print(error.toString());
      }
    });
  }

  /// Fetches the logged-in user's per-module access rights and caches the
  /// parsed [Accessmodel] list under [PrefConst.moduleAccess] (JSON-encoded)
  /// so [RoleBasedModuleVisibility] can filter the drawer/dashboard menu.
  Future<void> fetchModuleAccess(int? userId, String? schoolId) async {
    if (userId == null || schoolId == null) return;
    try {
      final token = await PrefManager().readValue(key: PrefConst.token) ?? "";
      final uri = Uri.parse(
        '${AppUrl.base_url}api/SchoolApp/GetUserAccessApp?userId=$userId&schoolId=$schoolId',
      );

      final response = await https.get(uri, headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      });

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final rawList = decoded is List
            ? decoded
            : (decoded is Map && decoded['data'] != null
            ? decoded['data'] as List
            : []);

        // Type-safe parse into Accessmodel objects
        final accessList =
        rawList.map((e) => Accessmodel.fromJson(e)).toList();

        if (kDebugMode) {
          print("module access list is ${accessList.length} items");
        }

        await PrefManager().writeValue(
          key: PrefConst.moduleAccess,
          value: jsonEncode(accessList.map((e) => e.toJson()).toList()),
        );
      } else {
        debugPrint("GetUserAccessApp error: ${response.statusCode}");
      }
    } catch (e) {
      if (kDebugMode) {
        print(e.toString());
      }
    }
  }
}