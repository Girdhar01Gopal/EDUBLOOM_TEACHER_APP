// ============================================================
// FILE PATH: lib/pages/students_import_screen.dart
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../controller/home_page_controller.dart'; // 🆕 accessibleChildNames ke liye
import '../controller/student_controller.dart';
import '../models/sectionmodel.dart';
import '../models/session_model.dart' as session_model;

// ─── Palette ───────────────────────────────────────────────
const _teal = Color(0xFF97144D);
const _tealLight = Color(0xFFC2185B);
const _surface = Color(0xFFFFFFFF);
const _textPrimary = Color(0xFF1A2B3C);
const _textSecondary = Color(0xFF607D8B);

class StudentsImportScreen extends StatelessWidget {
  const StudentsImportScreen({super.key});

  StudentController get controller => Get.isRegistered<StudentController>()
      ? Get.find<StudentController>()
      : Get.put(StudentController());

  @override
  Widget build(BuildContext context) {
    final c = controller;

    // 🆕 Access check: jis ka access hai sirf wahi tab dikhega
    final accessible = accessibleChildNames('Student');
    final bool canExport = accessible.contains('StudentExport');
    final bool canImport = accessible.contains('StudentsImport');

    final List<Tab> tabs = [];
    final List<Widget> tabViews = [];

    if (canExport) {
      tabs.add(const Tab(
          icon: Icon(Icons.file_download_outlined, size: 20),
          text: 'Export'));
      tabViews.add(_exportTab(c));
    }
    if (canImport) {
      tabs.add(const Tab(
          icon: Icon(Icons.upload_file, size: 20), text: 'Import'));
      tabViews.add(_importTab(c));
    }

    // 🆕 Dono ka access nahi hai
    if (tabs.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _teal,
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text(
            "Students Import/Export",
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 17),
          ),
        ),
        body: const Center(
          child: Text('You do not have access to this module.'),
        ),
      );
    }

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _teal,
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text(
            "Students Import/Export",
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 17),
          ),
          // 🆕 TabBar sirf tab dikhega jab 1 se zyada tab ho
          bottom: tabs.length > 1
              ? TabBar(
            indicator: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(30),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13),
            tabs: tabs,
          )
              : null,
        ),
        body: TabBarView(children: tabViews),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 1 — EXPORT
  // ═══════════════════════════════════════════════════════════
  Widget _exportTab(StudentController c) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Export Class Students (Excel) ───────
          Text("Export Class Students",
              style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary)),
          SizedBox(height: 10.h),

          // ── 🆕 Session dropdown (API se, current session by default selected) ──
          Obx(() => DropdownButtonFormField<session_model.sListDdata>(
            value: c.selectedSession.value,
            hint: const Text("Select Session"),
            isExpanded: true,
            onChanged: (v) {
              if (v != null) c.setSelectedSession(v);
            },
            items: c.sessionList
                .map((s) => DropdownMenuItem(
                value: s, child: Text('${s.session ?? ''}')))
                .toList(),
            decoration:
            _dropDeco('Select Session', Icons.calendar_month_outlined),
          )),
          SizedBox(height: 12.h),

          Obx(() => DropdownButtonFormField<ClassItem>(
            value: c.exportClass.value,
            hint: const Text("Select Class"),
            isExpanded: true,
            onChanged: (v) => c.exportClass.value = v,
            items: c.classes
                .map((e) => DropdownMenuItem(
                value: e, child: Text(e.className)))
                .toList(),
            decoration: _dropDeco('Select Class', Icons.class_outlined),
          )),
          SizedBox(height: 12.h),
          Obx(() => DropdownButtonFormField<ListDatta>(
            value: c.exportSection.value,
            hint: const Text("Select Section"),
            isExpanded: true,
            onChanged: (v) => c.exportSection.value = v,
            items: c.sectionList
                .map((s) => DropdownMenuItem(
                value: s, child: Text(s.section ?? 'No section')))
                .toList(),
            decoration:
            _dropDeco('Select Section', Icons.group_outlined),
          )),
          SizedBox(height: 14.h),
          Obx(() => SizedBox(
            width: double.infinity,
            height: 52.h,
            child: OutlinedButton.icon(
              onPressed:
              c.isExporting.value ? null : c.exportClassStudents,
              icon: c.isExporting.value
                  ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: const CircularProgressIndicator(
                    strokeWidth: 2, color: _teal),
              )
                  : const Icon(Icons.file_download_outlined,
                  color: _teal),
              label: Text(
                c.isExporting.value
                    ? 'Exporting...'
                    : 'Export Students Excel',
                style: TextStyle(
                    color: _teal,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _teal, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
              ),
            ),
          )),

          // ── 🆕 All Students Details ───────
          SizedBox(height: 20.h),
          const Divider(),
          SizedBox(height: 14.h),
          Text("All Students Details",
              style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary)),
          SizedBox(height: 10.h),
          Obx(() => SizedBox(
            width: double.infinity,
            height: 52.h,
            child: ElevatedButton.icon(
              onPressed:
              c.isExportingAll.value ? null : c.exportAllStudents,
              icon: c.isExportingAll.value
                  ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: const CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
                  : const Icon(Icons.table_chart_outlined,
                  color: Colors.white),
              label: Text(
                c.isExportingAll.value
                    ? 'Exporting...'
                    : 'Export All Students',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF28A745),
                disabledBackgroundColor:
                const Color(0xFF28A745).withOpacity(0.6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
              ),
            ),
          )),

          // ── 🆕 All Daycare Students Details ───────
          SizedBox(height: 20.h),
          const Divider(),
          SizedBox(height: 14.h),
          Text("All Daycare Students Details",
              style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary)),
          SizedBox(height: 10.h),
          Obx(() => SizedBox(
            width: double.infinity,
            height: 52.h,
            child: ElevatedButton.icon(
              onPressed: c.isExportingDaycare.value
                  ? null
                  : c.exportDaycareStudents,
              icon: c.isExportingDaycare.value
                  ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: const CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
                  : const Icon(Icons.child_care, color: Colors.white),
              label: Text(
                c.isExportingDaycare.value
                    ? 'Exporting...'
                    : 'Export Daycare Students',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF17A2B8),
                disabledBackgroundColor:
                const Color(0xFF17A2B8).withOpacity(0.6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
              ),
            ),
          )),
          SizedBox(height: 20.h),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB 2 — IMPORT
  // ═══════════════════════════════════════════════════════════
  Widget _importTab(StudentController c) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Info card ──────────────────────────────
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: _teal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: _teal.withOpacity(0.15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: _teal, size: 18),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    "1. Download the format and fill in the students' data.\n"
                        "2. Choose the filled file (.xlsx).\n"
                        "3. Tap Import.\n"
                        "Class and Section names must match the ones in the app.",
                    style: TextStyle(
                        color: _teal,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),

          // ── Download format ────────────────────────
          Text("Download xlsx format",
              style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary)),
          SizedBox(height: 10.h),
          Obx(() => SizedBox(
            width: double.infinity,
            height: 52.h,
            child: OutlinedButton.icon(
              onPressed: c.isDownloadingFormat.value
                  ? null
                  : c.downloadImportFormat,
              icon: c.isDownloadingFormat.value
                  ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: const CircularProgressIndicator(
                    strokeWidth: 2, color: _teal),
              )
                  : const Icon(Icons.download_outlined, color: _teal),
              label: Text(
                c.isDownloadingFormat.value
                    ? 'Downloading...'
                    : 'Download Data Format',
                style: TextStyle(
                    color: _teal,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _teal, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r)),
              ),
            ),
          )),

          SizedBox(height: 24.h),

          // ── Upload Excel file ──────────────────────
          Text("Upload Excel File",
              style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary)),
          SizedBox(height: 10.h),
          Obx(() {
            final hasFile = c.importFileName.value.isNotEmpty;
            return Container(
              width: double.infinity,
              padding:
              EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                    color: hasFile
                        ? _teal.withOpacity(0.4)
                        : Colors.grey.shade300),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ],
              ),
              child: Row(
                children: [
                  Icon(Icons.description_outlined,
                      color: hasFile ? _teal : _tealLight),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      hasFile ? c.importFileName.value : 'No file chosen',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13.sp,
                          color: hasFile ? _textPrimary : _textSecondary,
                          fontWeight:
                          hasFile ? FontWeight.w600 : FontWeight.w400),
                    ),
                  ),
                  if (hasFile)
                    IconButton(
                      onPressed: c.clearImportFile,
                      icon: const Icon(Icons.close, size: 18),
                      color: Colors.grey,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  SizedBox(width: 6.w),
                  TextButton(
                    onPressed: c.pickImportFile,
                    child: Text("Choose File",
                        style: TextStyle(
                            color: _teal,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.sp)),
                  ),
                ],
              ),
            );
          }),

          SizedBox(height: 16.h),

          // ── Import button ──────────────────────────
          Obx(() => SizedBox(
            width: double.infinity,
            height: 52.h,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFAD1457), Color(0xFF97144D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14.r),
                boxShadow: [
                  BoxShadow(
                      color: _teal.withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4))
                ],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r)),
                ),
                icon: c.isImporting.value
                    ? SizedBox(
                  width: 18.w,
                  height: 18.w,
                  child: const CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : const Icon(Icons.upload_file, color: Colors.white),
                label: Text(
                  c.isImporting.value ? 'Importing...' : 'Import',
                  style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
                onPressed: c.isImporting.value ? null : c.importStudents,
              ),
            ),
          )),

          SizedBox(height: 10.h),
          Text("Accepted: .xlsx",
              style: TextStyle(color: _textSecondary, fontSize: 12.sp)),

          // ── 🆕 Excel me mili galtiyan (row-wise) ───
          Obx(() {
            if (c.importErrors.isEmpty) return const SizedBox.shrink();
            final shown = c.importErrors.take(10).toList();
            final more = c.importErrors.length - shown.length;
            return Container(
              width: double.infinity,
              margin: EdgeInsets.only(top: 14.h),
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.red.withOpacity(0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.error_outline,
                          size: 18, color: Colors.red.shade600),
                      SizedBox(width: 6.w),
                      Text(
                        'Please fix these rows in the Excel file',
                        style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.red.shade700),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  ...shown.map((e) => Padding(
                    padding: EdgeInsets.only(bottom: 4.h),
                    child: Text('• $e',
                        style: TextStyle(
                            fontSize: 12.sp,
                            color: _textPrimary,
                            height: 1.4)),
                  )),
                  if (more > 0)
                    Text('+ $more more',
                        style: TextStyle(
                            fontSize: 12.sp,
                            color: _textSecondary,
                            fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }),
          SizedBox(height: 20.h),
        ],
      ),
    );
  }

  InputDecoration _dropDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: _textSecondary, fontSize: 14.sp),
      prefixIcon: Icon(icon, size: 20, color: _tealLight),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: _teal, width: 1.5),
      ),
      filled: true,
      fillColor: _surface,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
    );
  }
}