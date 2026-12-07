import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_file_downloader/flutter_file_downloader.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart'; // 🆕 ADDED: PDF viewer

import '../controller/note_controller.dart';
import '../models/classmodel.dart';
import '../models/sectionmodel.dart';
import '../models/subject_model.dart';
import '../models/viewsectionmodel.dart';
import '../models/vnote_model.dart';
import '../res/app_url.dart'; // ✅ new model imported (VNoteModel / Dataa)
import '../utils/app_snackbar.dart'; // 🆕 ADDED: common snackbar

const Color axisMaroon = Color(0xFF97144D);
const Color axisMaroonShade50 = Color(0xFFF3E0E9);
const Color axisMaroonShade300 = Color(0xFFC0568C);
const Color axisMaroonShade400 = Color(0xFFAE3B77);
const Color axisMaroonShade600 = Color(0xFFA61856);
const Color axisMaroonShade700 = Color(0xFF97144D);
const Color axisMaroonShade800 = Color(0xFF800F40);

class NoteScreen extends GetView<NoteController> {
  const NoteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          backgroundColor: axisMaroonShade800,
          title: const Text(
            "📝 Notes",
            style: TextStyle(color: Colors.white),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.note_add, color: Colors.white),
                text: "Add Note",
              ),
              Tab(
                icon: Icon(Icons.notes, color: Colors.white),
                text: "View Notes",
              ),
            ],
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white,
          ),
        ),
        body: const TabBarView(
          children: [
            AddNoteTab(),
            ViewNoteTab(),
          ],
        ),
      ),
    );
  }
}

// ========================== ADD NOTE TAB ==========================
class AddNoteTab extends GetView<NoteController> {
  const AddNoteTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🆕 CHANGED: dropdown -> horizontal multi-select chips
          _sectionLabel("Select Class (Multiple)"),
          SizedBox(height: 8.h),
          _classMultiSelect(),
          SizedBox(height: 16.h),

          _sectionLabel("Select Section (Multiple)"),
          SizedBox(height: 8.h),
          _sectionMultiSelect(),
          SizedBox(height: 16.h),

          _sectionLabel("Select Subject (Multiple)"),
          SizedBox(height: 8.h),
          _subjectMultiSelect(),
          SizedBox(height: 16.h),

