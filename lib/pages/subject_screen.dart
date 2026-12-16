import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controller/home_page_controller.dart'; // ✅ accessibleChildNames
import '../controller/subject_controller.dart';

// ✅ Axis Bank brand color
const Color kAxisMaroon = Color(0xFF97144D);

// ✅ Access names (Master module ke children me match honge)
// NOTE: Backend me jo activityName ho wahi yahan daalna.
const String kSubjectActivity = 'Subject';
const String kViewSubjectActivity = 'ViewSubject';
const String kAddSubjectActivity = 'AddSubject';

class SubjectScreen extends GetView<SubjectController> {
  @override
  Widget build(BuildContext context) {
    // ✅ Access check
    final accessible = accessibleChildNames('Master');
    final bool hasSpecific = accessible.contains(kViewSubjectActivity) ||
        accessible.contains(kAddSubjectActivity);
    final bool hasGeneral = accessible.contains(kSubjectActivity);

    // Agar specific names nahi aaye lekin "Subject" ka access hai -> dono dikhao
    final bool canView = hasSpecific
        ? accessible.contains(kViewSubjectActivity)
        : hasGeneral;
    final bool canAdd = hasSpecific
        ? accessible.contains(kAddSubjectActivity)
        : hasGeneral;

    // ✅ Order: View Subjects pehle, Post Subject baad me
    final List<Tab> tabs = [];
    final List<Widget> views = [];

    if (canView) {
      tabs.add(const Tab(
        icon: Icon(Icons.list, color: Colors.white),
        text: 'View Subjects',
      ));
      views.add(const ViewSubjectTab());
    }
    if (canAdd) {
      tabs.add(const Tab(
        icon: Icon(Icons.add, color: Colors.white),
        text: 'Post Subject',
      ));
      views.add(const PostSubjectTab());
    }

    // ✅ Koi access nahi
    if (tabs.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: const Text(
            '📚 Subject Management',
            style: TextStyle(color: Colors.white),
          ),
          centerTitle: true,
          backgroundColor: kAxisMaroon,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
        body: const Center(child: Text('🚫 You do not have access')),
      );
    }

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: const Text(
            '📚 Subject Management',
            style: TextStyle(color: Colors.white), // Text color set to white
          ),
          centerTitle: true,
          backgroundColor: kAxisMaroon, // AppBar color
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          bottom: TabBar(
            tabs: tabs,
            labelColor: Colors.white, // Text color in TabBar
            unselectedLabelColor: Colors.white, // Unselected Tab Text color
          ),
        ),
        body: TabBarView(
          children: views,
        ),
      ),
    );
  }
}

class PostSubjectTab extends GetView<SubjectController> {
  const PostSubjectTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(24.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '➕ Add New Subject',
            style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 20.h),
          TextField(
            controller: controller.subject,
            decoration: InputDecoration(
              labelText: 'Subject Name',
              hintText: 'Enter subject (e.g., Mathematics)',
              prefixIcon: Icon(Icons.book),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          SizedBox(height: 30.h),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () async {
                // ✅ controller.postSubject() already shows the success/failure
                // snackbar and clears the field on success — no need to repeat it here.
                await controller.postSubject(context);
              },
              icon: Icon(Icons.check, color: Colors.white),
              label: Text('Submit', style: TextStyle(fontSize: 18.sp, color: Colors.white)),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                backgroundColor: Colors.pink.shade500,
                disabledForegroundColor: Colors.pink.shade300.withOpacity(0.38),
                disabledBackgroundColor: Colors.pink.shade300.withOpacity(0.12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ViewSubjectTab extends GetView<SubjectController> {
  const ViewSubjectTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ✅ NEW: Search bar right below the AppBar
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 4.h),
          child: TextField(
            onChanged: controller.updateSearchQuery,
            decoration: InputDecoration(
              hintText: 'Search subject...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 12.w),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refreshData,
            child: Obx(() {
              final list = controller.subjectdata.value.listData;

              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (list == null || list.isEmpty) {
                return const Center(child: Text("📭 No subjects available"));
              }

              // latest first
              final sorted = List.of(list);
              sorted.sort((a, b) => (b.subjectId ?? 0).compareTo(a.subjectId ?? 0));

              // ✅ NEW: apply search filter (subject name, case-insensitive)
              final query = controller.searchQuery.value.trim().toLowerCase();
              final subjects = query.isEmpty
                  ? sorted
                  : sorted
                  .where((s) => (s.subject ?? '').toLowerCase().contains(query))
                  .toList();

              if (subjects.isEmpty) {
                return const Center(child: Text("🔍 No matching subjects"));
              }

              return ListView.separated(
                padding: EdgeInsets.all(16.r),
                itemCount: subjects.length,
                separatorBuilder: (_, __) => SizedBox(height: 10.h),
                itemBuilder: (context, index) {
                  final s = subjects[index];

                  final title = (s.subject ?? '').trim();
                  final sid = s.subjectId;

                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16.r),
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: kAxisMaroon.withOpacity(0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: kAxisMaroon.withOpacity(0.2), width: 1.2),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                      child: Row(
                        children: [
                          // Left icon badge
                          Container(
                            width: 52.w,
                            height: 52.w,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [kAxisMaroon.withOpacity(0.8), kAxisMaroon],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: Icon(Icons.menu_book_rounded, color: Colors.white, size: 26.sp),
                          ),
                          SizedBox(width: 14.w),
                          // Text content
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title.isEmpty ? "-" : title,
                                  style: TextStyle(
                                    fontSize: 17.sp,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Row(
                                  children: [
                                    // Container(
                                    //   padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                    //   decoration: BoxDecoration(
                                    //     color: Colors.teal.shade50,
                                    //     borderRadius: BorderRadius.circular(20.r),
                                    //     border: Border.all(color: Colors.teal.shade200),
                                    //   ),
                                    //   child: Row(
                                    //     mainAxisSize: MainAxisSize.min,
                                    //     children: [
                                    //       // Icon(Icons.tag_rounded, size: 13.sp, color: Colors.teal.shade700),
                                    //       // SizedBox(width: 4.w),
                                    //       // Text(
                                    //       //   "ID: ${sid ?? '-'}",
                                    //       //   style: TextStyle(
                                    //       //     fontSize: 12.sp,
                                    //       //     fontWeight: FontWeight.w600,
                                    //       //     color: Colors.teal.shade700,
                                    //       //   ),
                                    //       // ),
                                    //     ],
                                    //   ),
                                    // ),
                                    SizedBox(width: 8.w),
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(20.r),
                                        border: Border.all(color: Colors.green.shade200),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check_circle_rounded, size: 13.sp, color: Colors.green.shade700),
                                          SizedBox(width: 4.w),
                                          Text(
                                            "Active",
                                            style: TextStyle(
                                              fontSize: 12.sp,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.green.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Edit button
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(10.r),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: IconButton(
                              tooltip: "Edit",
                              icon: Icon(Icons.edit_rounded, color: Colors.orange.shade700, size: 20.sp),
                              onPressed: () => controller.openEditSubjectDialog(context, s),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _chip(String text, IconData icon, {Color? bg, Color? fg}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: bg ?? Colors.blue.shade50,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: (fg ?? Colors.blue.shade700).withOpacity(.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.sp, color: fg ?? Colors.blue.shade700),
          SizedBox(width: 6.w),
          Text(
            text,
            style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: fg ?? Colors.blue.shade700),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshData() async {
    await controller.fetchsubjectdata();
  }
}