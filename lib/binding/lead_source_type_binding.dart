import 'package:get/get.dart';

import '../controller/lead source type controller.dart';

class LeadSourceTypeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LeadSourceTypeController>(() => LeadSourceTypeController());
  }
}