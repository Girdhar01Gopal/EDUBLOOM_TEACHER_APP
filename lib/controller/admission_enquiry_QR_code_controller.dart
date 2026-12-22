import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

// TODO: apne project ke hisaab se AppUrl ka sahi import path daalo
import '../infrastructures/utils/local_storage/local_storage.dart';
import '../infrastructures/utils/local_storage/pref_const.dart';
import '../models/admission_enquiry_QR_code_model.dart';
import '../res/app_url.dart';

class AdmissionEnquiryQrController extends GetxController {
  static String get _endpoint =>
      '${AppUrl.base_url}api/Receipt/GetSchoolDeatils';

  static const Color _primaryColor = Color(0xFF97144D);
  static const String _scanText = "Scan this QR code for Admission Enquiry";
  static const String _poweredBy = "Powered by Monteage IT Solution Pvt Ltd";

  String schoolId = "";

  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final school = Rx<SchoolDetailsModel?>(null);

  /// Download / Share / Print ke time loader ke liye
  final isProcessing = false.obs;

  /// Decode hui QR image (base64 se). Null = QR nahi mila.
  final qrBytes = Rx<Uint8List?>(null);

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    try {
      final pref = PrefManager();
      schoolId =
          (await pref.readValue(key: PrefConst.schollId))?.toString() ?? "";
    } catch (e) {
      debugPrint("⚠️ Prefs read error: $e");
    }

