import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/admission_enquiry_QR_code_controller.dart';

class AdmissionEnquiryQrScreen extends GetView<AdmissionEnquiryQrController> {
  const AdmissionEnquiryQrScreen({super.key});

  static const _primaryColor = Color(0xFF97144D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Admission Enquiry QR Code",
            style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: _primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Obx(() {
        final loading = controller.isLoading.value;
        final error = controller.errorMessage.value;
        final bytes = controller.qrBytes.value;
        final school = controller.school.value;

        Widget content;
        if (loading && bytes == null) {
          content = const Padding(
            padding: EdgeInsets.only(top: 140),
            child: Center(child: CircularProgressIndicator(color: _primaryColor)),
          );
        } else if (bytes == null) {
          content = _errorView(error.isEmpty ? "No data found" : error);
        } else {
          content = _qrCard(
            context,
            bytes: bytes,
            schoolName: school?.schoolName,
            address: school?.schoolAddress,
            phone: school?.schoolNumber,
            email: school?.schoolEmailID,
          );
        }

        return RefreshIndicator(
          color: _primaryColor,
          onRefresh: controller.fetchSchoolDetails,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [content],
          ),
        );
      }),
    );
  }

  Widget _qrCard(
      BuildContext context, {
        required Uint8List bytes,
        String? schoolName,
        String? address,
        String? phone,
        String? email,
      }) {
    final processing = controller.isProcessing.value;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            (schoolName ?? '').trim().isEmpty ? "School" : schoolName!.trim(),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: _primaryColor),
          ),
          const SizedBox(height: 6),
          Text(
            "Scan this QR code for Admission Enquiry",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => _showFullQr(context, bytes),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none, // QR sharp rahe
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text("Unable to display QR code"),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text("Tap QR to enlarge",
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(height: 10),
          Text(
            "Powered by Monteage IT Solution Pvt Ltd",
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Expanded(
              //   child: OutlinedButton.icon(
              //     onPressed: processing ? null : controller.downloadQr,
              //     icon: const Icon(Icons.download_rounded, size: 20),
              //     label: const Text("Download"),
              //     style: OutlinedButton.styleFrom(
              //       foregroundColor: _primaryColor,
              //       side: const BorderSide(color: _primaryColor),
              //       padding: const EdgeInsets.symmetric(vertical: 12),
              //       shape: RoundedRectangleBorder(
              //           borderRadius: BorderRadius.circular(10)),
              //     ),
              //   ),
              // ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: processing ? null : controller.shareQr,
                  icon: processing
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                      : const Icon(Icons.share_rounded, size: 20),
                  label: const Text("Share"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: processing ? null : controller.printQr,
                  icon: const Icon(Icons.print_rounded, size: 20),
                  label: const Text("Print"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primaryColor,
                    side: const BorderSide(color: _primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _primaryColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13.5)),
          ),
        ],
      ),
    );
  }

  Widget _errorView(String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 120),
      child: Column(
        children: [
          Icon(Icons.qr_code_2_rounded, size: 72, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade700)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: controller.fetchSchoolDetails,
            icon: const Icon(Icons.refresh),
            label: const Text("Retry"),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showFullQr(BuildContext context, Uint8List bytes) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: InteractiveViewer(
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text("Close", style: TextStyle(color: _primaryColor)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}