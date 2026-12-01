import 'package:get/get.dart';
import '../controller/leads status controller.dart';

class LeadStatusBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LeadStatusController>(() => LeadStatusController());
  }
}