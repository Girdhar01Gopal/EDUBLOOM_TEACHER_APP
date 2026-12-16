import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/home_page_controller.dart';
import '../controller/lead source type controller.dart';
import '../models/lead_source_type_model.dart';

// Teacher app brand color
const Color _kMaroon = Color(0xFF97144D);

// Tab access ke activityName (Leads module ke JSON se).
// Alag Add/View permission aaye to yahan naam badal dena.
const String _kAddAccess = 'LeadSourceType';
const String _kViewAccess = 'LeadSourceType';

class LeadSourceTypeScreen extends GetView<LeadSourceTypeController> {
  const LeadSourceTypeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accessible = accessibleChildNames('Leads');
    final canAdd = accessible.contains(_kAddAccess);
    final canView = accessible.contains(_kViewAccess);

    // View pehle, Add baad me
    final tabs = <Tab>[
      if (canView) const Tab(icon: Icon(Icons.view_list_outlined), text: "View"),
      if (canAdd) const Tab(icon: Icon(Icons.add_circle_outline), text: "Add"),
    ];
    final pages = <Widget>[
      if (canView) _ListTab(canEdit: canAdd),
      if (canAdd) const _AddTab(),
    ];

    if (tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            "Lead Source Type",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          backgroundColor: _kMaroon,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: const Center(child: Text("No access")),
      );
    }

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F5),
        appBar: AppBar(
          title: const Text(
            "Lead Source Type",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          backgroundColor: _kMaroon,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: tabs,
          ),
        ),
        body: TabBarView(children: pages),
      ),
    );
  }
}

// ─────────────────────────────────────────
// ADD / EDIT TAB
// ─────────────────────────────────────────
class _AddTab extends GetView<LeadSourceTypeController> {
  const _AddTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saving = controller.isSaving.value;
      final isEdit = controller.editingSourceId.value != 0;

      return Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEdit ? "Edit Source Type" : "Add Source Type",
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller.nameController,
                    decoration: InputDecoration(
                      labelText: "Source Type *",
                      hintText: "Enter Source Type",
                      filled: true,
                      fillColor: const Color(0xFFF1F1F1),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: _kMaroon),
                      ),
                      floatingLabelStyle: const TextStyle(color: _kMaroon),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F1F1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        const Text("Status",
                            style: TextStyle(fontWeight: FontWeight.w500)),
                        const Spacer(),
                        Text(
                          controller.isActive.value ? "Active" : "Inactive",
                          style: TextStyle(
                            color: controller.isActive.value
                                ? Colors.green.shade700
                                : Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Switch(
                          value: controller.isActive.value,
                          onChanged: saving
                              ? null
                              : (v) => controller.isActive.value = v,
                          activeColor: _kMaroon,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: saving ? null : controller.resetForm,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _kMaroon,
                          side: const BorderSide(color: _kMaroon),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6)),
                        ),
                        child: const Text("Reset"),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: saving ? null : () => controller.save(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 26, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6)),
                        ),
                        child: saving
                            ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                            : Text(isEdit ? "Update" : "Save"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (controller.isListLoading.value)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LinearProgressIndicator(
                color: _kMaroon,
                backgroundColor: Color(0xFFF5D9E4),
              ),
            ),
        ],
      );
    });
  }
}

// ─────────────────────────────────────────
// LIST TAB
// ─────────────────────────────────────────
class _ListTab extends GetView<LeadSourceTypeController> {
  // Edit button tabhi dikhega jab Add tab ka access ho
  final bool canEdit;
  const _ListTab({required this.canEdit});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _kMaroon,
      onRefresh: controller.fetchSourceTypes,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: TextField(
              controller: controller.searchController,
              onChanged: controller.onSearchChanged,
              decoration: InputDecoration(
                hintText: "Search source type...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _kMaroon),
                ),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isListLoading.value &&
                  controller.sourceTypeList.isEmpty) {
                return const Center(
                    child: CircularProgressIndicator(color: _kMaroon));
              }
              final list = controller.filteredList;
              if (list.isEmpty) {
                // ListView so pull-to-refresh also works on empty state
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120),
                    Center(
                      child: Text("No source types found",
                          style: TextStyle(color: Colors.grey)),
                    ),
                  ],
                );
              }
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) =>
                    _SourceTypeCard(item: list[i], canEdit: canEdit),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// CARD
// ─────────────────────────────────────────
class _SourceTypeCard extends GetView<LeadSourceTypeController> {
  final LeadSourceType item;
  final bool canEdit;
  const _SourceTypeCard({required this.item, required this.canEdit});

  @override
  Widget build(BuildContext context) {
    final activeColor = Colors.green.shade700;
    final inactiveColor = Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.sourceType,
              style:
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          Obx(() {
            final busy = controller.statusLoadingId.value == item.sourceId;
            if (busy) {
              return const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _kMaroon),
              );
            }
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => controller.toggleStatus(item),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: item.isActive
                      ? Colors.green.shade50
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.isActive ? "Active" : "Inactive",
                      style: TextStyle(
                        color: item.isActive ? activeColor : inactiveColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(Icons.swap_horiz_rounded,
                        size: 13,
                        color: item.isActive ? activeColor : inactiveColor),
                  ],
                ),
              ),
            );
          }),
          if (canEdit) ...[
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(4),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.edit, color: Colors.white, size: 18),
                onPressed: () {
                  controller.loadForEdit(item);
                  // Add tab last me hai (View pehle, Add baad me)
                  final tc = DefaultTabController.of(context);
                  tc.animateTo(tc.length - 1);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}