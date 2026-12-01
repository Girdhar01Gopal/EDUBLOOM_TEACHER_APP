import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../controller/home_page_controller.dart';
import '../controller/staff_detail_conroller.dart';
import '../models/id_card_print_model.dart';
import '../models/school_detail_model.dart';
import '../models/staff_detail_model.dart';
import '../res/app_url.dart';
import '../utils/app_snackbar.dart';

const _imgBase = 'https://playschool.edubloom.in';

class StaffIdCardTheme {
  final String name;
  final Color primary;
  final Color primaryLight;
  final Color accent;
  final Color ribbonBg;
  final Color ribbonText;
  final Color footerBg;
  final PdfColor pdfPrimary;

  const StaffIdCardTheme({
    required this.name,
    required this.primary,
    required this.primaryLight,
    required this.accent,
    required this.ribbonBg,
    required this.ribbonText,
    required this.footerBg,
    required this.pdfPrimary,
  });
}

final List<StaffIdCardTheme> kStaffIdCardThemes = [
  const StaffIdCardTheme(
    name: 'Teal',
    primary: Color(0xFF00695C),
    primaryLight: Color(0xFF26A69A),
    accent: Color(0xFF80CBC4),
    ribbonBg: Color(0xFFE0F2F1),
    ribbonText: Color(0xFF00695C),
    footerBg: Color(0xFF00695C),
    pdfPrimary: PdfColors.teal800,
  ),
  const StaffIdCardTheme(
    name: 'Navy Blue',
    primary: Color(0xFF0A2342),
    primaryLight: Color(0xFF1B4F8A),
    accent: Color(0xFF90CAF9),
    ribbonBg: Color(0xFFE8EDF5),
    ribbonText: Color(0xFF0A2342),
    footerBg: Color(0xFF0A2342),
    pdfPrimary: PdfColors.blueGrey900,
  ),
  const StaffIdCardTheme(
    name: 'Gray',
    primary: Color(0xFF424242),
    primaryLight: Color(0xFF757575),
    accent: Color(0xFFBDBDBD),
    ribbonBg: Color(0xFFF5F5F5),
    ribbonText: Color(0xFF424242),
    footerBg: Color(0xFF424242),
    pdfPrimary: PdfColors.grey800,
  ),
  const StaffIdCardTheme(
    name: 'Yellow',
    primary: Color(0xFFF9A825),
    primaryLight: Color(0xFFFFCC02),
    accent: Color(0xFFFFE082),
    ribbonBg: Color(0xFFFFFDE7),
    ribbonText: Color(0xFFF57F17),
    footerBg: Color(0xFFF9A825),
    pdfPrimary: PdfColors.amber800,
  ),
  const StaffIdCardTheme(
    name: 'Forest',
    primary: Color(0xFF2E7D32),
    primaryLight: Color(0xFF66BB6A),
    accent: Color(0xFFA5D6A7),
    ribbonBg: Color(0xFFE8F5E9),
    ribbonText: Color(0xFF2E7D32),
    footerBg: Color(0xFF2E7D32),
    pdfPrimary: PdfColors.green800,
  ),
  const StaffIdCardTheme(
    name: 'Navy',
    primary: Color(0xFF0D2137),
    primaryLight: Color(0xFF1E6091),
    accent: Color(0xFF90CAF9),
    ribbonBg: Color(0xFFE8EAF6),
    ribbonText: Color(0xFF0D2137),
    footerBg: Color(0xFF0D2137),
    pdfPrimary: PdfColors.blueGrey900,
  ),
  const StaffIdCardTheme(
    name: 'B&W',
    primary: Color(0xFF000000),
    primaryLight: Color(0xFF333333),
    accent: Color(0xFF888888),
    ribbonBg: Color(0xFFF0F0F0),
    ribbonText: Color(0xFF000000),
    footerBg: Color(0xFF000000),
    pdfPrimary: PdfColors.black,
  ),
];

const _textPrimary = Color(0xFF1A2B3C);
const _textSecondary = Color(0xFF607D8B);

// CR80 card (85.6mm x 53.98mm) landscape, fixed design size
// Vertical (portrait) card me yahi size ulta ho jata hai (270 x 428).
const double _kDesignW = 428;
const double _kDesignH = 270;
const double _kCardAspect = _kDesignW / _kDesignH;
const double _kCardRadius = 14;

class _CapturedCard {
  final Uint8List bytes;
  final int width;
  final int height;
  const _CapturedCard(this.bytes, this.width, this.height);
}

// ─────────────────────────────────────────────────────────────
//  Card ka saara data ek jagah (staff + school), sab dynamic
// ─────────────────────────────────────────────────────────────
class _CardData {
  final String name;
  final String empId;
  final String designation;
  final String fatherName;
  final String dob;
  final String bloodGroup;
  final String gender;
  final String mobile;
  final String email;
  final String address;
  final String joining;
  final String licenceNo;
  final String? photoUrl;
  final String session;

  final String schoolName;
  final String? affiliated;
  final String schoolAddress;
  final String schoolPhone;
  final String schoolEmail;
  final String? logoUrl;

  const _CardData({
    required this.name,
    required this.empId,
    required this.designation,
    required this.fatherName,
    required this.dob,
    required this.bloodGroup,
    required this.gender,
    required this.mobile,
    required this.email,
    required this.address,
    required this.joining,
    required this.licenceNo,
    required this.photoUrl,
    required this.session,
    required this.schoolName,
    required this.affiliated,
    required this.schoolAddress,
    required this.schoolPhone,
    required this.schoolEmail,
    required this.logoUrl,
  });
}

