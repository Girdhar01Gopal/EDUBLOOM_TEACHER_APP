// ============================================================
// FILE PATH: lib/pages/guardian_image_picker.dart
// ============================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../controller/student_controller.dart';
import '../utils/app_snackbar.dart';

// ─── Palette ───────────────────────────────────────────────
const _teal      = Color(0xFF97144D);
const _tealLight = Color(0xFFB0335F);
const _surface   = Color(0xFFFFFFFF);
const _textSecondary = Color(0xFF607D8B);

class GuardianImagePicker extends GetView<StudentController> {
  const GuardianImagePicker({super.key});

  Future<void> _pickImage(
      BuildContext context, Rx<File?> target, String title) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ImageSourceSheet(title: title),
    );
    if (source == null) return;
    try {
      // Size kam rakho taaki upload jaldi ho, text padhne layak rahe
      final XFile? picked = await controller.picker
          .pickImage(source: source, imageQuality: 80, maxWidth: 1600);
      if (picked != null) {
        target.value = File(picked.path);
      } else {
        Get.snackbar('Notice', 'No image selected.',
            backgroundColor: Colors.orange, colorText: Colors.white);
      }
    } catch (e, st) {
      AppSnackbar.apiError(e, stackTrace: st);
    }
  }

  // 🆕 Aadhaar photo block (preview + select button)
  List<Widget> _aadharSection(BuildContext context, Rx<File?> target,
      String placeholder, String title) {
    return [
      _ImagePreviewCard(
        pickedRx: target,
        placeholder: placeholder,
        icon: Icons.credit_card_outlined,
      ),
      SizedBox(height: 12.h),
      _PickButton(
        label: 'Select $title',
        icon: Icons.add_a_photo_outlined,
        onTap: () => _pickImage(context, target, title),
      ),
      SizedBox(height: 20.h),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _teal,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text("Guardian's Photo",
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.r),
        child: Column(
          children: [
            _StepIndicator(current: 4, total: 4),
            SizedBox(height: 20.h),

            // Completion banner
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: _teal.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: _teal.withOpacity(0.15)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: _teal, size: 18),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'Last step! Add guardian & Aadhaar photos then submit.',
                      style: TextStyle(
                          color: _teal,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),

            _ImagePreviewCard(
              pickedRx: controller.guardianImage,
              placeholder: 'Guardian',
              icon: Icons.shield_outlined,
            ),
            SizedBox(height: 20.h),
            _PickButton(
              label: "Select Guardian's Photo",
              icon: Icons.add_a_photo_outlined,
              onTap: () => _pickImage(
                  context, controller.guardianImage, "Guardian's Photo"),
            ),
            SizedBox(height: 20.h),

            // 🆕 Aadhaar photos
            ..._aadharSection(context, controller.studentAadharPic,
                'Student Aadhaar', 'Student Aadhaar Pic'),
            ..._aadharSection(context, controller.fatherAadharPic,
                'Father Aadhaar', 'Father Aadhaar Pic'),
            ..._aadharSection(context, controller.motherAadharPic,
                'Mother Aadhaar', 'Mother Aadhaar Pic'),

            // Submit button (red gradient)
            Obx(() => SizedBox(
              width: double.infinity,
              height: 54.h,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE53935), Color(0xFFC62828)],
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.red.withOpacity(0.35),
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
                  icon: controller.isSubmitting.value
                      ? SizedBox(
                    width: 18.w,
                    height: 18.w,
                    child: const CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                      : const Icon(Icons.check_circle_outline, color: Colors.white),
                  label: Text(
                      controller.isSubmitting.value
                          ? 'Submitting...'
                          : 'Submit & Register Student',
                      style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  onPressed: controller.isSubmitting.value
                      ? null
                      : () {
                    controller.registerStudent();
                  },
                ),
              ),
            )),

            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════

class _StepIndicator extends StatelessWidget {
  final int current;
  final int total;
  const _StepIndicator({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final active = i < current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: EdgeInsets.symmetric(horizontal: 4.w),
          width: active ? 28.w : 10.w,
          height: 8.h,
          decoration: BoxDecoration(
            color: active ? _teal : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

class _ImagePreviewCard extends StatelessWidget {
  final Rx<File?> pickedRx;
  final String placeholder;
  final IconData icon;
  const _ImagePreviewCard(
      {required this.pickedRx,
        required this.placeholder,
        required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      padding: EdgeInsets.all(24.r),
      child: Column(
        children: [
          Obx(() {
            final file = pickedRx.value;
            return ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: file != null
                  ? Image.file(file,
                  height: 200.h, width: 200.h, fit: BoxFit.cover)
                  : Container(
                height: 200.h,
                width: 200.h,
                decoration: BoxDecoration(
                  color: _teal.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                      color: _teal.withOpacity(0.15), width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 60.w, color: _tealLight),
                    SizedBox(height: 8.h),
                    Text(placeholder,
                        style: TextStyle(
                            color: _textSecondary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500)),
                    SizedBox(height: 4.h),
                    Text('No photo selected',
                        style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 11.sp)),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: 12.h),
          Obx(() => pickedRx.value != null
              ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle,
                  color: Color(0xFF43A047), size: 16),
              SizedBox(width: 6.w),
              Text('Photo selected',
                  style: TextStyle(
                      color: const Color(0xFF43A047),
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600)),
            ],
          )
              : Text('Tap below to add a photo',
              style:
              TextStyle(color: _textSecondary, fontSize: 12.sp))),
        ],
      ),
    );
  }
}

class _PickButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _PickButton(
      {required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: _teal),
        label: Text(label,
            style: TextStyle(
                color: _teal, fontWeight: FontWeight.w600, fontSize: 14.sp)),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: _teal, width: 1.5),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r)),
        ),
      ),
    );
  }
}

class _ImageSourceSheet extends StatelessWidget {
  final String title;
  const _ImageSourceSheet({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
        BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 30.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40.w,
            height: 4.h,
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              const Icon(Icons.photo_camera_outlined, color: _teal),
              SizedBox(width: 10.w),
              Text('Choose Photo — $title',
                  style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A2B3C))),
            ],
          ),
          SizedBox(height: 20.h),
          _SourceTile(
            icon: Icons.camera_alt_outlined,
            label: 'Camera',
            subtitle: 'Take a new photo',
            color: _teal,
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          SizedBox(height: 12.h),
          _SourceTile(
            icon: Icons.photo_library_outlined,
            label: 'Gallery',
            subtitle: 'Choose from photos',
            color: Colors.indigo,
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  const _SourceTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12.r)),
              child: Icon(icon, color: color, size: 22),
            ),
            SizedBox(width: 14.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.sp,
                        color: const Color(0xFF1A2B3C))),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 12.sp,
                        color: const Color(0xFF607D8B))),
              ],
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: color),
          ],
        ),
      ),
    );
  }
}