    if (schoolId.trim().isEmpty) {
      errorMessage.value = "SchoolId not found";
      return;
    }
    await fetchSchoolDetails();
  }

  Future<void> fetchSchoolDetails() async {
    if (schoolId.trim().isEmpty) return;

    try {
      isLoading(true);
      errorMessage.value = '';

      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"schoolId1": schoolId}),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint("QR API STATUS : ${res.statusCode}");

      if (res.statusCode != 200 && res.statusCode != 201) {
        errorMessage.value = "Failed to load (${res.statusCode})";
        return;
      }

      dynamic decoded = jsonDecode(res.body);
      if (decoded is List && decoded.isNotEmpty) decoded = decoded.first;

      if (decoded is! Map<String, dynamic>) {
        errorMessage.value = "Unexpected response from server";
        return;
      }

      final model = SchoolDetailsModel.fromJson(decoded);
      school.value = model;
      qrBytes.value = _decodeBase64Image(model.schoolQRCode);

      if (qrBytes.value == null) {
        errorMessage.value = "QR code is not available for this school";
      }
    } catch (e, st) {
      debugPrint("⚠️ GetSchoolDetails error: $e\n$st");
      errorMessage.value = "Something went wrong. Please try again.";
    } finally {
      isLoading(false);
    }
  }

  /// "data:image/png;base64,XXXX" ya sirf "XXXX" dono handle karta hai.
  Uint8List? _decodeBase64Image(String? data) {
    if (data == null || data.trim().isEmpty) return null;
    var s = data.trim();
    final comma = s.indexOf(',');
    if (s.startsWith('data:') && comma != -1) {
      s = s.substring(comma + 1);
    }
    s = s.replaceAll(RegExp(r'\s'), '');
    try {
      return base64Decode(s);
    } catch (e) {
      debugPrint("⚠️ QR base64 decode error: $e");
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // DOWNLOAD, SHARE & PRINT
  // ---------------------------------------------------------------------------

  String get _schoolNameText {
    final n = (school.value?.schoolName ?? '').trim();
    return n.isEmpty ? "School" : n;
  }

  /// School name + "Scan this QR code..." + QR + "Powered by ..." wali
  /// ek PNG image banata hai.
  Future<Uint8List?> _buildShareImage() async {
    final bytes = qrBytes.value;
    if (bytes == null) return null;

    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final qrImage = frame.image;

    const double width = 1080;
    const double pad = 60;
    const double qrBox = 800;
    const double qrInner = 740;
    const double textWidth = width - (pad * 2);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Pehle height nikalne ke liye text painters banate hain
    TextPainter tp(String text, double size, FontWeight weight, Color color) {
      final p = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontSize: size, fontWeight: weight, color: color),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 3,
        ellipsis: '…',
      );
      p.layout(minWidth: textWidth, maxWidth: textWidth);
      return p;
    }

    final namePainter = tp(_schoolNameText, 56, FontWeight.w800, _primaryColor);
    final scanPainter = tp(
      _scanText,
      36,
      FontWeight.w500,
      const Color(0xFF616161),
    );
    final poweredPainter = tp(
      _poweredBy,
      30,
      FontWeight.w600,
      const Color(0xFF757575),
    );

    final double height =
        70 +
        namePainter.height +
        20 +
        scanPainter.height +
        50 +
        qrBox +
        40 +
        poweredPainter.height +
        70;

    // Background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    double y = 70;
    namePainter.paint(canvas, Offset(pad, y));
    y += namePainter.height + 20;

    scanPainter.paint(canvas, Offset(pad, y));
    y += scanPainter.height + 50;

    // QR border box
    final boxRect = Rect.fromLTWH((width - qrBox) / 2, y, qrBox, qrBox);
    canvas.drawRRect(
      RRect.fromRectAndRadius(boxRect, const Radius.circular(24)),
      Paint()
        ..color = const Color(0xFFE0E0E0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // QR image (sharp rahe isliye filterQuality none)
    final qrRect = Rect.fromLTWH(
      (width - qrInner) / 2,
      y + (qrBox - qrInner) / 2,
      qrInner,
      qrInner,
    );
    canvas.drawImageRect(
      qrImage,
      Rect.fromLTWH(0, 0, qrImage.width.toDouble(), qrImage.height.toDouble()),
      qrRect,
      Paint()..filterQuality = FilterQuality.none,
    );
    y += qrBox + 40;

    // QR ke niche Powered by
    poweredPainter.paint(canvas, Offset(pad, y));

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  Future<File?> _createTempImageFile() async {
    final png = await _buildShareImage();
    if (png == null) return null;
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/Admission_Enquiry_QR_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(png, flush: true);
    return file;
  }

  /// QR ko gallery me save karta hai
  Future<void> downloadQr() async {
    if (qrBytes.value == null || isProcessing.value) return;
    try {
      isProcessing(true);

      final file = await _createTempImageFile();
      if (file == null) {
        _snack("Error", "Unable to prepare QR image");
        return;
      }

      if (!await Gal.hasAccess()) {
        final granted = await Gal.requestAccess();
        if (!granted) {
          _snack(
            "Permission needed",
            "Please allow storage/gallery permission",
          );
          return;
        }
      }

      await Gal.putImage(file.path, album: "Admission QR");
      _snack("Saved", "QR code saved to your gallery");
    } catch (e, st) {
      debugPrint("⚠️ Download QR error: $e\n$st");
      _snack("Error", "Unable to save QR code");
    } finally {
      isProcessing(false);
    }
  }

  /// QR ko share karta hai (school name + scan text ke saath)
  Future<void> shareQr() async {
    if (qrBytes.value == null || isProcessing.value) return;
    try {
      isProcessing(true);

      final file = await _createTempImageFile();
      if (file == null) {
        _snack("Error", "Unable to prepare QR image");
        return;
      }

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: "$_schoolNameText\n$_scanText\n\n$_poweredBy",
        subject: "$_schoolNameText - Admission Enquiry QR Code",
      );
    } catch (e, st) {
      debugPrint("⚠️ Share QR error: $e\n$st");
      _snack("Error", "Unable to share QR code");
    } finally {
      isProcessing(false);
    }
  }

  /// QR ko print karta hai (school name + scan text + QR + powered by)
  Future<void> printQr() async {
    if (qrBytes.value == null || isProcessing.value) return;
    try {
      isProcessing(true);

      final png = await _buildShareImage();
      if (png == null) {
        _snack("Error", "Unable to prepare QR image");
        return;
      }

      final doc = pw.Document();
      final image = pw.MemoryImage(png);

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (_) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );

      await Printing.layoutPdf(
        name: "$_schoolNameText - Admission Enquiry QR Code",
        onLayout: (_) async => doc.save(),
      );
    } catch (e, st) {
      debugPrint("⚠️ Print QR error: $e\n$st");
      _snack("Error", "Unable to print QR code");
    } finally {
      isProcessing(false);
    }
  }

  void _snack(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
    );
  }
}