// Pehli non-empty value return karta hai (kisi field ka naam na mile to skip)
String? _first(List<dynamic Function()> getters) {
  for (final g in getters) {
    try {
      final v = g();
      if (v == null) continue;
      final s = v.toString().trim();
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    } catch (_) {}
  }
  return null;
}

String? _nz(String? v) =>
    (v == null || v.trim().isEmpty) ? null : v.trim();

String _dash(String? v) =>
    (v == null || v.trim().isEmpty) ? '-' : v.trim();

// DateTime ya String dono handle karta hai
String _fmtDate(dynamic d) {
  if (d == null) return '-';
  try {
    final dt = d is DateTime ? d : DateTime.parse(d.toString());
    return DateFormat('dd MMM yyyy').format(dt);
  } catch (_) {
    final s = d.toString().trim();
    return s.isEmpty ? '-' : s;
  }
}

class StaffIdCardScreen extends StatefulWidget {
  const StaffIdCardScreen({super.key});

  @override
  State<StaffIdCardScreen> createState() => _StaffIdCardScreenState();
}

class _StaffIdCardScreenState extends State<StaffIdCardScreen> {
  static const String _ctrlTag = 'staff_id_card_ctrl';
  static const String _genericError = 'Something went wrong. Please try again.';

  late final StaffDetailController _ctrl;
  late final String _session;
  late String _schoolId;

  // Stationary Receipt API se school detail Model
  SchoolDetailModel? _schoolDetails;

  // School details: student ID card wali hi API se (same source)
  IdCardStudentData? _school;

  final GlobalKey _frontKey = GlobalKey();
  final GlobalKey _backKey = GlobalKey();

  int _themeIndex = 0;
  StaffIdCardTheme get _theme => kStaffIdCardThemes[_themeIndex];

