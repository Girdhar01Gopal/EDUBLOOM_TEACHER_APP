import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/map_foundational_skills_controller.dart';
import '../models/class_list_model.dart';
import '../models/classmodel.dart';
import '../models/foundational_skills_model.dart';

const Color _kMaroon = Color(0xFF97144D);

class MapFoundationalSkillsScreen extends StatefulWidget {
  const MapFoundationalSkillsScreen({super.key});

  @override
  State<MapFoundationalSkillsScreen> createState() =>
      _MapFoundationalSkillsScreenState();
}

class _MapFoundationalSkillsScreenState
    extends State<MapFoundationalSkillsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final MapFoundationalSkillsController controller =
  Get.find<MapFoundationalSkillsController>();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Screen khulte hi View list refresh
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.refreshViewList();
    });

    // View tab par wapas aate hi refresh
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _tabController.index == 0) {
        controller.refreshViewList();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          "Map Foundational Skills",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: _kMaroon,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.view_list), text: "View"),
            Tab(icon: Icon(Icons.add), text: "Add"),
          ],
        ),
      ),
      // neeche ke system buttons se content bachane ke liye
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tabController,
          children: const [
            _ViewTab(),
            _AddTab(),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ADD TAB
// ============================================================
class _AddTab extends GetView<MapFoundationalSkillsController> {
  const _AddTab();

  InputDecoration _dec(String label) => InputDecoration(
    labelText: "$label *",
    border: const OutlineInputBorder(),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: _kMaroon),
    ),
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    contentPadding:
    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  );

  Widget _ellipsis(String t) => Text(
    t,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    softWrap: false,
  );

  @override
  Widget build(BuildContext context) {
    return Obx(
          () => Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6.r,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Map Foundational Skills",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // ── Row 1: Class + Section ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _classDropdown()),
                      SizedBox(width: 12.w),
                      Expanded(child: _sectionDropdown()),
                    ],
                  ),
                  SizedBox(height: 14.h),

                  // ── Row 2: Foundational Skill ──
                  _skillsDropdown(),
                  SizedBox(height: 14.h),

                  // ── Row 3: Level ──
                  SizedBox(
                    width: 250.w,
                    child: TextFormField(
                      controller: controller.levelController,
                      decoration: _dec("Level"),
                    ),
                  ),
                  SizedBox(height: 18.h),

                  // ── Save Button ──
                  Obx(() => SizedBox(
                    width: 120.w,
                    height: 46.h,
                    child: ElevatedButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : controller.saveMapFoundationalSkill,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade700,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                      child: controller.isSaving.value
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child:
                        CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Text(
                        "Save",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  )),
                ],
              ),
            ),
          ),

          // ── Page loader ──
          if (controller.isPageLoading.value)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }

  // ── Class Dropdown ──
  Widget _classDropdown() {
    return Obx(() => DropdownButtonFormField<ClassData>(
      value: controller.selectedClass.value,
      isExpanded: true,
      menuMaxHeight: 300,
      hint: _ellipsis("Select Class"),
      items: controller.classList
          .map((c) => DropdownMenuItem<ClassData>(
        value: c,
        child: _ellipsis(c.className),
      ))
          .toList(),
      onChanged: (v) => controller.selectedClass.value = v,
      decoration: _dec("Class"),
    ));
  }

  // ── Section Dropdown ──
  Widget _sectionDropdown() {
    return Obx(() => DropdownButtonFormField<dynamic>(
      value: controller.selectedSection.value,
      isExpanded: true,
      menuMaxHeight: 300,
      hint: _ellipsis("Select Section"),
      decoration: _dec("Section"),
      items: controller.sectionList
          .map((s) => DropdownMenuItem<dynamic>(
        value: s,
        child: _ellipsis((s.section ?? "").toString()),
      ))
          .toList(),
      onChanged: (v) => controller.selectedSection.value = v,
    ));
  }

  // ── Foundational Skills Dropdown ──
  Widget _skillsDropdown() {
    return Obx(() => DropdownButtonFormField<FoundationalSkillItem>(
      value: controller.selectedSkill.value,
      isExpanded: true,
      menuMaxHeight: 300,
      hint: _ellipsis("Select Foundational Skill"),
      decoration: _dec("Foundational Skill"),
      items: controller.foundationalSkillList
          .map((item) => DropdownMenuItem<FoundationalSkillItem>(
        value: item,
        child: _ellipsis(item.foundationalSkills),
      ))
          .toList(),
      onChanged: (v) => controller.selectedSkill.value = v,
    ));
  }
}

// ============================================================
// VIEW TAB
// ============================================================
class _ViewTab extends StatefulWidget {
  const _ViewTab();

  @override
  State<_ViewTab> createState() => _ViewTabState();
}

class _ViewTabState extends State<_ViewTab> {
  final MapFoundationalSkillsController controller =
  Get.find<MapFoundationalSkillsController>();
  final ScrollController verticalCtrl = ScrollController();
  final ScrollController horizontalCtrl = ScrollController();
  final DateFormat df = DateFormat("dd-MMM-yyyy");

  @override
  void dispose() {
    verticalCtrl.dispose();
    horizontalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final list = controller.mapFoundationalSkillList;

      return Padding(
        padding: EdgeInsets.all(16.w),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 6.r,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Map Foundational Skills List",
                      style: TextStyle(
                          fontSize: 16.sp, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: "Refresh",
                    onPressed: controller.isListLoading.value
                        ? null
                        : controller.refreshViewList,
                    icon: controller.isListLoading.value
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.refresh),
                  ),
                ],
              ),
              SizedBox(height: 12.h),

              // ── Table ──
              Expanded(
                // Full loader sirf tab jab list khali ho
                child: controller.isListLoading.value && list.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                  onRefresh: controller.refreshViewList,
                  child: list.isEmpty
                      ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 180),
                      Center(child: Text("No data found.")),
                    ],
                  )
                      : _table(),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _table() {
    final list = controller.mapFoundationalSkillList;

    return Scrollbar(
      controller: verticalCtrl,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: verticalCtrl,
        physics: const AlwaysScrollableScrollPhysics(),
        child: SingleChildScrollView(
          controller: horizontalCtrl,
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(Colors.grey.shade100),
            border: TableBorder.all(
              color: Colors.grey.shade200,
              width: 1,
            ),
            columnSpacing: 24,
            columns: const [
              DataColumn(label: Text("S.no")),
              DataColumn(label: Text("Class")),
              DataColumn(label: Text("Section")),
              DataColumn(label: Text("Foundational Skill")),
              DataColumn(label: Text("Level")),
              DataColumn(label: Text("Create Date")),
              DataColumn(label: Text("Create By")),
            ],
            rows: List.generate(list.length, (index) {
              final item = list[index];

              return DataRow(cells: [
                DataCell(Text("${index + 1}")),
                DataCell(Text(item.className ?? "")),
                DataCell(Text(item.section ?? "-")),
                DataCell(Text(item.foundationalSkills ?? "")),
                DataCell(Text(item.level ?? "")),
                DataCell(Text(
                  item.createDate == null
                      ? ""
                      : df.format(item.createDate!),
                )),
                DataCell(Text(item.createBy ?? "")),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}