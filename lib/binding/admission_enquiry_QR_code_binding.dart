import 'package:get/get.dart';

import '../controller/admission_enquiry_QR_code_controller.dart';

class AdmissionEnquiryQrBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdmissionEnquiryQrController>(
          () => AdmissionEnquiryQrController(),
    );
  }
}