  // false = Horizontal (landscape) card, true = Vertical (portrait) card
  bool _isVertical = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    _session = (args is Map ? args['currentSession'] : null)?.toString() ?? '';
    _schoolId = (args is Map ? args['schoolId'] : null)?.toString() ?? '';
    if (_schoolId.isEmpty) {
      try {
        final dc = Get.find<DashboardScreenController>();
        _schoolId = dc.schoolid.value;
      } catch (_) {}
    }
    // StaffDetailController Get.arguments (staffId, schoolId,
    // currentSession) se khud data fetch karta hai
    _ctrl = Get.put(StaffDetailController(), tag: _ctrlTag);
    _fetchSchool();
  }

  // Dashboard ke birthday list se koi ek real studentId (school ki details
  // student ID card API tabhi deti hai jab valid studentId ho)
  int? _anyStudentId() {
    try {
      final dc = Get.find<DashboardScreenController>();
      for (final b in dc.birthdaylist) {
        final d = b as dynamic;
        final getters = <dynamic Function()>[
              () => d.studentId,
              () => d.studentID,
              () => d.id,
        ];
        for (final g in getters) {
          try {
            final v = int.tryParse(g().toString());
            if (v != null && v > 0) return v;
          } catch (_) {}
        }
      }
    } catch (_) {}
    return null;
  }

  // Pehle Stationary Receipt API se school ki details, phir student card
  // wali same API se (fallback). Fail ho to chup-chaap fallback, koi error
  // nahi dikhta.
  Future<void> _fetchSchool() async {
    if (_schoolId.isEmpty) {
      try {
        final dc = Get.find<DashboardScreenController>();
        _schoolId = dc.schoolid.value;
      } catch (_) {}
    }

    await _fetchStationarySchoolDetails();

    final sid = _anyStudentId();
    final tries = <String>[if (sid != null) '$sid', ''];
    for (final ids in tries) {
      if (await _tryFetchSchool(ids)) return;
    }
  }

  // ── Stationary Receipt API Call ─────────────────────────────
  Future<void> _fetchStationarySchoolDetails() async {
    if (_schoolId.isEmpty) return;
    try {
      final url = Uri.parse('https://playschool.edubloom.in/api/Receipt/GetSchoolDeatils');
      final bodies = [
        {'schoolId1': _schoolId},
        {'schoolId': _schoolId},
        {'SchoolId': _schoolId},
      ];
      for (final b in bodies) {
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(b),
        );
        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic> && mounted) {
            final sd = SchoolDetailModel.fromJson(decoded);
            if (sd.schoolName != null || sd.schoolAddress != null) {
              setState(() {
                _schoolDetails = sd;
              });
              return;
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<bool> _tryFetchSchool(String studentIds) async {
    try {
      final uri = Uri.parse(
        '${AppUrl.base_url}api/StudentApp/GetStudentDetailsIdCardApp'
            '?studentIds=$studentIds'
            '&schoolId=$_schoolId'
            '&currentSession=$_session',
      );
      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode != 200) return false;
      final model = IdCardPrintModel.fromJson(jsonDecode(response.body));
      if (model.isSuccess == true &&
          model.data != null &&
          model.data!.isNotEmpty &&
          mounted) {
        setState(() => _school = model.data!.first);
        return true;
      }
    } catch (_) {}
    return false;
  }

  @override
  void dispose() {
    if (Get.isRegistered<StaffDetailController>(tag: _ctrlTag)) {
      Get.delete<StaffDetailController>(tag: _ctrlTag);
    }
    super.dispose();
  }

  // ── School logo: dashboard se (student card jaisa) ──────────
  String get _dynamicSchoolLogoUrl {
    try {
      final dashCtrl = Get.find<DashboardScreenController>();
      final logoPath = dashCtrl.schoollogo.value;
      if (logoPath.isNotEmpty) {
        return '${AppUrl.dashurl}/$logoPath';
      }
    } catch (_) {}
    return '';
  }

  // ── Staff + School data ek model me ──────────────────────────
  _CardData _buildData(StaffDetailModel t) {
    final td = t as dynamic;
    dynamic dash;
    try {
      dash = Get.find<DashboardScreenController>();
    } catch (_) {}

    String? fromBoth(List<String> names) {
      final getters = <dynamic Function()>[];
      for (final n in names) {
        switch (n) {
          case 'schoolName':
            getters.add(() => td.schoolName);
            if (dash != null) getters.add(() => dash.schoolname);
            if (dash != null) getters.add(() => dash.schoolName);
            break;
          case 'affiliated':
            getters.add(() => td.affiliated);
            if (dash != null) getters.add(() => dash.affiliated);
            break;
          case 'schoolAddress':
            getters.add(() => td.schoolAddress);
            if (dash != null) getters.add(() => dash.schooladdress);
            if (dash != null) getters.add(() => dash.schoolAddress);
            break;
          case 'schoolPhone':
            getters.add(() => td.schoolPhone);
            if (dash != null) getters.add(() => dash.schoolphone);
            if (dash != null) getters.add(() => dash.schoolPhone);
            break;
          case 'schoolEmail':
            getters.add(() => td.schoolEmail);
            if (dash != null) getters.add(() => dash.schoolemail);
            if (dash != null) getters.add(() => dash.schoolEmail);
            break;
        }
      }
      return _first(getters);
    }

    final dynLogo = _dynamicSchoolLogoUrl;
    final sc = _school;
    final sd = _schoolDetails; // Stationary Receipt model
    String? dashName;
    try {
      final dc = Get.find<DashboardScreenController>();
      dashName = _nz(dc.schoollname.value) ?? _nz(dc.schoolname.value);
    } catch (_) {}
    final logoWithName = _nz(sc?.logoWithName) ?? _first([() => td.logoWithName]);
    final sdLogo = _nz(sd?.uploadLogo1?.toString()) ?? _nz(sd?.uploadLogo2?.toString());
    final logoUrl = dynLogo.isNotEmpty
        ? dynLogo
        : (logoWithName != null
        ? '$_imgBase/Upload/school/$logoWithName'
        : (sdLogo != null ? '$_imgBase/Upload/school/$sdLogo' : null));

    // Address + City + State ek line me
    final fullAddress = [t.address, t.city, t.state]
        .map((e) => (e ?? '').toString().trim())
        .where((e) => e.isNotEmpty)
        .join(', ');

    // Stationary Receipt API se School ki details
    final schoolName = _nz(sd?.schoolName) ??
        _nz(sc?.schoolName) ??
        dashName ??
        fromBoth(['schoolName']) ??
        'School';

    final affiliated = _nz(sd?.affiliationNumber?.toString()) ??
        _nz(sc?.affiliated) ??
        fromBoth(['affiliated']);

    final schoolAddress = _nz(sd?.schoolAddress?.toString()) ??
        _nz(sc?.schoolAddress) ??
        fromBoth(['schoolAddress']) ??
        '';


    // Stationary Receipt API se Phone -> pehle "schoolPhone", phir baaki
    final schoolPhone = _nz(sd?.schoolPhone?.toString()) ??
        _nz(sd?.mobileNumber?.toString()) ??
        _nz(sd?.phoneNumber1?.toString()) ??
        _nz(sd?.phoneNumber2?.toString()) ??
        _nz(sc?.schoolPhone) ??
        fromBoth(['schoolPhone']) ??
        '-';

    final schoolEmail = _nz(sd?.schoolEmailID?.toString()) ??
        _nz(sc?.schoolEmail) ??
        fromBoth(['schoolEmail']) ??
        '';

    return _CardData(
      name: _dash(t.name),
      empId: _dash(t.staffReg),
      designation: _dash(t.staffType),
      fatherName: _dash(t.fhname),
      dob: _fmtDate(t.dob),
      bloodGroup: _dash(t.bloodGroup),
      gender: _dash(t.gender),
      mobile: _dash(t.mobileNo),
      email: _dash(t.emailid),
      address: fullAddress.isEmpty ? '-' : fullAddress,
      joining: _fmtDate(t.dateofJoining),
      licenceNo: _dash(t.licenceNo),
      photoUrl: _ctrl.imageUrl(t.staffPic),
      session: _session.isEmpty ? '-' : _session,
      schoolName: schoolName,
      affiliated: affiliated,
      schoolAddress: schoolAddress,
      schoolPhone: schoolPhone,
      schoolEmail: schoolEmail,
      logoUrl: logoUrl,
    );
  }

  // ── Capture + PDF ────────────────────────────────────────────
  Future<_CapturedCard?> _captureCard(GlobalKey key) async {
    final boundary =
    key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return _CapturedCard(data.buffer.asUint8List(), image.width, image.height);
  }

  Future<Uint8List?> _buildCombinedPdf() async {
    final frontBytes = await _captureCard(_frontKey);
    final backBytes = await _captureCard(_backKey);
    if (frontBytes == null || backBytes == null) {
      AppSnackbar.error(_genericError);
      return null;
    }

    final frontImg = pw.MemoryImage(frontBytes.bytes);
    final backImg = pw.MemoryImage(backBytes.bytes);
    final t = _theme;

    final pageFormat = PdfPageFormat.a4.landscape;
    const double pageMargin = 24;
    const double sideGap = 20;
    final double sideW = (pageFormat.width - pageMargin * 2 - sideGap) / 2;
    final double maxH = pageFormat.height - pageMargin * 2 - 40;
    final double frontAsp = frontBytes.width / frontBytes.height;
    final double backAsp = backBytes.width / backBytes.height;
    double cardH = maxH;
    if (sideW / frontAsp < cardH) cardH = sideW / frontAsp;
    if (sideW / backAsp < cardH) cardH = sideW / backAsp;
    final double frontW = cardH * frontAsp;
    final double backW = cardH * backAsp;

    pw.Widget side(String label, pw.ImageProvider img, double w) => pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Container(
                width: 4,
                height: 14,
                decoration: pw.BoxDecoration(
                  color: t.pdfPrimary,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
                ),
              ),
              pw.SizedBox(width: 6),
              pw.Text(label,
                  style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      color: t.pdfPrimary,
                      letterSpacing: 0.4)),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Align(
            alignment: pw.Alignment.topCenter,
            child: pw.SizedBox(
              width: w,
              height: cardH,
              child: pw.Image(img, fit: pw.BoxFit.fill),
            ),
          ),
        ],
      ),
    );

    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      build: (ctx) => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          side('Front Side', frontImg, frontW),
          pw.SizedBox(width: 20),
          side('Back Side', backImg, backW),
        ],
      ),
    ));
    return pdf.save();
  }

  String get _fileName {
    final n = _ctrl.staffDetail.value?.name;
    return 'StaffIDCard_${(n == null || n.trim().isEmpty) ? 'Staff' : n.trim()}';
  }

  Future<void> _printCards() async {
    if (_ctrl.staffDetail.value == null) return;
    try {
      final bytes = await _buildCombinedPdf();
      if (bytes == null) return;
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: _fileName,
      );
    } catch (e, s) {
      AppSnackbar.apiError(e, stackTrace: s);
    }
  }

  Future<void> _shareCards() async {
    if (_ctrl.staffDetail.value == null) return;
    try {
      final bytes = await _buildCombinedPdf();
      if (bytes == null) return;
      await Printing.sharePdf(bytes: bytes, filename: '$_fileName.pdf');
    } catch (e, s) {
      AppSnackbar.apiError(e, stackTrace: s);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final loading = _ctrl.isLoading.value;
      final hasError = _ctrl.hasError.value;
      final staff = _ctrl.staffDetail.value;
      final ready = !loading && !hasError && staff != null;

      return Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF97144D),
          title: const Text(
            '🪪 Staff ID Card',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            IconButton(
              icon: const Icon(Icons.print, color: Colors.white),
              tooltip: 'Print Front & Back',
              onPressed: ready ? _printCards : null,
            ),
            IconButton(
              icon: const Icon(Icons.share, color: Colors.white),
              tooltip: 'Share PDF',
              onPressed: ready ? _shareCards : null,
            ),
          ],
        ),
        body: loading
            ? Center(child: CircularProgressIndicator(color: _theme.primary))
            : hasError
            ? _buildError()
            : staff == null
            ? const Center(child: Text('No data found'))
            : _buildIdCardView(staff),
      );
    });
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 56, color: Colors.red.shade300),
          SizedBox(height: 12.h),
          Text(_genericError,
              style: TextStyle(color: _textSecondary, fontSize: 14.sp)),
          SizedBox(height: 16.h),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: _theme.primary),
            icon: const Icon(Icons.refresh, color: Colors.white),
            label: const Text('Retry', style: TextStyle(color: Colors.white)),
            onPressed: _ctrl.fetchStaffDetail,
          ),
        ],
      ),
    );
  }

  Widget _shadowWrap(Widget child) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kCardRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildIdCardView(StaffDetailModel staff) {
    final data = _buildData(staff);

    final frontCard = _shadowWrap(
      RepaintBoundary(
        key: _frontKey,
        child: _FrontCard(data: data, theme: _theme, vertical: _isVertical),
      ),
    );

    final backCard = _shadowWrap(
      RepaintBoundary(
        key: _backKey,
        child: _BackCard(data: data, theme: _theme, vertical: _isVertical),
      ),
    );

    return Column(
      children: [
        _buildThemeSelector(),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _FlipCard(
                theme: _theme,
                vertical: _isVertical,
                front: frontCard,
                back: backCard,
              ),
              // Orientation button: Horizontal <-> Vertical, left corner me
              Positioned(
                top: 8.h,
                left: 12.w,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _theme.primary,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    padding:
                    EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    _isVertical ? Icons.crop_landscape : Icons.crop_portrait,
                    color: Colors.white,
                    size: 16.sp,
                  ),
                  label: Text(
                    _isVertical ? 'Horizontal' : 'Vertical',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => setState(() => _isVertical = !_isVertical),
                ),
              ),
              Positioned(
                top: 8.h,
                right: 12.w,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _theme.primary,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    padding:
                    EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(Icons.refresh, color: Colors.white, size: 16.sp),
                  label: Text(
                    'Refresh',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: _ctrl.fetchStaffDetail,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildThemeSelector() {
    return Container(
      height: 48.h,
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kStaffIdCardThemes.length,
        separatorBuilder: (_, __) => SizedBox(width: 8.w),
        itemBuilder: (_, i) {
          final t = kStaffIdCardThemes[i];
          final sel = i == _themeIndex;
          return GestureDetector(
            onTap: () => setState(() => _themeIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: sel ? t.primary : Colors.white,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: t.primary,
                  width: sel ? 0 : 1.5,
                ),
                boxShadow: sel
                    ? [
                  BoxShadow(
                      color: t.primary.withOpacity(0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
                ]
                    : [],
              ),
              child: Text(
                t.name,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: sel ? Colors.white : t.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  FLIP CARD  -  1 ungli = kisi bhi taraf ghumao, 2 ungli = zoom
// ═══════════════════════════════════════════════════════════════════════
class _FlipCard extends StatefulWidget {
  final Widget front;
  final Widget back;
  final StaffIdCardTheme theme;
  final bool vertical;

  const _FlipCard({
    required this.front,
    required this.back,
    required this.theme,
    this.vertical = false,
  });

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _Quat {
  final double w, x, y, z;
  const _Quat(this.w, this.x, this.y, this.z);
}

_Quat _quatFromMatrix(Matrix4 m) {
  final m00 = m.entry(0, 0), m01 = m.entry(0, 1), m02 = m.entry(0, 2);
  final m10 = m.entry(1, 0), m11 = m.entry(1, 1), m12 = m.entry(1, 2);
  final m20 = m.entry(2, 0), m21 = m.entry(2, 1), m22 = m.entry(2, 2);
  final tr = m00 + m11 + m22;
  double w, x, y, z;
  if (tr > 0) {
    final s = math.sqrt(tr + 1.0) * 2;
    w = 0.25 * s;
    x = (m21 - m12) / s;
    y = (m02 - m20) / s;
    z = (m10 - m01) / s;
  } else if (m00 > m11 && m00 > m22) {
    final s = math.sqrt(1.0 + m00 - m11 - m22) * 2;
    w = (m21 - m12) / s;
    x = 0.25 * s;
    y = (m01 + m10) / s;
    z = (m02 + m20) / s;
  } else if (m11 > m22) {
    final s = math.sqrt(1.0 + m11 - m00 - m22) * 2;
    w = (m02 - m20) / s;
    x = (m01 + m10) / s;
    y = 0.25 * s;
    z = (m12 + m21) / s;
  } else {
    final s = math.sqrt(1.0 + m22 - m00 - m11) * 2;
    w = (m10 - m01) / s;
    x = (m02 + m20) / s;
    y = (m12 + m21) / s;
    z = 0.25 * s;
  }
  final n = math.sqrt(w * w + x * x + y * y + z * z);
  return _Quat(w / n, x / n, y / n, z / n);
}

Matrix4 _matrixFromQuat(_Quat q) {
  final w = q.w, x = q.x, y = q.y, z = q.z;
  final m = Matrix4.identity();
  m.setEntry(0, 0, 1 - 2 * (y * y + z * z));
  m.setEntry(0, 1, 2 * (x * y - z * w));
  m.setEntry(0, 2, 2 * (x * z + y * w));
  m.setEntry(1, 0, 2 * (x * y + z * w));
  m.setEntry(1, 1, 1 - 2 * (x * x + z * z));
  m.setEntry(1, 2, 2 * (y * z - x * w));
  m.setEntry(2, 0, 2 * (x * z - y * w));
  m.setEntry(2, 1, 2 * (y * z + x * w));
  m.setEntry(2, 2, 1 - 2 * (x * x + y * y));
  return m;
}

_Quat _slerp(_Quat a, _Quat b, double t) {
  double bw = b.w, bx = b.x, by = b.y, bz = b.z;
  double dot = a.w * bw + a.x * bx + a.y * by + a.z * bz;
  if (dot < 0) {
    bw = -bw;
    bx = -bx;
    by = -by;
    bz = -bz;
    dot = -dot;
  }
  double k1, k2;
  if (dot > 0.9995) {
    k1 = 1 - t;
    k2 = t;
  } else {
    final theta = math.acos(dot);
    final sinT = math.sin(theta);
    k1 = math.sin((1 - t) * theta) / sinT;
    k2 = math.sin(t * theta) / sinT;
  }
  final w = a.w * k1 + bw * k2;
  final x = a.x * k1 + bx * k2;
  final y = a.y * k1 + by * k2;
  final z = a.z * k1 + bz * k2;
  final n = math.sqrt(w * w + x * x + y * y + z * z);
  return _Quat(w / n, x / n, y / n, z / n);
}

class _FlipCardState extends State<_FlipCard>
    with SingleTickerProviderStateMixin {
  Matrix4 _rot = Matrix4.identity();

  double _zoom = 1.0;
  double _baseZoom = 1.0;
  int _lastPointers = 0;

  static const double _sensitivity = 0.012;
  static const double _minZoom = 0.8;
  static const double _maxZoom = 3.0;

  late final AnimationController _anim;
  _Quat? _qFrom;
  _Quat? _qTo;
  Matrix4? _target;
  double _zFrom = 1.0;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )
      ..addListener(_onAnimTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && _target != null) {
          setState(() {
            _rot = _target!;
            _zoom = 1.0;
          });
        }
      });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _onAnimTick() {
    if (_qFrom == null || _qTo == null) return;
    final t = Curves.easeInOut.transform(_anim.value);
    setState(() {
      _rot = _matrixFromQuat(_slerp(_qFrom!, _qTo!, t));
      _zoom = _zFrom + (1.0 - _zFrom) * t;
    });
  }

  void _animateTo(Matrix4 target) {
    _target = target;
    _qFrom = _quatFromMatrix(_rot);
    _qTo = _quatFromMatrix(target);
    _zFrom = _zoom;
    _anim.forward(from: 0);
  }

  bool get _isFlatFront =>
      (_rot.entry(0, 0) + _rot.entry(1, 1) + _rot.entry(2, 2)) > 2.98 &&
          (_zoom - 1.0).abs() < 0.02;

  void _toggleShape() {
    final target = _isFlatFront
        ? (Matrix4.identity()..rotateY(math.pi))
        : Matrix4.identity();
    _animateTo(target);
  }

  void _reset() => _animateTo(Matrix4.identity());

  void _onScaleStart(ScaleStartDetails d) {
    _anim.stop();
    _baseZoom = _zoom;
    _lastPointers = d.pointerCount;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount != _lastPointers) {
      _lastPointers = d.pointerCount;
      _baseZoom = _zoom;
      return;
    }
    if (d.pointerCount >= 2) {
      setState(() {
        _zoom = (_baseZoom * d.scale).clamp(_minZoom, _maxZoom).toDouble();
      });
    } else {
      final delta = Matrix4.identity()
        ..rotateX(d.focalPointDelta.dy * _sensitivity)
        ..rotateY(-d.focalPointDelta.dx * _sensitivity);
      setState(() => _rot = delta * _rot);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;

    final bool frontVisible = _rot.entry(2, 2) >= 0;

    final Matrix4 persp = Matrix4.identity()..setEntry(3, 2, 0.0008);
    final Matrix4 zoomM = Matrix4.diagonal3Values(_zoom, _zoom, 1.0);
    final Matrix4 frontM = persp * zoomM * _rot;
    final Matrix4 backM = frontM * (Matrix4.identity()..rotateY(math.pi));

    // Horizontal = 428/270, Vertical = 270/428
    final double aspect = widget.vertical ? (_kDesignH / _kDesignW) : _kCardAspect;

    return LayoutBuilder(
      builder: (context, cons) {
        const double reserved = 190;
        double w = math.min(cons.maxWidth - 32, 440.0);
        final double availH = cons.maxHeight - reserved;
        if (availH > 0 && w / aspect > availH) {
          w = availH * aspect;
        }
        w = math.max(w, 160.0);
        final double h = w / aspect;

        Widget face(Key k, Matrix4 m, Widget child) => Transform(
          key: k,
          alignment: Alignment.center,
          transform: m,
          child: SizedBox(
            width: w,
            height: h,
            child: FittedBox(fit: BoxFit.contain, child: child),
          ),
        );

        final frontFace =
        face(const ValueKey('front-face'), frontM, widget.front);
        final backFace = face(const ValueKey('back-face'), backM, widget.back);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onDoubleTap: _reset,
          child: SizedBox.expand(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 4,
                        height: 20,
                        decoration: BoxDecoration(
                          color: t.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        frontVisible ? 'Front Side' : 'Back Side',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: t.primary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  SizedBox(
                    width: w,
                    height: h,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: frontVisible
                          ? [backFace, frontFace]
                          : [frontFace, backFace],
                    ),
                  ),
                  SizedBox(height: 24.h),
                  Text(
                    'MOVE YOUR CARD IN ANY DIRECTION WITH YOUR FINGER TIPS\n'
                        'PINCH WITH TWO FINGERS TO ZOOM',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: _textSecondary,
                      height: 1.5,
                    ),
                  ),
                  SizedBox(height: 14.h),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: t.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      padding: EdgeInsets.symmetric(
                          horizontal: 22.w, vertical: 10.h),
                    ),
                    icon: const Icon(Icons.crop_rotate, color: Colors.white),
                    label: const Text(
                      'Reshape Card',
                      style: TextStyle(color: Colors.white),
                    ),
                    onPressed: _toggleShape,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  PHOTO WIDGET (fixed)
// ═══════════════════════════════════════════════════════════════════════
class _IdPhoto extends StatelessWidget {
  final String? imageUrl;
  final double width;
  final double height;
  final double borderRadius;
  final Color borderColor;
  final Color bgColor;
  final Widget placeholder;

  const _IdPhoto({
    required this.imageUrl,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.borderColor,
    required this.bgColor,
    required this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 2),
        color: bgColor,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 2),
        child: imageUrl != null
            ? Image.network(
          imageUrl!,
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (_, __, ___) => placeholder,
        )
            : placeholder,
      ),
    );
  }
}

Widget _schoolLogo(String? logoUrl, StaffIdCardTheme t, double size) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: ClipOval(
      child: logoUrl != null
          ? CachedNetworkImage(
        imageUrl: logoUrl,
        fit: BoxFit.contain,
        placeholder: (_, __) =>
            Icon(Icons.school, color: t.primary, size: size / 2),
        errorWidget: (_, __, ___) =>
            Icon(Icons.school, color: t.primary, size: size / 2),
      )
          : Icon(Icons.school, color: t.primary, size: size / 2),
    ),
  );
}

// ═══════════════════════════════════════════════════════════
//  FRONT CARD  (fixed design size 428 x 270 landscape / 270 x 428 portrait)
// ═══════════════════════════════════════════════════════════
class _FrontCard extends StatelessWidget {
  final _CardData data;
  final StaffIdCardTheme theme;
  final bool vertical;

  const _FrontCard({
    required this.data,
    required this.theme,
    this.vertical = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final d = data;

    // Vertical (portrait) mode
    if (vertical) {
      return _buildVertical(context, t, d);
    }

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
        width: _kDesignW,
        height: _kDesignH,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_kCardRadius),
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                height: 78,
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.primary, t.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    _schoolLogo(d.logoUrl, t, 48),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              d.schoolName.toUpperCase(),
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          if (d.affiliated != null)
                            Text(
                              d.affiliated!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10),
                            ),
                          Text(
                            d.schoolAddress,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 10),
                          ),
                          if (d.schoolPhone != '-')
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.phone_in_talk_rounded,
                                    color: Colors.white70, size: 12),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    d.schoolPhone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 10),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Ribbon
              Container(
                width: double.infinity,
                height: 18,
                alignment: Alignment.center,
                color: t.ribbonBg,
                child: Text(
                  'STAFF IDENTITY CARD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: t.ribbonText,
                    letterSpacing: 2,
                  ),
                ),
              ),

              // Body
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _IdPhoto(
                            imageUrl: d.photoUrl,
                            width: 78,
                            height: 88,
                            borderRadius: 10,
                            borderColor: t.primaryLight,
                            bgColor: t.ribbonBg,
                            placeholder: Icon(Icons.person,
                                size: 36, color: t.primaryLight),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            constraints: const BoxConstraints(maxWidth: 90),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: t.primary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              d.designation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, cons) => FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: cons.maxWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    d.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: _textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    'Staff ID: ${d.empId}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 9.5,
                                        color: t.primaryLight,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 6),
                                  _infoRow('Father', d.fatherName),
                                  _infoRow('DOB', d.dob),
                                  _infoRow('Blood Grp', d.bloodGroup),
                                  _infoRow('Mobile', d.mobile),
                                  _infoRow('Joined', d.joining),

                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Footer
              Container(
                width: double.infinity,
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.primary, t.primaryLight],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Session: ${d.session}',
                      maxLines: 1,
                      style:
                      const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        d.schoolEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── Vertical (portrait) front: 270 x 428 ─────────────
  Widget _buildVertical(BuildContext context, StaffIdCardTheme t, _CardData d) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
        width: _kDesignH,
        height: _kDesignW,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_kCardRadius),
          child: Column(
            children: [
              // Header (logo upar, school details neeche, center me)
              Container(
                width: double.infinity,
                height: 118,
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.primary, t.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 242,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _schoolLogo(d.logoUrl, t, 38),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              d.schoolName.toUpperCase(),
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          if (d.affiliated != null)
                            Text(
                              d.affiliated!,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10),
                            ),
                          Text(
                            d.schoolAddress,
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 10),
                          ),
                          if (d.schoolPhone != '-')
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.phone_in_talk_rounded,
                                    color: Colors.white70, size: 12),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    d.schoolPhone,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 10),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Ribbon
              Container(
                width: double.infinity,
                height: 18,
                alignment: Alignment.center,
                color: t.ribbonBg,
                child: Text(
                  'STAFF IDENTITY CARD',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: t.ribbonText,
                    letterSpacing: 2,
                  ),
                ),
              ),

              // Body (photo upar, details neeche)
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: LayoutBuilder(
                    builder: (context, cons) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: cons.maxWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _IdPhoto(
                              imageUrl: d.photoUrl,
                              width: 84,
                              height: 96,
                              borderRadius: 10,
                              borderColor: t.primaryLight,
                              bgColor: t.ribbonBg,
                              placeholder: Icon(Icons.person,
                                  size: 38, color: t.primaryLight),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              constraints: const BoxConstraints(maxWidth: 140),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: t.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                d.designation,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              d.name,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _textPrimary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Staff ID: ${d.empId}',
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 9.5,
                                  color: t.primaryLight,
                                  fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding:
                              const EdgeInsets.symmetric(horizontal: 10),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _infoRow('Father', d.fatherName),
                                  _infoRow('DOB', d.dob),
                                  _infoRow('Blood Grp', d.bloodGroup),
                                  _infoRow('Mobile', d.mobile),
                                  _infoRow('Joined', d.joining),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Footer
              Container(
                width: double.infinity,
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.primary, t.primaryLight],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Session: ${d.session}',
                      maxLines: 1,
                      style:
                      const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        d.schoolEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(
              '$label :',
              maxLines: 1,
              style: const TextStyle(
                  fontSize: 10,
                  color: _textSecondary,
                  fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10,
                  color: _textPrimary,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  BACK CARD  (fixed design size 428 x 270 landscape / 270 x 428 portrait)
// ═══════════════════════════════════════════════════════════
class _BackCard extends StatelessWidget {
  final _CardData data;
  final StaffIdCardTheme theme;
  final bool vertical;

  const _BackCard({
    required this.data,
    required this.theme,
    this.vertical = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final d = data;

    // Vertical (portrait) mode
    if (vertical) {
      return _buildVertical(context, t, d);
    }

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
        width: _kDesignW,
        height: _kDesignH,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_kCardRadius),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: 26,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.primary, t.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    d.schoolName.toUpperCase(),
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),

              Expanded(
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Left: school logo + staff name + staff type
                      SizedBox(
                        width: 112,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: t.primaryLight, width: 2),
                              ),
                              child: ClipOval(
                                child: d.logoUrl != null
                                    ? CachedNetworkImage(
                                  imageUrl: d.logoUrl!,
                                  fit: BoxFit.contain,
                                  placeholder: (_, __) => Icon(
                                      Icons.school,
                                      color: t.primary,
                                      size: 30),
                                  errorWidget: (_, __, ___) => Icon(
                                      Icons.school,
                                      color: t.primary,
                                      size: 30),
                                )
                                    : Icon(Icons.school,
                                    color: t.primary, size: 30),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: 108,
                              child: Text(
                                d.name,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: _textPrimary),
                              ),
                            ),
                            const SizedBox(height: 2),
                            SizedBox(
                              width: 108,
                              child: Text(
                                d.designation,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: t.primaryLight),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: t.ribbonBg),

                      // Right: contact + note
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, cons) => FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: cons.maxWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _backRow(Icons.phone_in_talk_rounded,
                                      'Phone', d.mobile, t),
                                  _backRow(Icons.email_outlined, 'Email',
                                      d.email, t),
                                  _backRow(Icons.home_outlined, 'Address',
                                      d.address, t),
                                  _backRow(Icons.badge_outlined, 'License',
                                      d.licenceNo, t),
                                  _backRow(Icons.person_outline, 'Gender',
                                      d.gender, t),
                                  _backRow(Icons.bloodtype_outlined,
                                      'Blood Grp', d.bloodGroup, t),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: t.ribbonBg,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'This card is the property of the school.\n'
                                          'If found, please return to:\n'
                                          '${d.schoolName} | ${d.schoolAddress}\n'
                                          '📞 ${d.schoolPhone}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 8,
                                          color: _textSecondary,
                                          height: 1.4),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Container(
                width: double.infinity,
                height: 20,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                color: t.footerBg,
                child: const Text(
                  'Authorised Signature ____________________',
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  style: TextStyle(color: Colors.white70, fontSize: 9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── Vertical (portrait) back: 270 x 428 ─────────────
  Widget _buildVertical(BuildContext context, StaffIdCardTheme t, _CardData d) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox(
        width: _kDesignH,
        height: _kDesignW,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_kCardRadius),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: 26,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [t.primary, t.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    d.schoolName.toUpperCase(),
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),

              Expanded(
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: LayoutBuilder(
                    builder: (context, cons) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: cons.maxWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top: school logo + staff name + staff type
                            Center(
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: t.primaryLight, width: 2),
                                ),
                                child: ClipOval(
                                  child: d.logoUrl != null
                                      ? CachedNetworkImage(
                                    imageUrl: d.logoUrl!,
                                    fit: BoxFit.contain,
                                    placeholder: (_, __) => Icon(
                                        Icons.school,
                                        color: t.primary,
                                        size: 30),
                                    errorWidget: (_, __, ___) => Icon(
                                        Icons.school,
                                        color: t.primary,
                                        size: 30),
                                  )
                                      : Icon(Icons.school,
                                      color: t.primary, size: 30),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: Text(
                                d.name,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _textPrimary),
                              ),
                            ),
                            const SizedBox(height: 2),
                            SizedBox(
                              width: double.infinity,
                              child: Text(
                                d.designation,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: t.primaryLight),
                              ),
                            ),
                            Container(
                                height: 1,
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                color: t.ribbonBg),

                            // Contact + note
                            _backRow(Icons.phone_in_talk_rounded, 'Phone',
                                d.mobile, t),
                            _backRow(Icons.email_outlined, 'Email', d.email, t),
                            _backRow(Icons.home_outlined, 'Address', d.address,
                                t),
                            _backRow(Icons.badge_outlined, 'License',
                                d.licenceNo, t),
                            _backRow(Icons.person_outline, 'Gender', d.gender,
                                t),
                            _backRow(Icons.bloodtype_outlined, 'Blood Grp',
                                d.bloodGroup, t),
                            const SizedBox(height: 4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: t.ribbonBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'This card is the property of the school.\n'
                                    'If found, please return to:\n'
                                    '${d.schoolName} | ${d.schoolAddress}\n'
                                    '📞 ${d.schoolPhone}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 8,
                                    color: _textSecondary,
                                    height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Container(
                width: double.infinity,
                height: 20,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                color: t.footerBg,
                child: const Text(
                  'Authorised Signature ____________________',
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  style: TextStyle(color: Colors.white70, fontSize: 9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _backRow(IconData icon, String label, String value, StaffIdCardTheme t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 11, color: t.primaryLight),
          const SizedBox(width: 4),
          SizedBox(
            width: 54,
            child: Text(
              '$label :',
              maxLines: 1,
              style: const TextStyle(
                  fontSize: 9.5,
                  color: _textSecondary,
                  fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 9.5,
                  color: _textPrimary,
                  fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}