import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';

import '../controller/student_controller.dart';
import '../models/routeno.dart';
import '../models/student_model.dart';
import '../utils/app_snackbar.dart';

// ─── Palette ───────────────────────────────────────────────
const _teal = Color(0xFF99144E);
const _tealLight = Color(0xFFC17294);
const _surface = Color(0xFFFFFFFF);
const _cardBg = Color(0xFFF8FFFE);
const _textPrimary = Color(0xFF1A2B3C);
const _textSecondary = Color(0xFF607D8B);

class StudentDetailScreen extends StatefulWidget {
  final StudentData student;
  final bool showEdit; // Ye line add karein
  const StudentDetailScreen({super.key, required this.student, this.showEdit = true}); // showEdit add karein

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  late StudentData student;

  @override
  void initState() {
    super.initState();
    student = widget.student;
  }

  bool get showEdit => widget.showEdit;

  // ── Pull to refresh handler ───────────────────────────────
  Future<void> _onRefresh() async {
    if (student.studentID == null) return;
    try {
      final c = Get.find<StudentController>();

      await c.fetchVStudents();

      final updated = c.listData.firstWhereOrNull(
            (s) => s.studentID == student.studentID,
      );

      if (updated != null) {
        setState(() {
          student = updated;
        });
      } else {
        AppSnackbar.error("Latest data not loaded", title: 'Info');
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // ── helpers ──────────────────────────────────────────────
  static String _fmt(String dateString) {
    try {
      final dt = DateTime.parse(dateString);
      return "${dt.day.toString().padLeft(2, '0')}-"
          "${dt.month.toString().padLeft(2, '0')}-"
          "${dt.year}";
    } catch (_) {
      return dateString;
    }
  }

  String _normalizeGender(String? g) {
    final v = (g ?? '').trim().toLowerCase();
    if (v == 'male' || v == 'm' || v == 'boy') return 'Boy';
    if (v == 'female' || v == 'f' || v == 'girl') return 'Girl';
    if (v == 'other') return 'Other';
    return '';
  }

  // ── Zoom helper ───────────────────────────────────────────
  void _showZoom(BuildContext context, Widget imageWidget) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            InteractiveViewer(
              panEnabled: true,
              minScale: 0.5,
              maxScale: 5.0,
              child: Center(child: imageWidget),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: const Icon(Icons.close, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final studentUrl = (student.studentPic != null &&
        student.studentPic!.isNotEmpty)
        ? "https://playschool.edubloom.in/Upload/student/images/${student.studentPic}"
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _teal,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          student.studentName ?? 'Student Details',
          style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 17),
        ),
        actions: [
          // ── Edit icon sirf 'schoolstaff' login ke liye ──
          Obx(() {
            final isStaff = Get.find<StudentController>().isStaffLogin.value;
            if (showEdit && isStaff) {
              return IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                tooltip: "Edit Student",
                onPressed: () => _openEditDialog(context),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
      body: RefreshIndicator(
        color: _teal,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile header
              _profileHeader(context, studentUrl),
              SizedBox(height: 16.h),

              // Info cards
              _infoCard('Personal Information', [
                _detailRow('Father', student.fatherName),
                _detailRow('Mother', student.motherName),
                _detailRow('Father Occupation', student.fatherOccupation),
                _detailRow('Gender', student.gender),
                _detailRow(
                    'DOB',
                    student.dateOfBirth != null
                        ? _fmt(student.dateOfBirth!)
                        : '-'),
                _detailRow('Religion', student.religion),
                _detailRow('Blood Group', student.bloodGroup),
                _detailRow('Address', student.address),
                _detailRow('Aadhar No.', student.aAdharNo ?? '-'),
              ]),
              SizedBox(height: 12.h),
              _infoCard('Academic Details', [
                _detailRow('Class', student.className),
                _detailRow('Section', student.sectionName),
                _detailRow('Roll No', student.rollNo),
                _detailRow('Registration No', student.registrationNo),
                _detailRow('Admission No', student.admissionNo),
                //   _detailRow('Session', student.session),
              ]),
              SizedBox(height: 12.h),

              // Transport Details (admin jaisa)
              _infoCard('Transport Details', _transportRows()),
              SizedBox(height: 12.h),

              _infoCard('Contact Information', [
                _detailRow('Phone', student.phone),
                _detailRow('WhatsApp', student.whatsAppNo),
                _detailRow('Emergency No', student.emergencyNo),
                _detailRow('Email', student.email),
              ]),
              SizedBox(height: 12.h),
              _imagesCard(context),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileHeader(BuildContext context, String? studentUrl) {
    return Container(
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFAB1A5E), Color(0xFF97144D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        children: [
          // ── Student image with zoom on tap ──
          GestureDetector(
            onTap: studentUrl != null
                ? () => _showZoom(
              context,
              Image.network(
                studentUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image, color: Colors.white70, size: 60),
              ),
            )
                : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: Container(
                height: 80.w,
                width: 80.w,
                color: Colors.white.withOpacity(0.2),
                child: (studentUrl != null)
                    ? Image.network(
                  studentUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(Icons.person,
                      size: 44.w, color: Colors.white70),
                )
                    : Icon(Icons.person, size: 44.w, color: Colors.white70),
              ),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.studentName ?? '-',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18.sp,
                  ),
                ),
                SizedBox(height: 6.h),
                // ── Session badge (replaces active/inactive) ──
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8.w, vertical: 3.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        student.session ?? '-',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.sp),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String title, List<Widget> rows) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
            EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Text(
              title,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.sp,
                  color: _teal,
                  letterSpacing: 0.3),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Column(children: rows),
          ),
        ],
      ),
    );
  }

  // 🆕 File name na ho to null (placeholder dikhega)
  String? _aadharUrl(String base, String? name) =>
      (name != null && name.isNotEmpty) ? '$base$name' : null;

  Widget _imagesCard(BuildContext context) {
    String? fatherUrl;
    String? motherUrl;
    String? guardianUrl;

    if (student.fatherPic != null && student.fatherPic!.isNotEmpty) {
      fatherUrl =
      "https://playschool.edubloom.in/Upload/father/images/${student.fatherPic}";
    }
    if (student.motherPic != null && student.motherPic!.isNotEmpty) {
      motherUrl =
      "https://playschool.edubloom.in/Upload/mother/images/${student.motherPic}";
    }
    if (student.guardianImage != null && student.guardianImage!.isNotEmpty) {
      guardianUrl =
      "https://playschool.edubloom.in/Upload/guardian/images/${student.guardianImage}";
    }

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
            EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Text(
              'Photos',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.sp,
                  color: _teal,
                  letterSpacing: 0.3),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _photoBox(context, 'Father', fatherUrl),
                _photoBox(context, 'Mother', motherUrl),
                _photoBox(context, 'Guardian', guardianUrl),
              ],
            ),
          ),