          // Remarks
          TextField(
            decoration: const InputDecoration(
              labelText: 'Remarks',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => controller.remarks.value = value,
          ),
          SizedBox(height: 16.h),

          // File Picker
          _buildFilePicker(context),
          SizedBox(height: 24.h),

          // Submit Button
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.pink.shade300, Colors.pink.shade500],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.save, color: Colors.white),
              label: const Text(
                'Submit',
                style: TextStyle(color: Colors.white, fontSize: 15),
              ),
              onPressed: () => controller.registerNote(controller.remarks.value),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding:
                EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 15.sp,
      fontWeight: FontWeight.w700,
      color: Colors.blueGrey.shade800,
    ),
  );

  // 🆕 NEW: horizontal scrollable multi-select chips for Class
  // 🔧 FIX: ab controller.isClassLoading check ho raha hai (isLoading nahi),
  // taaki subject/section fetch chalte waqt yeh widget stuck na dikhe.
  Widget _classMultiSelect() {
    return SizedBox(
      height: 42.h,
      child: Obx(() {
        if (controller.isClassLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.listDataa.isEmpty) {
          return Text(
            "No classes found",
            style: TextStyle(fontSize: 12.sp, color: Colors.grey),
          );
        }
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: controller.listDataa.length,
          separatorBuilder: (_, __) => SizedBox(width: 8.w),
          itemBuilder: (context, index) {
            final cls = controller.listDataa[index];
            return Obx(() {
              final isSelected =
              controller.selectedClassIds.contains(cls.classId);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (cls.classId != null) {
                    controller.toggleClassSelection(cls.classId!);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                  EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: isSelected ? axisMaroon : const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: isSelected ? axisMaroon : Colors.grey.shade300,
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected) ...[
                        Icon(Icons.check_circle,
                            size: 14.sp, color: Colors.white),
                        SizedBox(width: 4.w),
                      ],
                      Text(
                        cls.className ?? "",
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            });
          },
        );
      }),
    );
  }

  // 🆕 NEW: horizontal scrollable multi-select chips for Section
  // 🔧 FIX: ab controller.isSectionLoading check ho raha hai (isLoading nahi).
  Widget _sectionMultiSelect() {
    return SizedBox(
      height: 42.h,
      child: Obx(() {
        if (controller.isSectionLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.sectionList.isEmpty) {
          return Text(
            "No sections found",
            style: TextStyle(fontSize: 12.sp, color: Colors.grey),
          );
        }
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: controller.sectionList.length,
          separatorBuilder: (_, __) => SizedBox(width: 8.w),
          itemBuilder: (context, index) {
            final sec = controller.sectionList[index];
            return Obx(() {
              final isSelected =
              controller.selectedSectionIds.contains(sec.sectionId);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (sec.sectionId != null) {
                    controller.toggleSectionSelection(sec.sectionId!);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                  EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: isSelected ? axisMaroon : const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: isSelected ? axisMaroon : Colors.grey.shade300,
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected) ...[
                        Icon(Icons.check_circle,
                            size: 14.sp, color: Colors.white),
                        SizedBox(width: 4.w),
                      ],
                      Text(
                        sec.section ?? "",
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            });
          },
        );
      }),
    );
  }

  // 🆕 NEW: horizontal scrollable multi-select chips for Subject
  // 🔧 FIX (main issue): pehle yahan controller.isLoading check ho raha
  // tha — jo classes/sections/subjects/notes SABKE liye shared tha.
  // Staff login mein jab classes+sections+subjects ek saath fetch ho
  // rahe the, to koi ek jaldi finish hoke isLoading(false) kar deta
  // tha aur widget "No subjects found" dikha deta tha, chahe subjects
  // ka data thoda der baad successfully aa bhi jaata. Ab sirf
  // isSubjectLoading check ho raha hai jo sirf subject-fetch ke saath
  // hi true/false hota hai.
  Widget _subjectMultiSelect() {
    return SizedBox(
      height: 42.h,
      child: Obx(() {
        if (controller.isSubjectLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.subjectlist.isEmpty) {
          return Text(
            "No subjects found",
            style: TextStyle(fontSize: 12.sp, color: Colors.grey),
          );
        }
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: controller.subjectlist.length,
          separatorBuilder: (_, __) => SizedBox(width: 8.w),
          itemBuilder: (context, index) {
            final subj = controller.subjectlist[index];
            return Obx(() {
              final isSelected =
              controller.selectedSubjectIds.contains(subj.subjectId);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (subj.subjectId != null) {
                    controller.toggleSubjectSelection(subj.subjectId!);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                  EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: isSelected ? axisMaroon : const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: isSelected ? axisMaroon : Colors.grey.shade300,
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected) ...[
                        Icon(Icons.check_circle,
                            size: 14.sp, color: Colors.white),
                        SizedBox(width: 4.w),
                      ],
                      Text(
                        subj.subject ?? "",
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            });
          },
        );
      }),
    );
  }

  Widget _buildFilePicker(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Note File (Image / PDF)",
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
        ),
        SizedBox(height: 8.h),
        Obx(() {
          final file = controller.imageFile.value;
          return GestureDetector(
            onTap: () => _showPickerOptions(context),
            child: Container(
              height: 160.h,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: axisMaroonShade300, width: 1.5),
                borderRadius: BorderRadius.circular(12.r),
                color: axisMaroonShade50,
              ),
              child: file != null
                  ? _buildFilePreview(file)
                  : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle_outline,
                      size: 40.sp, color: axisMaroonShade400),
                  SizedBox(height: 8.h),
                  Text(
                    "Tap to select file",
                    style: TextStyle(
                        fontSize: 14.sp, color: axisMaroonShade600),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    "Camera • Gallery • PDF",
                    style: TextStyle(
                        fontSize: 12.sp, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          );
        }),

        // Remove file button
        Obx(() => controller.imageFile.value != null
            ? Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => controller.imageFile.value = null,
            icon: const Icon(Icons.delete_outline,
                color: Colors.red, size: 18),
            label: const Text("Remove",
                style: TextStyle(color: Colors.red)),
          ),
        )
            : const SizedBox()),
      ],
    );
  }

  Widget _buildFilePreview(File file) {
    final isPdf = file.path.toLowerCase().endsWith('.pdf');
    if (isPdf) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.picture_as_pdf, size: 54.sp, color: Colors.red.shade400),
          SizedBox(height: 8.h),
          Text(
            file.path.split('/').last,
            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4.h),
          Text(
            "PDF Selected ✓",
            style:
            TextStyle(fontSize: 12.sp, color: Colors.green.shade600),
          ),
        ],
      );
    } else {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.file(file, fit: BoxFit.cover),
            Positioned(
              bottom: 6,
              right: 6,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  "Image Selected ✓",
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  void _showPickerOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 16.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                "Select File From",
                style:
                TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _pickerOptionTile(
                    icon: Icons.camera_alt,
                    label: "Camera",
                    color: Colors.blue,
                    onTap: () async {
                      Get.back();
                      final picker = ImagePicker();
                      final photo = await picker.pickImage(
                          source: ImageSource.camera, imageQuality: 80);
                      if (photo != null) {
                        controller.imageFile.value = File(photo.path);
                      }
                    },
                  ),
                  _pickerOptionTile(
                    icon: Icons.photo_library,
                    label: "Gallery",
                    color: Colors.purple,
                    onTap: () async {
                      Get.back();
                      final picker = ImagePicker();
                      final photo = await picker.pickImage(
                          source: ImageSource.gallery, imageQuality: 80);
                      if (photo != null) {
                        controller.imageFile.value = File(photo.path);
                      }
                    },
                  ),
                  _pickerOptionTile(
                    icon: Icons.picture_as_pdf,
                    label: "PDF",
                    color: Colors.red,
                    onTap: () async {
                      Get.back();
                      FilePickerResult? result =
                      await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['pdf'],
                      );
                      if (result != null &&
                          result.files.single.path != null) {
                        controller.imageFile.value =
                            File(result.files.single.path!);
                      }
                    },
                  ),
                ],
              ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pickerOptionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            label,
            style:
            TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// ========================== PDF VIEWER SCREEN ==========================
