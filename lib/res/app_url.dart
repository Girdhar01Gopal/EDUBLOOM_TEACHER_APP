/*class AppUrl {
  static var base_url = "https://playschool.edubloom.in/";//https://playschool.edubloom.in/
  static var app_images_url =
      "https://playschool.edubloom.in/Upload/student/images/";
        static var stuimage =
      "https://playschool.edubloom.in/Upload/student/images/";
  static var icon_url =
      "https://scherplst.eduagentapp.com/api/FMSCoreApi/ViewAppIcon";
  static var profile_image_baseurl = "upload/StudentPhoto/";
  static var dashurl = "https://playschool.edubloom.in/Upload/LogoWithNamePic/Images";

  static var imageSecUrl = "/upload/Schoollogo/";
  static var loginUrl = "api/Login/Authenticate";
  static var homeworkUrl = "api/ParentApp/ViewHomeworkTop3/";
  static var homeworksearchUrl = "api/ParentApp/SearchDateHomeWork/";
  //static var homeworkDownloadUrl = "upload/HomeworkFile/";

  static var notesUrl = "api/ParentApp/ViewNotesTop3/";
  //static var notesDownloadUrl = "upload/notes/";
  static var syllabusUrl = "api/ParentApp/ViewSyllabusTop3/";
  //static var syllabusDownloadUrl = "upload/SyllabusFile/";

  static var classtypeviewnotificationUrl =
      "api/ParentApp/PViewNotiFicationStudentSearchTop3/";
  static var notificationclassviewDownloadUrl = "upload/Notificationimage/";

  static var studentypeviewnotificationUrl =
      "api/ParentApp/PViewNotiFicationAdmissionSearch/";
  static var searchstudentnotificationUrl =
      "api/ParentApp/PViewNotiFicationStudentSearch/";
  static var searchclassnotificationUrl =
      "api/ParentApp/PAViewDateClassNotification/";

  static var timetableUrl = "api/ParentApp/ViewTimetableTop3/";
  static var timtableviewDownloadUrl = "upload/TimeTable/";

  static var teacherUrl = "api/ParentApp/ViewTeacherByAssignSubject/";

  static var feesUrl = "api/ParentApp/ViewFees/";
  static var duefeesUrl = "api/FMSCoreApi/GetAlltermoutstandingamountStudent/";

  static var attendenceUrl = "api/ParentApp/ViewPerMonthAttandance/";
  static var attandenceSummary = "api/ParentApp/ViewSessionAttandance/";
  static var attandenceCalender = "api/ParentApp/ViewMonthAttandance/";

  static var photogalleryUrl = "api/ParentApp/ViewGallery/";
  static var viewPhotoGalleryAll = "api/ParentApp/ViewGalleryAll/";
  static var photogalleryDownloadUrl = "upload/UploadeImage/";

  static var videogalleryUrl = "api/ParentApp/ViewVideo/";
  static var holidayUrl = "api/ParentApp/ViewHoliday";

  static var timeTableByDateUrl = "api/ParentApp/SearchDateTimetable/";
  static var homeWorkByDateUrl = "api/ParentApp/SearchDateHomeWork/";
  static var syllabusByDateUrl = "api/ParentApp/SearchDateSyllabus/";
  static var notesByDateUrl = "api/ParentApp/SearchDateNotes/";

  static var viewenquiryUrl = "api/ParentApp/ViewEnquiry/";
  static var postenquiryUrl = "api/ParentApp/EnquiryPost";
  static var post_session = "api/MasterApp/PostSessionApp";
    static var postSection = "api/MasterApp/PostSectionApp";

  static var view_session = "api/MasterApp/ViewSessionApp/";
    static var view_section = "api/MasterApp/ViewSectionApp/";
  static var getSectionTeacher = "api/TeacherApp/GetSectionTeacher";

  static var view_subject = "api/MasterApp/ViewSubjectApp/";
  static var get_subject_teacher = "api/TeacherApp/GetSebjectTeacher";
  static var post_subject = "api/MasterApp/PostSubjectApp";
  static var post_class = "/api/MasterApp/PostClassApp";

  static var insertHomeworkApp = "api/CommumicationApp/InsertHomeworkApp";
  static var insertSyllabusApp = "api/CommumicationApp/InsertSyllabusApp";
  static const viewNoteApp = "api/CommumicationApp/ViewNoteApp/"; // note_controller.dart


  static var getSyllabusAsyncApp = "api/CommumicationApp/GetSyllabusAsyncApp";
  static const postProductApp = "api/ProductApp/PostProductApp";
  static const viewProductApp = "api/ProductApp/ViewProductApp/";
  static const productActiveandInactive = "api/ProductApp/ProductActiveandInactive";

  static var homeworkDownloadUrl = "Upload/Homework/";
  static var notesDownloadUrl = "Upload/Note/";
  static var syllabusDownloadUrl = "Upload/Syllabus/";
  static var notificationDownloadUrl = "Upload/Notification/";
  static var eventDownloadUrl = "Upload/Event/";

  static const _imageExtensions = [
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.bmp',
    '.webp',
  ];

  static bool isImageFile(String fileName) {
    final lower = fileName.toLowerCase();
    return _imageExtensions.any(lower.endsWith);
  }

  // e.g. Upload/Homework/Images/<file> or Upload/Homework/Pdf/<file>
  static String homeworkFileUrl(String fileName) {
    final folder = isImageFile(fileName) ? 'Images' : 'Pdf';
    return '$base_url$homeworkDownloadUrl$folder/$fileName';
  }

  // e.g. Upload/Note/images/<file> or Upload/Note/Pdf/<file>
  static String notesFileUrl(String fileName) {
    final folder = isImageFile(fileName) ? 'images' : 'Pdf';
    return '$base_url$notesDownloadUrl$folder/$fileName';
  }

  // e.g. Upload/Notification/Notification/<file>
  static String notificationFileUrl(String fileName) {
    return '$base_url${notificationDownloadUrl}Notification/$fileName';
  }

  // e.g. Upload/Event/Images/<file> or Upload/Event/Pdf/<file>
  static String eventFileUrl(String fileName) {
    final folder = isImageFile(fileName) ? 'Images' : 'Pdf';
    return '$base_url$eventDownloadUrl$folder/$fileName';
  }
}
*/



