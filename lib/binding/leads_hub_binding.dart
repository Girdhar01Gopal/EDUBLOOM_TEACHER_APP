import 'package:get/get.dart';
import '../controller/leads_hub_controller.dart';

class LeadsHubBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LeadsHubController>(() => LeadsHubController());
  }
}