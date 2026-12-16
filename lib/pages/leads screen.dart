import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/home_page_controller.dart';
import '../controller/leads controller.dart';
import '../models/leads model.dart';


// Teacher app brand color
const Color _kMaroon = Color(0xFF97144D);
const Color _kMaroonLight = Color(0xFFF5D9E4);

// Tab access ke activityName (Leads module ke JSON se).
const String _kAddAccess = 'AddLeads';
const String _kViewAccess = 'LeadsView';

class LeadsScreen extends GetView<LeadsController> {
  const LeadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accessible = accessibleChildNames('Leads');
    final canAdd = accessible.contains(_kAddAccess);
    final canView = accessible.contains(_kViewAccess);

    // View pehle, Add baad me
    final tabs = <Tab>[
      if (canView) const Tab(icon: Icon(Icons.view_list_outlined), text: "View Leads"),
      if (canAdd) const Tab(icon: Icon(Icons.person_add_alt_1_outlined), text: "Add Lead"),
    ];
    final pages = <Widget>[
      if (canView) const _ViewLeadsTab(),
      if (canAdd) const _AddLeadTab(),
    ];

    if (tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            "Leads",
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
            "Leads",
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

// ═══════════════════════ TAB — Add / Edit Lead ═══════════════════════
class _AddLeadTab extends GetView<LeadsController> {
  const _AddLeadTab();

  InputDecoration _dec(String label, {bool required = true}) {
    return InputDecoration(
      labelText: required ? "$label *" : label,
      filled: true,
      fillColor: const Color(0xFFF1F1F1),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saving = controller.isSaving.value;
      final isEdit = controller.editingLeadId.value != 0;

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
                    isEdit ? "Edit Lead" : "Add Lead",
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),

                  // ── Child details ──
                  _sectionTitle("Child Details"),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _classDropdown()),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: controller.ageController,
                          keyboardType: TextInputType.number,
                          decoration: _dec("Age", required: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller.childNameController,
                    decoration: _dec("Child Name"),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _dateField(
                          context,
                          label: "DOB",
                          value: controller.selectedDob,
                          firstDate: DateTime(1990),
                          lastDate: DateTime.now(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: controller.leadNoController,
                          readOnly: true, // Lead No = leadId (server generated)
                          decoration: _dec("Lead No", required: false),
                        ),
                      ),
                    ],
                  ),

                  // ── Parent / contact ──
                  const SizedBox(height: 20),
                  _sectionTitle("Parent / Contact Details"),
                  TextField(
                    controller: controller.parentsNameController,
                    decoration: _dec("Parents Name"),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller.mobileNoController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: _dec("Mobile No"),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: controller.contactNoController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: _dec("Contact No", required: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller.emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _dec("Email", required: false),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller.detailsEnquiryController,
                    maxLines: 2,
                    decoration: _dec("Enquiry Details", required: false),
                  ),

                  // ── Lead tracking ──
                  const SizedBox(height: 20),
                  _sectionTitle("Lead Tracking"),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _stringDropdown(
                          label: "Source Type",
                          value: controller.selectedSourceType,
                          options: () => controller.sourceTypeOptions,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _stringDropdown(
                          label: "Status",
                          value: controller.selectedStatus,
                          options: () => controller.statusOptions,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _stringDropdown(
                          label: "Follow Up By",
                          value: controller.selectedFollowUpby,
                          options: () => controller.followUpByOptions,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: controller.followUpNameController,
                          decoration: _dec("Follow Up Name", required: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _dateField(
                          context,
                          label: "Follow Up Date",
                          value: controller.selectedDateFollowUp,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: controller.followUpActionController,
                          decoration:
                          _dec("Follow Up Action", required: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller.followUpDetailsController,
                    maxLines: 2,
                    decoration: _dec("Follow Up Details", required: false),
                  ),

                  // ── Buttons ──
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
                        onPressed: saving ? null : () => controller.saveLead(),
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
                            : Text(isEdit ? "Update Lead" : "Save Lead"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (controller.isFormLoading.value)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LinearProgressIndicator(
                color: _kMaroon,
                backgroundColor: _kMaroonLight,
              ),
            ),
        ],
      );
    });
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
            fontSize: 13, fontWeight: FontWeight.w700, color: _kMaroon),
      ),
    );
  }

  // Class dropdown: value is the classId, so it always matches an item
  // even after the class list reloads.
  Widget _classDropdown() {
    return Obx(() {
      final options = controller.classOptions;
      final sel = controller.selectedClassId.value;
      final valid = sel != null && options.any((o) => o.key == sel);

      return DropdownButtonFormField<int>(
        value: valid ? sel : null,
        isExpanded: true,
        hint: const Text("Select"),
        items: options
            .map((o) => DropdownMenuItem<int>(
          value: o.key,
          child: Text(o.value, overflow: TextOverflow.ellipsis),
        ))
            .toList(),
        onChanged: (v) => controller.selectedClassId.value = v,
        decoration: _dec("Class"),
      );
    });
  }

  Widget _stringDropdown({
    required String label,
    required Rx<String?> value,
    required List<String> Function() options,
  }) {
    return Obx(() {
      final items = options();
      final sel = value.value;

      return DropdownButtonFormField<String>(
        value: (sel != null && items.contains(sel)) ? sel : null,
        isExpanded: true,
        hint: const Text("Select"),
        items: items
            .map((s) => DropdownMenuItem<String>(
          value: s,
          child: Text(s, overflow: TextOverflow.ellipsis),
        ))
            .toList(),
        onChanged: (v) => value.value = v,
        decoration: _dec(label, required: false),
      );
    });
  }

  DateTime _clamp(DateTime d, DateTime first, DateTime last) {
    if (d.isBefore(first)) return first;
    if (d.isAfter(last)) return last;
    return d;
  }

  Widget _dateField(
      BuildContext context, {
        required String label,
        required Rx<DateTime?> value,
        required DateTime firstDate,
        required DateTime lastDate,
      }) {
    return Obx(() {
      final d = value.value;
      return InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: _clamp(d ?? DateTime.now(), firstDate, lastDate),
            firstDate: firstDate,
            lastDate: lastDate,
            builder: (ctx, child) => Theme(
              data: Theme.of(ctx).copyWith(
                colorScheme: const ColorScheme.light(primary: _kMaroon),
              ),
              child: child!,
            ),
          );
          if (picked != null) value.value = picked;
        },
        child: InputDecorator(
          decoration: _dec(label, required: false).copyWith(
            suffixIcon: const Icon(Icons.calendar_today, size: 18),
          ),
          child: Text(
            d == null ? "Select date" : DateFormat('dd/MM/yyyy').format(d),
            style: TextStyle(
              color: d == null ? Colors.grey.shade600 : Colors.black87,
            ),
          ),
        ),
      );
    });
  }
}