class AppUrl {
  static var base_url = "https://playschool.edubloom.in/";
  static var app_images_url =
      "https://playschool.edubloom.in/Upload/student/images/";
  static var stuimage =
      "https://playschool.edubloom.in/Upload/student/images/";
  static var icon_url =
      "https://scherplst.eduagentapp.com/api/FMSCoreApi/ViewAppIcon";
  static var profile_image_baseurl = "upload/StudentPhoto/";
  static var dashurl = "https://playschool.edubloom.in/Upload/LogoWithNamePic/Images";

  static var imageSecUrl = "/upload/Schoollogo/";
  static var loginUrl = "api/Login/Authenticate";
  static var homeworkUrl = "api/ParentApp/ViewHomeworkTop3/";
  static var homeworksearchUrl = "api/ParentApp/SearchDateHomeWork/";
  //static var homeworkDownloadUrl = "upload/HomeworkFile/";

  static var notesUrl = "api/ParentApp/ViewNotesTop3/";
  //static var notesDownloadUrl = "upload/notes/";
  static var syllabusUrl = "api/ParentApp/ViewSyllabusTop3/";
  //static var syllabusDownloadUrl = "upload/SyllabusFile/";

  static var classtypeviewnotificationUrl =
      "api/ParentApp/PViewNotiFicationStudentSearchTop3/";
  static var notificationclassviewDownloadUrl = "upload/Notificationimage/";

  static var studentypeviewnotificationUrl =
      "api/ParentApp/PViewNotiFicationAdmissionSearch/";
  static var searchstudentnotificationUrl =
      "api/ParentApp/PViewNotiFicationStudentSearch/";
  static var searchclassnotificationUrl =
      "api/ParentApp/PAViewDateClassNotification/";

  static var timetableUrl = "api/ParentApp/ViewTimetableTop3/";
  static var timtableviewDownloadUrl = "upload/TimeTable/";

  static var teacherUrl = "api/ParentApp/ViewTeacherByAssignSubject/";

  static var feesUrl = "api/ParentApp/ViewFees/";
  static var duefeesUrl = "api/FMSCoreApi/GetAlltermoutstandingamountStudent/";

  static var attendenceUrl = "api/ParentApp/ViewPerMonthAttandance/";
  static var attandenceSummary = "api/ParentApp/ViewSessionAttandance/";
  static var attandenceCalender = "api/ParentApp/ViewMonthAttandance/";

  static var photogalleryUrl = "api/ParentApp/ViewGallery/";
  static var viewPhotoGalleryAll = "api/ParentApp/ViewGalleryAll/";
  static var photogalleryDownloadUrl = "upload/UploadeImage/";

  static var videogalleryUrl = "api/ParentApp/ViewVideo/";
  static var holidayUrl = "api/ParentApp/ViewHoliday";

  static var timeTableByDateUrl = "api/ParentApp/SearchDateTimetable/";
  static var homeWorkByDateUrl = "api/ParentApp/SearchDateHomeWork/";
  static var syllabusByDateUrl = "api/ParentApp/SearchDateSyllabus/";
  static var notesByDateUrl = "api/ParentApp/SearchDateNotes/";

  static var viewenquiryUrl = "api/ParentApp/ViewEnquiry/";
  static var postenquiryUrl = "api/ParentApp/EnquiryPost";
  static var post_session = "api/MasterApp/PostSessionApp";
  static var postSection = "api/MasterApp/PostSectionApp";

  static var view_session = "api/MasterApp/ViewSessionApp/";
  static var view_section = "api/MasterApp/ViewSectionApp/";
  static var getSectionTeacher = "api/TeacherApp/GetSectionTeacher";

