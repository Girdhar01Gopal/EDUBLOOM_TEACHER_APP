import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controller/class_controller.dart';
import '../controller/home_page_controller.dart'; // ✅ accessibleChildNames
import '../infrastructures/utils/utils.dart';
import '../utils/app_snackbar.dart'; // ✅ AppSnackbar

// ✅ Access names (Master module ke children me match honge)
// NOTE: Backend me jo activityName ho wahi yahan daalna.
const String kClassActivity = 'Class';
const String kViewClassActivity = 'ViewClass';
const String kAddClassActivity = 'AddClass';

class ClassScreen extends GetView<ClassController> {
  const ClassScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ Access check
    final accessible = accessibleChildNames('Master');
    final bool hasSpecific = accessible.contains(kViewClassActivity) ||
        accessible.contains(kAddClassActivity);
    final bool hasGeneral = accessible.contains(kClassActivity);

    // Agar specific names nahi aaye lekin "Class" ka access hai -> dono dikhao
    final bool canView = hasSpecific
        ? accessible.contains(kViewClassActivity)
        : hasGeneral;
    final bool canAdd = hasSpecific
        ? accessible.contains(kAddClassActivity)
        : hasGeneral;

    // ✅ Order: View Classes pehle, Add Class baad me
    final List<Tab> tabs = [];
    final List<Widget> views = [];

    if (canView) {
      tabs.add(const Tab(icon: Icon(Icons.list), text: "View Classes"));
      views.add(const ViewClassTab());
    }
    if (canAdd) {
      tabs.add(const Tab(icon: Icon(Icons.add), text: "Add Class"));
      views.add(const AddClassTab());
    }

    // ✅ Koi access nahi
    if (tabs.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          backgroundColor: const Color(0xFF97144D),
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: const Text("🏫 Class Management", style: TextStyle(color: Colors.white)),
        ),
        body: const Center(child: Text('🚫 You do not have access')),
      );
    }

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          backgroundColor: const Color(0xFF97144D),
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
          title: const Text("🏫 Class Management", style: TextStyle(color: Colors.white)),
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: tabs,
          ),
        ),
        body: TabBarView(
          children: views,
        ),
      ),
    );
  }
}

class AddClassTab extends GetView<ClassController> {
  const AddClassTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(24.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('📘 Add New Class', style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 24.h),
          TextField(
            controller: controller.clas,
            decoration: InputDecoration(
              labelText: "Class Name",
              prefixIcon: const Icon(Icons.class_),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
            ),
          ),
          SizedBox(height: 32.h),
          Align(
            alignment: Alignment.centerRight,
            child: Obx(() => ElevatedButton(
              onPressed: controller.isPosting.value
                  ? null
                  : () {
                if (controller.clas.text.trim().isEmpty) {
                  AppSnackbar.error("Please enter class name", title: "Validation");
                  return;
                }
                controller.postClass(className: controller.clas.text.trim());
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFD3C72)),
              child: Text(controller.isPosting.value ? "Processing..." : "Submit",
                  style: const TextStyle(color: Colors.white)),
            )),
          ),
        ],
      ),
    );
  }
}

class ViewClassTab extends GetView<ClassController> {
  const ViewClassTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ADDED: search bar right below the app bar
        Padding(
          padding: EdgeInsets.fromLTRB(16.r, 12.r, 16.r, 0),
          child: TextField(
            onChanged: (value) => controller.searchQuery.value = value,
            decoration: InputDecoration(
              hintText: "Search class...",
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 12.r),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.fetchClasses,
            child: Obx(() {
              if (controller.isLoading.value) return const Center(child: CircularProgressIndicator());

              // FIX: Added null safety check and default empty list
              final classes = controller.filteredClassList.reversed.toList();

              if (classes.isEmpty) {
                return ListView(children: const [SizedBox(height: 200), Center(child: Text("📭 No classes available"))]);
              }

              return ListView.separated(
                padding: EdgeInsets.all(16.r),
                itemCount: classes.length,
                separatorBuilder: (_, __) => SizedBox(height: 12.h),
                itemBuilder: (context, index) {
                  final c = classes[index];
                  // FIX: Using robust trim with fallbacks
                  final className = c.className.trim().isEmpty ? "-" : c.className.trim();
                  final created = controller.formatDDMMYYYY(c.createDate);
                  final updated = controller.formatDDMMYYYY(c.updateDate);
                  final isActionOne = c.action.trim() == "1";

                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.r)),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: Colors.indigo, child: Icon(Icons.class_, color: Colors.white, size: 20.sp)),
                      title: Text(className, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp)),
                      subtitle: Text("Created: $created", style: TextStyle(fontSize: 12.sp)),
                      trailing: IconButton(
                        icon: Icon(Icons.edit, color: Colors.orange, size: 20.sp),
                        onPressed: () => controller.openEditClassDialog(context, c),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ),
      ],
    );
  }
}