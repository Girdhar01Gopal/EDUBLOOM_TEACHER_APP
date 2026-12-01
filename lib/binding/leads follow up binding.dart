import 'package:get/get.dart';
import '../controller/leads follow up controller.dart';

class LeadFollowUpBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LeadFollowUpController>(() => LeadFollowUpController());
  }
}