import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../models/class_list_model.dart';
import '../models/classmodel.dart';
import '../models/sectionmodel.dart';
import '../models/session_model.dart' as session_model;

import '../controller/home_page_controller.dart'; // ✅ accessibleChildNames
import '../controller/parent_id_controller.dart';
import '../utils/app_snackbar.dart';

const Color axisMaroon = Color(0xFF97144D);

// ✅ Access names (Student module ke children me match honge)
// NOTE: Backend me jo activityName ho wahi yahan daalna.
const String kParentIdActivity = 'ShowParentId';
const String kViewParentIdActivity = 'ViewParentId';
const String kSearchParentIdActivity = 'SearchParentId';

class ParentIdPage extends StatefulWidget {
  const ParentIdPage({super.key});

  @override
  State<ParentIdPage> createState() => _ParentIdPageState();
}

class _ParentIdPageState extends State<ParentIdPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late ParentIdController controller;
  late Worker _tabWorker;

  // ✅ Access flags
  late bool _canView;
  late bool _canSearch;

  // ✅ View tab ka index (View hamesha pehle hota hai, isliye 0). null = View tab nahi hai
  int? _viewIndex;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ParentIdController>();

    // ✅ Access check
    final accessible = accessibleChildNames('Student');
    final bool hasSpecific = accessible.contains(kViewParentIdActivity) ||
        accessible.contains(kSearchParentIdActivity);
    final bool hasGeneral = accessible.contains(kParentIdActivity);

    // Agar specific names nahi aaye lekin "ShowParentId" ka access hai -> dono dikhao
    _canView = hasSpecific
        ? accessible.contains(kViewParentIdActivity)
        : hasGeneral;
    _canSearch = hasSpecific
        ? accessible.contains(kSearchParentIdActivity)
        : hasGeneral;

    final int tabCount = (_canView ? 1 : 0) + (_canSearch ? 1 : 0);
    _viewIndex = _canView ? 0 : null;

    _tabController = TabController(length: tabCount, vsync: this);

    // ✅ Listen to tabIndex change from controller and switch tab
    // Controller ka tabIndex == 1 ka matlab "View tab kholo"
    _tabWorker = ever(controller.tabIndex, (index) {
      if (index == 1 &&
          _viewIndex != null &&
          _viewIndex! < _tabController.length) {
        _tabController.animateTo(_viewIndex!);
      }
    });
  }

  @override
  void dispose() {
    _tabWorker.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Order: View Parent id pehle, Search Parent id baad me
    final List<Tab> tabs = [];
    final List<Widget> views = [];

    if (_canView) {
      tabs.add(const Tab(text: "View Parent id"));
      views.add(_viewTab());
    }
    if (_canSearch) {
      tabs.add(const Tab(text: "Search Parent id"));
      views.add(_addTab());
    }

    // ✅ Koi access nahi
    if (tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: axisMaroon,
          title: const Text(
            "View Parents Id",
            style: TextStyle(color: Colors.white),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
        body: const Center(child: Text('🚫 You do not have access')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: axisMaroon,
        title: Obx(() {
          if (controller.isSearching.value) {
            return TextField(
              controller: controller.searchController,
              autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: const InputDecoration(
                hintText: "Search by name, father, phone...",
                hintStyle: TextStyle(color: Colors.white70),
                border: InputBorder.none,
              ),
              onChanged: (value) => controller.updateSearchQuery(value),
            );
          }
          return const Text(
            "View Parents Id",
            style: TextStyle(color: Colors.white),
          );
        }),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        actions: [
          Obx(() => IconButton(
            icon: Icon(
              controller.isSearching.value ? Icons.close : Icons.search,
              color: Colors.white,
            ),
            onPressed: () => controller.toggleSearch(),
          )),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: tabs,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(10.0),
        child: TabBarView(
          controller: _tabController,
          children: views,
        ),
      ),
    );
  }

  // =========================
  // ADD TAB: filters
  // =========================
  Widget _addTab() {
    return Column(
      children: [
        _filtersCard(),
        SizedBox(height: 12.h),
      ],
    );
  }

  // =========================
  // VIEW TAB: table
  // =========================
  Widget _viewTab() {
    return Column(
      children: [
        Expanded(child: _tableCard()),
      ],
    );
  }

  // =========================
  // FILTER CARD
  // =========================
  Widget _filtersCard() {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Student Parent Id",
            style:
            TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 12.h),

          Row(
            children: [
              Expanded(child: _sessionDropdown()),
              SizedBox(width: 10.w),
              Expanded(child: _classDropdown()),
            ],
          ),

          SizedBox(height: 14.h),

          Row(
            children: [
              Expanded(child: _sectionDropdown()),
              SizedBox(width: 10.w),
              Expanded(child: SizedBox(height: 56.h)),
            ],
          ),

          SizedBox(height: 12.h),

          Align(
            alignment: Alignment.centerRight,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFAB1A5E), Color(0xFF97144D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed: () => controller.searchParentIdList(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: EdgeInsets.symmetric(
                      vertical: 12.h, horizontal: 16.w),
                ),
                child: const Text("Search",
                    style: TextStyle(color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sessionDropdown() {
    return Obx(() {
      if (controller.isLoading.value) {
        return SizedBox(
          height: 56.h,
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      return DropdownButtonFormField<session_model.sListDdata>(
        value: controller.selectedSession.value,
        isExpanded: true,
        hint: const Text("Select Session"),
        onChanged: (newVal) {
          controller.selectedSession.value = newVal;
          controller.session.value = newVal?.session ?? '';
        },
        items: controller.sessionList.map((s) {
          return DropdownMenuItem<session_model.sListDdata>(
            value: s,
            child: Text(s.session ?? "No session"),
          );
        }).toList(),
        decoration: InputDecoration(
          labelText: 'Session',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r)),
          filled: true,
          fillColor: Colors.white,
        ),
      );
    });
  }

  Widget _classDropdown() {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      return DropdownButtonFormField<ClassData>(
        value: controller.selectedClass.value,
        hint: const Text("Select Class"),
        isExpanded: true,
        items: controller.listDataa.map((item) {
          return DropdownMenuItem<ClassData>(
            value: item,
            child: Text(item.className),
          );
        }).toList(),
        onChanged: (val) => controller.setSelectedClass(val),
        decoration: const InputDecoration(
          labelText: 'Class',
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      );
    });
  }

  Widget _sectionDropdown() {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      return DropdownButtonFormField<ListDatta>(
        value: controller.selectedSection.value,
        hint: const Text("Select Section"),
        isExpanded: true,
        items: controller.sectionList.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(item.section ?? ""),
          );
        }).toList(),
        onChanged: controller.setSelectedSection,
        decoration: const InputDecoration(
          labelText: 'Section',
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
      );
    });
  }

  // ✅ NEW: Pull to refresh — class & section select na ho to message dikhao
  Future<void> _onPullToRefresh() async {
    if (controller.selectedClass.value == null ||
        controller.selectedSection.value == null) {
      AppSnackbar.error('Select class and section first', title: 'Required');
      return;
    }
    await controller.searchParentIdList();
  }

  Widget _tableCard() {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Parent Id List",
                  style: TextStyle(
                      fontSize: 18.sp, fontWeight: FontWeight.bold),
                ),
              ),
              Obx(() {
                final disabled =
                    controller.isLoading.value || controller.rows.isEmpty;
                return Row(
                  children: [
                    IconButton(
                      tooltip: "Share PDF",
                      onPressed: disabled
                          ? null
                          : () => controller.shareParentIdPdf(),
                      icon: const Icon(Icons.share),
                    ),
                  ],
                );
              }),
            ],
          ),
          SizedBox(height: 10.h),

          Expanded(
            // ✅ NEW: RefreshIndicator Obx ke bahar hai, taaki loading me bhi pull-to-refresh chalta rahe
            child: RefreshIndicator(
              onRefresh: _onPullToRefresh,
              child: Obx(() {
                if (controller.isLoading.value) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(height: 120.h),
                      const Center(child: CircularProgressIndicator()),
                    ],
                  );
                }

                // 🔍 Filtered rows ka use kiya hai
                final filteredList = controller.filteredRows;

                if (filteredList.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(height: 120.h),
                      const Center(child: Text("No Data Found")),
                    ],
                  );
                }

                return Scrollbar(
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    // ✅ NEW: chhoti list me bhi pull-to-refresh chale
                    physics: const AlwaysScrollableScrollPhysics(),
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text("S.No")),
                          DataColumn(label: Text("Registration No")),
                          DataColumn(label: Text("Student Name")),
                          DataColumn(label: Text("Father Name")),
                          DataColumn(label: Text("Class")),
                          DataColumn(label: Text("Section")),
                          DataColumn(label: Text("Mobile")),
                          DataColumn(label: Text("Parent Id")),
                          DataColumn(label: Text("Password")),
                        ],
                        rows: List.generate(filteredList.length, (i) {
                          final r = filteredList[i];
                          return DataRow(
                            cells: [
                              DataCell(Text("${i + 1}")),
                              DataCell(Text(r.registrationNo)),
                              DataCell(Text(r.studentName)),
                              DataCell(Text(r.fatherName)),
                              DataCell(Text(r.className)),
                              DataCell(Text(r.sectionName)),
                              DataCell(Text(r.phone)),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(r.parentId),
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(Icons.copy, size: 18, color: Colors.blue),
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(text: r.parentId));
                                        AppSnackbar.success("Parent ID Copied", title: 'Copied');
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(r.password),
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(Icons.copy, size: 18, color: Colors.blue),
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(text: r.password));
                                        AppSnackbar.success("Password Copied", title: 'Copied');
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}