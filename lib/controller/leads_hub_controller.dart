import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../infrastructures/routes/page_constants.dart';
import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/login_model.dart';
import '../repo/repo.dart';
import 'home_page_controller.dart';

class _TileSpec {
  final String name;
  final IconData icon;
  final Color color;
  final String route;
  final List<String> activityNames;
  const _TileSpec(this.name, this.icon, this.color, this.route, this.activityNames);
}

// activityNames JSON ke "activityName" se exact match karte hain
// (Leads module ke children).
const List<_TileSpec> _tileSpecs = [
  _TileSpec("Lead Source Type", Icons.source_rounded, Color(0xFF4CAF50),
      RouteName.leadSourceType, ['LeadSourceType']),
  _TileSpec("Lead Follow Up", Icons.event_repeat_rounded, Color(0xFFFF9800),
      RouteName.leadFollowUp, ['LeadFollowUp']),
  _TileSpec("Lead Status", Icons.track_changes_rounded, Color(0xFF9C27B0),
      RouteName.leadStatus, ['LeadStatus']),
  _TileSpec("Add/View Leads", Icons.groups_rounded, Color(0xFF2196F3),
      RouteName.leads, ['AddLeads', 'LeadsView']),
];

class LeadsHubController extends GetxController {
  final myRepo = LoginRepository();

  int selectedIndex = 0;
  final RxBool isToday = RxBool(false);

  List<_TileSpec> get _visibleTiles {
    final accessible = accessibleChildNames('Leads');
    return _tileSpecs.where((s) => s.activityNames.any(accessible.contains)).toList();
  }

  List<LeadsHubItemModel> get leadsHubList => _visibleTiles
      .map((s) => LeadsHubItemModel(s.name, s.icon, s.color))
      .toList();

  @override
  void onInit() {
    fetchToken();
    super.onInit();
  }

  Future<void> fetchToken() async {
    final expireDate = await PrefManager().readValue(key: PrefConst.expireDate);

    if (expireDate != null) {
      final lastDate = DateTime.parse(expireDate);
      isToday.value = DateFormat('dd-MM-yyyy').format(lastDate) ==
          DateFormat('dd-MM-yyyy').format(DateTime.now());

      if (isToday.isTrue) {
        final username = await PrefManager().readValue(key: PrefConst.username);
        final password = await PrefManager().readValue(key: PrefConst.password);

        final Map data = {
          "userName": username.toString(),
          "password": password.toString(),
          "rememberMe": true,
        };

        loginApi(data);
      }
    }
  }

  Future<void> loginApi(dynamic data) async {
    myRepo.loginApi(data: data).then((value) async {
      final res = Login_Model.fromJson(value);

      if (res.data != null) {
        PrefManager().writeValue(
          key: PrefConst.token,
          value: res.data!.accessToker!.token.toString(),
        );
      } else if (res.statusCode == 400) {
        debugPrint("API error");
      }
    }).onError((error, stackTrace) {});
  }

  void onTileSelected(int index) {
    selectedIndex = index;
    final tiles = _visibleTiles;
    if (index < 0 || index >= tiles.length) return;
    Get.toNamed(tiles[index].route);
  }
}

class LeadsHubItemModel {
  final String name;
  final IconData icons;
  final Color color;

  LeadsHubItemModel(this.name, this.icons, this.color);
}