          // 🆕 Aadhaar photos
          Padding(
            padding: EdgeInsets.fromLTRB(16.r, 0, 16.r, 16.r),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _photoBox(
                    context,
                    'Student Aadhaar',
                    _aadharUrl(StudentController.studentAadharUrl,
                        student.aadharPic)),
                _photoBox(
                    context,
                    'Father Aadhaar',
                    _aadharUrl(StudentController.fatherAadharUrl,
                        student.fAadharPic)),
                _photoBox(
                    context,
                    'Mother Aadhaar',
                    _aadharUrl(StudentController.motherAadharUrl,
                        student.mAadharPic)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String title, dynamic value,
      {bool isHighlight = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140.w,
            child: Text(
              title,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                  color: _textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              style: TextStyle(
                fontSize: 13.sp,
                color: isHighlight ? _teal : _textPrimary,
                fontWeight:
                isHighlight ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoBox(BuildContext context, String title, String? url) {
    return Column(
      children: [
        GestureDetector(
          onTap: url != null
              ? () => _showZoom(
            context,
            Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image,
                  color: Colors.white70,
                  size: 60),
            ),
          )
              : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: (url != null)
                ? Image.network(url,
                height: 70.w,
                width: 70.w,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder())
                : _placeholder(),
          ),
        ),
        SizedBox(height: 4.h),
        Text(title,
            style: TextStyle(
                fontSize: 11.sp,
                color: _textSecondary,
                fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _placeholder() {
    return Container(
      height: 70,
      width: 70,
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.person_outline, color: _tealLight),
    );
  }

  // ── Transport (display) — admin jaisa ──
  List<Widget> _transportRows() {
    final isUser =
        (student.transportUser ?? '').trim().toLowerCase() == 'yes';
    final route = (student.routeNo ?? '').toString().trim();
    final point = (student.pickupPoint ?? '').trim();
    final r = Get.find<StudentController>()
        .routes
        .firstWhereOrNull((e) => e.routeNo.toString() == route);
    return [
      _detailRow('Transport User',
          (student.transportUser ?? '').trim().isEmpty
              ? '-'
              : student.transportUser),
      if (isUser) ...[
        _detailRow(
            'Route No',
            route.isEmpty || route == '0'
                ? '-'
                : (r != null ? "Route $route | Bus: ${r.busNo}" : route)),
        _detailRow(
            'Stoppage',
            point.isEmpty || point.toLowerCase() == 'no stoppages available'
                ? '-'
                : point),
      ],
    ];
  }

  // ── Edit Dialog ───────────────────────────────────────────
  void _openEditDialog(BuildContext context) {
    final c = Get.find<StudentController>();

    c.studentName.value = student.studentName ?? '';
    c.fatherName.value = student.fatherName ?? '';
    c.motherName.value = student.motherName ?? '';
    c.fatherOccupation.value = student.fatherOccupation ?? '';
    c.gender.value = _normalizeGender(student.gender);

    if (student.dateOfBirth != null &&
        student.dateOfBirth!.trim().isNotEmpty) {
      c.dob.text = _fmt(student.dateOfBirth!);
      c.dateOfBirth.value = c.dob.text;
    } else {
      c.dob.text = '';
      c.dateOfBirth.value = '';
    }

    c.admissionDate.value = student.admissionDate ?? '';
    c.bloodGroup.value = student.bloodGroup ?? '';
    c.religion.value = student.religion ?? '';
    c.rollNo.value = student.rollNo ?? '';
    c.admissionNo.value = student.admissionNo ?? '';
    c.address.value = student.address ?? '';
    c.aAdharNo.value = student.aAdharNo ?? '';
    c.phone.value = student.phone ?? '';
    c.whatsappNo.value = student.whatsAppNo ?? '';
    c.emergencyNo.value = student.emergencyNo ?? '';
    c.emailController.text = student.email ?? '';
    c.loadTransportFrom(student); // admin jaisa transport prefill

    final act = (student.action ?? '').trim();
    c.actionStatus.value = act.isEmpty ? '1' : act;

    c.fileImage.value = null;
    c.fatherPic.value = null;
    c.motherPic.value = null;
    c.guardianImage.value = null;
    c.studentAadharPic.value = null;
    c.fatherAadharPic.value = null;
    c.motherAadharPic.value = null;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        child: SafeArea(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: MediaQuery.of(context).size.height -
                  MediaQuery.of(context).viewInsets.bottom -
                  48,
              child: Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  // ── Header (fixed) ─────────────────────
                  Container(
                    padding: EdgeInsets.all(16.r),
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            colors: [_tealLight, _teal])),
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text("Edit Student Details",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.sp)),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close,
                              color: Colors.white, size: 20),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),

                  // ── Scrollable body ─────────────────────
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(16.r),
                      child: _editForm(c, context),
                    ),
                  ),

                  // ── Footer (fixed) ─────────────────────
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 16.w, vertical: 12.h),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      border: Border(
                          top:
                          BorderSide(color: Colors.grey.shade200)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: _teal),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(12)),
                              padding: EdgeInsets.symmetric(
                                  vertical: 12.h),
                            ),
                            child: const Text("Cancel",
                                style: TextStyle(color: _teal)),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _teal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(12)),
                              padding: EdgeInsets.symmetric(
                                  vertical: 12.h),
                            ),
                            icon: const Icon(Icons.save_outlined,
                                size: 18),
                            label: const Text("Update Student"),
                            onPressed: () {
                              if (student.studentID == null) {
                                AppSnackbar.apiError(
                                    'Update student: StudentID missing');
                                return;
                              }
                              if (c.studentName.value.trim().isEmpty) {
                                AppSnackbar.error("Student Name required");
                                return;
                              }
                              if (c.phone.value.trim().isEmpty) {
                                AppSnackbar.error("Phone required");
                                return;
                              }
                              // Transport validation controller me hoti hai (admin jaisa)
                              c.updateStudentByPostApi(student: student);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _editForm(StudentController c, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 10.h),
        _tf("Student Name *", c.studentName.value,
                (v) => c.studentName.value = v),
        _tf("Admission No", c.admissionNo.value,
                (v) => c.admissionNo.value = v,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
        _tf("Father Name", c.fatherName.value,
                (v) => c.fatherName.value = v),
        _tf("Mother Name", c.motherName.value,
                (v) => c.motherName.value = v),
        _tf("Father Occupation", c.fatherOccupation.value,
                (v) => c.fatherOccupation.value = v),
        _dropdown("Gender", c.gender, const ["Boy", "Girl", "Other"]),
        _dobPicker(context, c),
        _dropdown("Blood Group", c.bloodGroup,
            const ["A-", "A+", "B-", "B+", "O-", "O+"]),
        _tf("Religion", c.religion.value, (v) => c.religion.value = v),
        _tf("Roll No", c.rollNo.value, (v) => c.rollNo.value = v,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
        _tf("Phone *", c.phone.value, (v) => c.phone.value = v,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ]),
        _tf("WhatsApp No", c.whatsappNo.value,
                (v) => c.whatsappNo.value = v,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ]),
        _tf("Emergency No", c.emergencyNo.value,
                (v) => c.emergencyNo.value = v,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ]),
        _tf("Email", c.emailController.text,
                (v) => c.emailController.text = v,
            keyboardType: TextInputType.emailAddress,
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                  RegExp(r'[a-zA-Z0-9@._\-]')),
            ]),
        _tf("Address", c.address.value, (v) => c.address.value = v,
            maxLines: 2),
        _tf("Aadhar No.", c.aAdharNo.value,
                (v) => c.aAdharNo.value = v,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(12),
            ]),

        // Transport (edit) — admin jaisa
        SizedBox(height: 4.h),
        Text("Transport",
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.sp,
                color: _teal)),
        SizedBox(height: 10.h),
        _dropdown("Transport User", c.transportUser, const ["Yes", "No"]),
        Obx(() {
          if (c.transportUser.value != 'Yes') return const SizedBox.shrink();
          return Column(
            children: [
              _routeDropdown(c),
              _stoppageDropdown(c),
            ],
          );
        }),

        SizedBox(height: 14.h),
        Text("Update Photos",
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.sp,
                color: _teal)),
        SizedBox(height: 10.h),
        _imageRow(
          "Student Photo",
          c.fileImage,
          (student.studentPic?.isNotEmpty ?? false)
              ? "https://playschool.edubloom.in/Upload/student/images/${student.studentPic}"
              : null,
              () => _pickImg(context, c, c.fileImage),
        ),
        _imageRow(
          "Father Photo",
          c.fatherPic,
          (student.fatherPic?.isNotEmpty ?? false)
              ? "https://playschool.edubloom.in/Upload/father/images/${student.fatherPic}"
              : null,
              () => _pickImg(context, c, c.fatherPic),
        ),
        _imageRow(
          "Mother Photo",
          c.motherPic,
          (student.motherPic?.isNotEmpty ?? false)
              ? "https://playschool.edubloom.in/Upload/mother/images/${student.motherPic}"
              : null,
              () => _pickImg(context, c, c.motherPic),
        ),
        _imageRow(
          "Guardian Photo",
          c.guardianImage,
          (student.guardianImage?.isNotEmpty ?? false)
              ? "https://playschool.edubloom.in/Upload/guardian/images/${student.guardianImage}"
              : null,
              () => _pickImg(context, c, c.guardianImage),
        ),
        // 🆕 Aadhaar photos
        _imageRow(
          "Student Aadhaar",
          c.studentAadharPic,
          _aadharUrl(StudentController.studentAadharUrl, student.aadharPic),
              () => _pickImg(context, c, c.studentAadharPic),
        ),
        _imageRow(
          "Father Aadhaar",
          c.fatherAadharPic,
          _aadharUrl(StudentController.fatherAadharUrl, student.fAadharPic),
              () => _pickImg(context, c, c.fatherAadharPic),
        ),
        _imageRow(
          "Mother Aadhaar",
          c.motherAadharPic,
          _aadharUrl(StudentController.motherAadharUrl, student.mAadharPic),
              () => _pickImg(context, c, c.motherAadharPic),
        ),
      ],
    );
  }

  Widget _tf(
      String label,
      String initial,
      Function(String) onChanged, {
        TextInputType keyboardType = TextInputType.text,
        int maxLines = 1,
        List<TextInputFormatter>? inputFormatters,
      }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: TextFormField(
        initialValue: initial,
        onChanged: onChanged,
        keyboardType: keyboardType,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        decoration: _editDeco(label),
      ),
    );
  }

  Widget _dropdown(String label, RxString valueRx, List<String> items) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Obx(() {
        final current = valueRx.value.trim();
        final safe =
        (current.isEmpty || !items.contains(current)) ? null : current;
        return DropdownButtonFormField<String>(
          value: safe,
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) => valueRx.value = v ?? '',
          decoration: _editDeco(label),
        );
      }),
    );
  }

  // Route No dropdown (admin jaisa)
  Widget _routeDropdown(StudentController c) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Obx(() {
        final selected = c.routes
            .firstWhereOrNull((r) => r.routeNo.toString() == c.routeNo.value);
        return DropdownButtonFormField<RouteData>(
          value: selected,
          isExpanded: true,
          hint: const Text("Select Route"),
          items: c.routes
              .map((r) => DropdownMenuItem(
              value: r,
              child: Text("Route ${r.routeNo} | Bus: ${r.busNo}",
                  overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (v) {
            if (v != null) c.selectRoute(v);
          },
          decoration: _editDeco("Route No. *"),
        );
      }),
    );
  }

  // Stoppage dropdown (admin jaisa)
  Widget _stoppageDropdown(StudentController c) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Obx(() {
        if (c.isStoppageLoading.value) return const LinearProgressIndicator();
        if (c.stoppageList.isEmpty) {
          return Text(
              c.routeNo.value.isEmpty
                  ? "Select a route to see its stoppages"
                  : "No stoppages for this route",
              style: TextStyle(color: Colors.red.shade400, fontSize: 13.sp));
        }
        final current = c.stoppage.value;
        return DropdownButtonFormField<String>(
          value: c.stoppageList.contains(current) ? current : null,
          isExpanded: true,
          hint: const Text("Select Stoppage"),
          items: c.stoppageList
              .map((s) => DropdownMenuItem(
              value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (v) => c.stoppage.value = v ?? '',
          decoration: _editDeco("Stoppage *"),
        );
      }),
    );
  }

  Widget _dobPicker(BuildContext context, StudentController c) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: TextFormField(
        controller: c.dob,
        readOnly: true,
        decoration: _editDeco("Date of Birth",
            icon: Icons.calendar_month_outlined),
        onTap: () async {
          DateTime initial = DateTime.now();
          final txt = c.dob.text.trim();
          if (txt.isNotEmpty) {
            final parts = txt.split('-');
            if (parts.length == 3) {
              final d = int.tryParse(parts[0]);
              final m = int.tryParse(parts[1]);
              final y = int.tryParse(parts[2]);
              if (d != null && m != null && y != null) {
                initial = DateTime(y, m, d);
              }
            }
          }
          final picked = await showDatePicker(
            context: context,
            initialDate: initial,
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
            builder: (ctx, child) => Theme(
              data: ThemeData.light().copyWith(
                  colorScheme:
                  const ColorScheme.light(primary: _teal)),
              child: child!,
            ),
          );
          if (picked != null) {
            final dd = picked.day.toString().padLeft(2, '0');
            final mm = picked.month.toString().padLeft(2, '0');
            final yyyy = picked.year.toString();
            c.dob.text = "$dd-$mm-$yyyy";
            c.dateOfBirth.value = c.dob.text;
          }
        },
      ),
    );
  }

  Widget _imageRow(String title, Rx<File?> pickedRx, String? oldUrl,
      VoidCallback onPick) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.sp,
                    color: _textPrimary)),
          ),
          Obx(() {
            final picked = pickedRx.value;
            Widget preview;
            if (picked != null) {
              preview = ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: Image.file(picked,
                      height: 56, width: 56, fit: BoxFit.cover));
            } else if (oldUrl != null) {
              preview = ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: Image.network(oldUrl,
                      height: 56,
                      width: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _smallPlaceholder()));
            } else {
              preview = _smallPlaceholder();
            }
            return Row(children: [
              preview,
              SizedBox(width: 8.w),
              OutlinedButton(
                onPressed: onPick,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: _teal),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: EdgeInsets.symmetric(
                      horizontal: 12.w, vertical: 8.h),
                ),
                child: Text("Pick",
                    style: TextStyle(color: _teal, fontSize: 12.sp)),
              ),
            ]);
          }),
        ],
      ),
    );
  }

  Widget _smallPlaceholder() {
    return Container(
      height: 56,
      width: 56,
      decoration: BoxDecoration(
          color: Colors.teal.shade50,
          borderRadius: BorderRadius.circular(10)),
      child: const Icon(Icons.image_outlined, color: _tealLight),
    );
  }

  Future<void> _pickImg(BuildContext context, StudentController c,
      Rx<File?> targetRx) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius:
          BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Choose Photo',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.sp,
                    color: _textPrimary)),
          ),
          const Divider(height: 1),
          ListTile(
            leading:
            const Icon(Icons.camera_alt_outlined, color: _teal),
            title: const Text("Camera"),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined,
                color: _teal),
            title: const Text("Gallery"),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null) return;
    try {
      final picked = await c.picker.pickImage(source: source);
      if (picked != null) {
        targetRx.value = File(picked.path);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  InputDecoration _editDeco(String label,
      {IconData? icon, Color? fillColor}) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: _textSecondary, fontSize: 13.sp),
      prefixIcon: icon != null
          ? Icon(icon, size: 18, color: _tealLight)
          : null,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: _teal, width: 1.5)),
      filled: true,
      fillColor: fillColor ?? _cardBg,
      contentPadding:
      EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      isDense: true,
    );
  }
}