// ═══════════════════════ TAB — View Leads ═══════════════════════
class _ViewLeadsTab extends GetView<LeadsController> {
  const _ViewLeadsTab();

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _kMaroon,
      onRefresh: controller.fetchLeads,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: TextField(
              controller: controller.searchController,
              onChanged: controller.onSearchChanged,
              decoration: InputDecoration(
                hintText: "Search by child, parent, mobile, status...",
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
                  controller.leadsList.isEmpty) {
                return const Center(
                    child: CircularProgressIndicator(color: _kMaroon));
              }
              final list = controller.filteredLeads;
              if (list.isEmpty) {
                // ListView so pull-to-refresh also works on empty state
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120),
                    Center(
                      child: Text("No leads found",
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
                itemBuilder: (_, i) => _LeadCard(item: list[i]),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _LeadCard extends GetView<LeadsController> {
  final Lead item;
  const _LeadCard({required this.item});

  // EDIT HIDDEN: edit abhi disabled hai (backend update support nahi karta).
  // Wapas chalu karne ke liye niche ke commented code ko uncomment karo.
  // ignore: unused_element
  void _edit(BuildContext context) {
    controller.loadForEdit(item);
    // Add tab last me hai (View pehle, Add baad me)
    final tc = DefaultTabController.of(context);
    tc.animateTo(tc.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final hasStatus = (item.status ?? '').trim().isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _showDetailsDialog(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
        ),
        // Left: all info (takes remaining width).
        // Right: edit button (currently hidden/commented out).
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Child name (up to 2 lines, never overflows)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      item.childName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (hasStatus) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kMaroonLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        item.status!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kMaroon,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _stat("Parent", item.parentsName),
                      _stat("Mobile", item.mobileNo ?? '—'),
                      _stat("Class", item.className ?? '—'),
                      _stat("Source", item.sourceType ?? '—'),
                      _stat("Follow Up By", item.followUpby ?? '—'),
                    ],
                  ),
                ],
              ),
            ),

            // ───── EDIT ICON (HIDDEN) ─────
            // const SizedBox(width: 10),
            // Container(
            //   width: 34,
            //   height: 34,
            //   decoration: BoxDecoration(
            //     color: Colors.orange,
            //     borderRadius: BorderRadius.circular(4),
            //   ),
            //   child: IconButton(
            //     padding: EdgeInsets.zero,
            //     icon: const Icon(Icons.edit, color: Colors.white, size: 18),
            //     onPressed: () => _edit(context),
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  void _showDetailsDialog(BuildContext context) {
    String fmt(DateTime? d) =>
        d == null ? '—' : DateFormat('dd/MM/yyyy').format(d);
    String s(String? v) => (v == null || v.trim().isEmpty) ? '—' : v;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item.childName),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Lead No = leadId
                _detailRow("Lead No", item.leadId.toString()),
                _detailRow("Class", s(item.className)),
                _detailRow("Age", s(item.age)),
                _detailRow("DOB", fmt(item.dob)),
                const Divider(height: 20),
                _detailRow("Parents Name", s(item.parentsName)),
                _detailRow("Mobile No", s(item.mobileNo)),
                _detailRow("Contact No", s(item.contactNo)),
                _detailRow("Email", s(item.email)),
                _detailRow("Enquiry Details", s(item.detailsEnquiry)),
                const Divider(height: 20),
                _detailRow("Source Type", s(item.sourceType)),
                _detailRow("Status", s(item.status)),
                _detailRow("Follow Up By", s(item.followUpby)),
                _detailRow("Follow Up Name", s(item.followUpName)),
                _detailRow("Follow Up Date", fmt(item.dateFollowUp)),
                _detailRow("Follow Up Action", s(item.followUpAction)),
                _detailRow("Follow Up Details", s(item.followUpDetails)),
                const Divider(height: 20),
                _detailRow("Session", s(item.session)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text("Close", style: TextStyle(color: _kMaroon)),
          ),

          // ───── EDIT BUTTON IN DIALOG (HIDDEN) ─────
          // ElevatedButton(
          //   onPressed: () {
          //     Navigator.of(dialogContext).pop();
          //     _edit(context);
          //   },
          //   style: ElevatedButton.styleFrom(
          //     backgroundColor: Colors.orange,
          //     foregroundColor: Colors.white,
          //   ),
          //   child: const Text("Edit"),
          // ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600)),
        Text(value,
            style:
            const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}