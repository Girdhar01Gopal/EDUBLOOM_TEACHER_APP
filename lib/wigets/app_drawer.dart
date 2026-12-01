import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';


import '../controller/appdrawercontroller.dart';
import '../controller/home_page_controller.dart';
import '../infrastructures/routes/page_constants.dart';
import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../res/app_url.dart';
import '../utils/constans.dart';

const _bg = Color(0xFFF7F4EF);
const _line = Color(0xFFE8E2D8);
const _textDark = Color(0xFF1A2847);
const _maroon = Color(0xFF5E0E29);

class AppDrawer extends GetView<Appdrawercontroller> {
  Appdrawercontroller controller = Get.put(Appdrawercontroller());
  AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(DashboardScreenController());

    return Drawer(
      backgroundColor: _bg,
      width: MediaQuery.of(context).size.width * 0.86,
      child: Column(
        children: [
          // ---------- HEADER ----------
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF5E0E29),
                  Color(0xFF8F1542),
                  Colors.white,
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -30,
                  top: -35,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.07),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w,
                      MediaQuery.of(context).padding.top + 16.h, 16.w, 16.h),
                  child: Obx(
                        () => SizedBox(
                      width: double.infinity,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // SCHOOL LOGO
                          Container(
                            width: 76.w,
                            height: 76.w,
                            padding: EdgeInsets.all(5.r),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10.r),
                              child: Image.network(
                                '${AppUrl.dashurl}/${Get.find<DashboardScreenController>().schoollogo.value}',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.school,
                                  color: _maroon,
                                  size: 40,
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: 12.h),

                          // SCHOOL NAME
                          Text(
                            Get.find<DashboardScreenController>()
                                .schoollname
                                .value,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ---------- MENU LIST ----------
          Expanded(
            child: Obx(() {
              // Read here so the list rebuilds when the items load.
              final items = controller.vehicleDocumentList.toList();

              return ListView(
                padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 6.h),
                children: [
                  if (items.isNotEmpty)
                    Material(
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                        side: const BorderSide(color: _line),
                      ),
                      child: Column(
                        children: [
                          for (int index = 0; index < items.length; index++) ...[
                            if (index > 0)
                              const Divider(height: 1, color: _line),
                            InkWell(
                              onTap: () {
                                controller.onSelectedBottom(index);
                              },
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12.w, vertical: 13.h),
                                child: Row(
                                  children: [
                                    // ── Colored Icon Box ──
                                    Container(
                                      width: 44.w,
                                      height: 44.w,
                                      decoration: BoxDecoration(
                                        color: items[index]
                                            .color, // unique color per item
                                        borderRadius:
                                        BorderRadius.circular(13.r),
                                      ),
                                      child: Icon(
                                        items[index].image,
                                        color: Colors.white,
                                        size: 26.sp,
                                      ),
                                    ),
                                    SizedBox(width: 14.w),

                                    Expanded(
                                      child: Text(
                                        items[index].name,
                                        style: TextStyle(
                                          fontSize: 16.5.sp,
                                          fontWeight: FontWeight.w600,
                                          color: _textDark,
                                        ),
                                      ),
                                    ),

                                    const Icon(
                                      Icons.arrow_forward_ios,
                                      size: 17,
                                      color: Color(0xFFB4B9C6),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              );
            }),
          ),

          // ---------- LOGOUT + CHANGE PASSWORD BUTTONS ----------
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 12.h),
              child: Row(
                children: [
                  // ---- CHANGE PASSWORD BUTTON ----
                  // Expanded(
                  //   child: ElevatedButton.icon(
                  //     style: ElevatedButton.styleFrom(
                  //       minimumSize: const Size(double.infinity, 45),
                  //       backgroundColor: const Color(0xFF00695C), // teal 800
                  //       shape: RoundedRectangleBorder(
                  //         borderRadius: BorderRadius.circular(10),
                  //       ),
                  //     ),
                  //     icon: const Icon(Icons.lock_outline_rounded,
                  //         color: Colors.white, size: 18),
                  //     label: const Text(
                  //       "Change Password",
                  //       style: TextStyle(color: Colors.white, fontSize: 13),
                  //       overflow: TextOverflow.ellipsis,
                  //     ),
                  //     onPressed: () {
                  //       Get.toNamed(RouteName.changepassword);
                  //     },
                  //   ),
                  // ),

                  // SizedBox(width: 10.w),

                  // ---- LOGOUT BUTTON ----
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        minimumSize: const Size(double.infinity, 54),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: const Color(0xFFFDE0E0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      icon: const Icon(Icons.logout,
                          color: Color(0xFFC22F2F), size: 22),
                      label: const Text(
                        "Logout",
                        style:
                        TextStyle(color: Color(0xFFC22F2F), fontSize: 15),
                      ),
                      onPressed: () async {
                        await PrefManager()
                            .writeValue(key: PrefConst.isLoggedIn, value: "No");
                        await PrefManager().clearPref();
                        Get.offAllNamed(RouteName.login_screen);
                        Get.snackbar("Logout", "Teacher/staff logged out successfully");
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}