// 🆕 ADDED: PDF ko app ke andar kholne ke liye (network se load hoti hai)
class NotePdfViewerScreen extends StatelessWidget {
  final String url;
  final String title;

  const NotePdfViewerScreen({
    super.key,
    required this.url,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: axisMaroonShade800,
        title: Text(
          title,
          style: TextStyle(color: Colors.white, fontSize: 14.sp),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: SfPdfViewer.network(
        url,
        onDocumentLoadFailed: (details) {
          debugPrint("PDF load error: ${details.error} | ${details.description}");
          AppSnackbar.apiError(details.description);
        },
      ),
    );
  }
}

// ========================== VIEW NOTE TAB ==========================
class ViewNoteTab extends StatefulWidget {
  const ViewNoteTab({super.key});

  @override
  State<ViewNoteTab> createState() => _ViewNoteTabState();
}

class _ViewNoteTabState extends State<ViewNoteTab> {
  final NoteController controller = Get.find<NoteController>();

  final Map<int, double> _downloadProgress = {};
  final Map<int, bool> _isDownloading = {};

  // 🆕 ADDED: search bar state (Notification jaisa hi)
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // 🆕 ADDED: pull to refresh state
  bool _isRefreshing = false;

  Future<void> _onRefresh() async {
    _isRefreshing = true;
    try {
      await controller.fetchVNotes();
    } finally {
      _isRefreshing = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchVNotes();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // 🆕 ADDED: check karo ki file image hai ya nahi
  bool _isImageFile(String path) {
    final p = path.toLowerCase().split('?').first;
    return p.endsWith('.jpg') ||
        p.endsWith('.jpeg') ||
        p.endsWith('.png') ||
        p.endsWith('.webp') ||
        p.endsWith('.gif') ||
        p.endsWith('.bmp');
  }

  // 🆕 ADDED: check karo ki file pdf hai ya nahi
  bool _isPdfFile(String path) {
    final p = path.toLowerCase().split('?').first;
    return p.endsWith('.pdf');
  }

  String formatDate(String? date) {
    if (date == null || date.isEmpty) return "";
    try {
      final parsedDate = DateTime.parse(date);
      return DateFormat('dd-MM-yyyy').format(parsedDate);
    } catch (e) {
      return "";
    }
  }

  ListDaataa? _findSubjectById(dynamic subjectId) {
    try {
      return controller.subjectlist.firstWhere((s) => s.subjectId == subjectId);
    } catch (_) {
      return null;
    }
  }


  ListDataa? _findClassById(dynamic classId) {
    try {
      return controller.listDataa.firstWhere((c) => c.classId == classId);
    } catch (_) {
      return null;
    }
  }


  stListData? _findSectionById(dynamic sectionId) {
    try {
      return controller.sectionList.firstWhere((s) => s.sectionId == sectionId);
    } catch (_) {
      return null;
    }
  }

  // ✅ flutter_file_downloader se download — Admin app jaisa same logic
  Future<void> _downloadAndShare({
    required String url,
    required String fileName,
    required int index,
    required String className,
    required String sectionName,
    required String noteTitle,
    required String remarks,
    required String date,
  }) async {
    setState(() {
      _isDownloading[index] = true;
      _downloadProgress[index] = 0;
    });

    await FileDownloader.downloadFile(
      url: url,
      name: fileName,
      notificationType: NotificationType.all,
      downloadDestination: DownloadDestinations.publicDownloads,
      onProgress: (name, progress) {
        if (mounted) {
          setState(() {
            _downloadProgress[index] = (progress ?? 0) / 100;
          });
        }
      },
      onDownloadCompleted: (path) async {
        if (mounted) {
          setState(() {
            _isDownloading[index] = false;
            _downloadProgress[index] = 1.0;
          });
        }

        // 🆕 CHANGED: _showSnack -> AppSnackbar
        AppSnackbar.success("File downloaded successfully",
            title: "Downloaded ✓");

        await Future.delayed(const Duration(milliseconds: 500));

        await Share.shareXFiles(
          [XFile(path)],
          subject: 'Note – $noteTitle',
          text: '📚 Title: $noteTitle\n'
              '🏫 Class: $className\n'
              '📋 Section: $sectionName\n'
              '📝 Remarks: $remarks\n'
              '🗓️ Date: $date',
        );
      },
      onDownloadError: (errorMessage) {
        if (kDebugMode) {
          print("Download Error: $errorMessage");
        }
        if (mounted) {
          setState(() => _isDownloading[index] = false);
        }
        // 🆕 CHANGED: raw error nahi, sirf "Something went wrong" dikhega,
        // asli error console me print hoga
        AppSnackbar.apiError(errorMessage);
      },
    );
  }

  // 🆕 ADDED: search bar widget (title/message/remarks/class/section pe filter)
  Widget _buildSearchBar() {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) {
          setState(() {
            _searchQuery = val.trim().toLowerCase();
          });
        },
        decoration: InputDecoration(
          hintText: "Search by message, remarks, class or section...",
          hintStyle: TextStyle(fontSize: 13.sp, color: Colors.grey.shade400),
          prefixIcon: const Icon(Icons.search, color: axisMaroonShade700),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.clear, color: Colors.grey),
            onPressed: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
          )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
          EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16.r),
      // 🔧 FIX: yeh tab notes list dikhata hai, isliye ab isNotesLoading
      // check ho raha hai (isLoading nahi), taaki class/section/subject
      // fetch chalte waqt yeh tab galat waqt par spinner na dikhaye.
      child: Obx(() {
        // 🆕 CHANGED: refresh ke time full-screen loader nahi dikhega
        if (controller.isNotesLoading.value && !_isRefreshing) {
          return const Center(child: CircularProgressIndicator());
        }

        final allData = controller.listData;

        // 🆕 ADDED: local search filter
        final data = _searchQuery.isEmpty
            ? allData
            : allData.where((item) {
          final noteMessage = (item.message ?? '').toLowerCase();
          final remarks = (item.remarks ?? '').toLowerCase();
          final className = (item.className ?? '').toLowerCase();
          final sectionName = (item.sectionName ?? '').toLowerCase();
          return noteMessage.contains(_searchQuery) ||
              remarks.contains(_searchQuery) ||
              className.contains(_searchQuery) ||
              sectionName.contains(_searchQuery);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchBar(),
            Expanded(
              // 🆕 ADDED: pull to refresh
              child: RefreshIndicator(
                color: axisMaroon,
                onRefresh: _onRefresh,
                child: data.isEmpty
                    ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: 300.h,
                      child: Center(
                        child: Text(
                          allData.isEmpty
                              ? 'No notes found'
                              : 'No matching notes',
                          style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                )
                    : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: data.length,
                  itemBuilder: (context, index) {
                    final Dataa item = data[index];

                    final subjectItem = _findSubjectById(item.subjectId);

                    final classItem = _findClassById(item.classId);
                    final sectionItem = _findSectionById(item.sectionId);

                    final className = classItem?.className ?? 'N/A';
                    final sectionName = sectionItem?.section ?? 'N/A';
                    final subjectName = subjectItem?.subject ?? 'N/A';


                    final noteMessage = item.remarks ?? 'No Remarks';
                    final remarks = item.remarks ?? 'No Remarks';
                    final date = formatDate(item.createDate ?? '');

                    final downloading = _isDownloading[index] ?? false;
                    final progress = _downloadProgress[index] ?? 0.0;

                    final hasFile =
                        item.notesFile != null && item.notesFile!.isNotEmpty;

                    return Container(
                      margin: EdgeInsets.only(bottom: 14.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(14.r),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 34.r,
                                  width: 34.r,
                                  decoration: BoxDecoration(
                                    color: Colors.purple.shade50,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Icon(
                                    Icons.menu_book,
                                    color: Colors.purple.shade700,
                                    size: 18.sp,
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Note: $noteMessage',
                                        softWrap: true,
                                        style: TextStyle(
                                          fontSize: 15.sp,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: 2.h),
                                      Text(
                                        "Date: $date",
                                        style: TextStyle(
                                          fontSize: 12.sp,
                                          color: Colors.grey.shade700,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8.h),
                            SizedBox(height: 10.h),
                            Divider(color: Colors.grey.shade300, height: 1),
                            SizedBox(height: 10.h),

                            Text(
                              'Class: $className',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              'Section: $sectionName',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            if (hasFile) ...[
                              SizedBox(height: 12.h),
                              Divider(color: Colors.grey.shade200, height: 1),
                              SizedBox(height: 10.h),

                              // 🆕 ADDED: image direct card me dikhao
                              if (_isImageFile(item.notesFile!)) ...[
                                GestureDetector(
                                  onTap: () {
                                    // tap karne par full screen zoom view
                                    Get.dialog(
                                      Dialog(
                                        backgroundColor: Colors.black,
                                        insetPadding: EdgeInsets.all(8.r),
                                        child: Stack(
                                          children: [
                                            InteractiveViewer(
                                              child: Image.network(
                                                AppUrl.testNotesFileUrl(
                                                    item.notesFile!),
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                            Positioned(
                                              top: 4,
                                              right: 4,
                                              child: IconButton(
                                                icon: const Icon(Icons.close,
                                                    color: Colors.white),
                                                onPressed: () => Get.back(),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10.r),
                                    child: Image.network(
                                      AppUrl.testNotesFileUrl(item.notesFile!),
                                      width: double.infinity,
                                      height: 180.h,
                                      fit: BoxFit.cover,
                                      loadingBuilder:
                                          (ctx, child, progress) {
                                        if (progress == null) return child;
                                        return SizedBox(
                                          height: 180.h,
                                          child: const Center(
                                            child:
                                            CircularProgressIndicator(),
                                          ),
                                        );
                                      },
                                      errorBuilder: (ctx, err, stack) {
                                        debugPrint("Image load error: $err");
                                        return Container(
                                          height: 100.h,
                                          color: Colors.grey.shade200,
                                          alignment: Alignment.center,
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            color: Colors.grey.shade400,
                                            size: 36,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                SizedBox(height: 10.h),
                              ],

                              // 🆕 ADDED: PDF ho to card me PDF tile dikhao (icon + file name)
                              if (_isPdfFile(item.notesFile!)) ...[
                                GestureDetector(
                                  // 🆕 ADDED: tap karne par PDF app ke andar khulegi
                                  onTap: () {
                                    Get.to(() => NotePdfViewerScreen(
                                      url: AppUrl.testNotesFileUrl(
                                          item.notesFile!),
                                      title: item.notesFile!.split('/').last,
                                    ));
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 14.w, vertical: 16.h),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade50,
                                      borderRadius:
                                      BorderRadius.circular(10.r),
                                      border: Border.all(
                                          color: Colors.red.shade100),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.picture_as_pdf,
                                            size: 40.sp,
                                            color: Colors.red.shade400),
                                        SizedBox(width: 12.w),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.notesFile!
                                                    .split('/')
                                                    .last,
                                                softWrap: true,
                                                style: TextStyle(
                                                  fontSize: 13.sp,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.grey.shade800,
                                                ),
                                              ),
                                              SizedBox(height: 4.h),
                                              Text(
                                                "PDF attached • Tap to open",
                                                style: TextStyle(
                                                  fontSize: 12.sp,
                                                  color: Colors.red.shade400,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(Icons.open_in_new_rounded,
                                            size: 20.sp,
                                            color: Colors.red.shade300),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: 10.h),
                              ],

                              if (downloading)
                                Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                                  children: [
                                    LinearProgressIndicator(
                                      value: progress,
                                      backgroundColor: Colors.grey.shade200,
                                      color: axisMaroon,
                                      minHeight: 6,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      "Downloading ${(progress * 100).toStringAsFixed(0)}%",
                                      style: TextStyle(
                                          fontSize: 12.sp,
                                          color: axisMaroonShade700),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                )
                              else
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        final fileName = item.notesFile!;
                                        final fileUrl =
                                        AppUrl.testNotesFileUrl(fileName);

                                        _downloadAndShare(
                                          url: fileUrl,
                                          fileName: fileName,
                                          index: index,
                                          className: className,
                                          sectionName: sectionName,
                                          noteTitle: noteMessage,
                                          remarks: remarks,
                                          date: date,
                                        );
                                      },
                                      icon: const Icon(Icons.download,
                                          size: 18),
                                      label: const Text("Download & Share"),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: axisMaroonShade700,
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 14.w,
                                            vertical: 10.h),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(10.r),
                                        ),
                                        textStyle: TextStyle(fontSize: 13.sp),
                                      ),
                                    ),
                                  ],
                                ),
                            ] else ...[
                              SizedBox(height: 8.h),
                              Text(
                                "No file attached",
                                style: TextStyle(color: Colors.grey.shade500),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}