  static var view_subject = "api/MasterApp/ViewSubjectApp/";
  static var get_subject_teacher = "api/TeacherApp/GetSebjectTeacher";
  static var post_subject = "api/MasterApp/PostSubjectApp";
  static var post_class = "/api/MasterApp/PostClassApp";

  static var insertHomeworkApp = "api/CommumicationApp/InsertHomeworkApp";
  static var insertSyllabusApp = "api/CommumicationApp/InsertSyllabusApp";
  static const viewNoteApp = "api/CommumicationApp/ViewNoteApp/"; // note_controller.dart


  static var getSyllabusAsyncApp = "api/CommumicationApp/GetSyllabusAsyncApp";
  static const postProductApp = "api/ProductApp/PostProductApp";
  static const viewProductApp = "api/ProductApp/ViewProductApp/";
  static const productActiveandInactive = "api/ProductApp/ProductActiveandInactive";




  static var homeworkDownloadUrl = "Upload/Homework/";
  static var notesDownloadUrl = "Upload/Note/";
  static var syllabusDownloadUrl = "Upload/Syllabus/";
  static var notificationDownloadUrl = "Upload/Notification/";
  static var eventDownloadUrl = "Upload/Event/Images/";

  static const postLeadSourceType =
      "api/MasterApp/SourcetypePostApp"; // lead_source_type_controller.dart
  static const viewLeadSourceType =
      "api/MasterApp/ViewSourcetypeApp/"; // lead_source_type_controller.dart
  static const leadSourceTypeActiveandInactive =
      "api/MasterApp/SourcetypeActiveandInactive";

  static const postLeadFollowUp = "api/MasterApp/FollowUpPostApp";
  static const viewLeadFollowUp = "api/MasterApp/ViewFollowUpbyApp/";
  static const leadFollowUpActiveandInactive = "api/MasterApp/FollowUpActiveandInactive";

  static const postLeadStatus = "api/MasterApp/statusPostApp";
  static const viewLeadStatus = "api/MasterApp/ViewStatusApp/";
  static const leadStatusActiveandInactive = "api/MasterApp/StatusActiveandInactive";

  static const postAddLead = "api/MasterApp/AddLeadsApp";
  static const viewLeads = "api/MasterApp/ViewLeadsApp/";


  static var insertHomeworkAppTest = "api/CommumicationApp/InsertHomeworkApp";
  static var getHomeworkAsyncApp = "api/CommumicationApp/GetHomeworkAsyncApp";

  static var postNotificationAppTest = "api/CommumicationApp/PostNotificationApp";
  static var viewNotificationApp = "api/CommumicationApp/ViewNotificationApp/";

  static const addHoliday =
      "api/CalendarApp/AddHoliday"; // addholidaycalendercontroller.dart
  static const getHoliday =
      "api/CalendarApp/GetHoliday/";

  static const getAllFee =
      "api/ReportApp/Getallfee/";
  static const viewClass =
      "api/MasterApp/ViewClass/";

   //static var test_base_url = "https://playschooltest.edubloom.in/";

  static const _imageExtensions = [
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.bmp',
    '.webp',
    '.heic',
    '.heif',
    '.jfif',
  ];

  static bool isImageFile(String fileName) {
    final lower = fileName.toLowerCase();
    return _imageExtensions.any(lower.endsWith);
  }

  // HOME WORK KE LIYE HAI YE
  static String homeworkFileUrl(String fileName) {
    return '$base_url$homeworkDownloadUrl$fileName';
  }



  // NOTES KE LIYE HAI YE
  static String notesFileUrl(String fileName) {
    return '$base_url$notesDownloadUrl$fileName';
  }

  static String testNotesFileUrl(String fileName) {
    final folder = isImageFile(fileName) ? 'Images' : 'Pdf';
    return '$base_url$notesDownloadUrl$folder/$fileName';
  }

  static String testViewNoteApp(String schoolId, String session, String userId, String roleName) {
    return '$base_url${viewNoteApp}$schoolId'
        '?session=${Uri.encodeComponent(session)}'
        '&UserId=${Uri.encodeComponent(userId)}'
        '&RoleName=${Uri.encodeComponent(roleName)}';
  }



  // NOTIFICATION KE LIYE HAI YE
  static String notificationFileUrl(String fileName) {
    final name = fileName.trim();

    // Case 1: API ne full URL diya
    if (name.startsWith('http://') || name.startsWith('https://')) {
      return name;
    }

    // Case 2: API ne path diya (/Upload/Notification/Notification/xxx.png)
    if (name.contains('/')) {
      final path = name.startsWith('/') ? name.substring(1) : name;
      return '$base_url$path';
    }

    // Case 3: Sirf file name (purane records)
    return '$base_url${notificationDownloadUrl}Notification/$name';
  }


  // EVENTS KE LIYE HAI YE
  static String eventFileUrlTest(String fileName) {
    return '$base_url$eventDownloadUrl$fileName';
  }
}