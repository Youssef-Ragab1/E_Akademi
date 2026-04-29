import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// App Translations — English & Turkish
/// ═══════════════════════════════════════════════════════════════════════

class AppTranslations {
  final String locale;
  AppTranslations(this.locale);

  static AppTranslations of(BuildContext context) {
    return Localizations.of<AppTranslations>(context, AppTranslations) ??
        AppTranslations('en');
  }

  static const supportedLocales = [Locale('en'), Locale('tr')];

  String get(String key) => _translations[locale]?[key] ?? _translations['en']?[key] ?? key;

  // Parameterized translations
  String format(String key, Map<String, String> params) {
    var text = get(key);
    params.forEach((k, v) => text = text.replaceAll('{$k}', v));
    return text;
  }

  static final Map<String, Map<String, String>> _translations = {
    'en': _en,
    'tr': _tr,
  };

  // ═══════════════════════════════════════════════════════════════
  // ENGLISH
  // ═══════════════════════════════════════════════════════════════
  static const Map<String, String> _en = {
    // ── General ──
    'appName': 'E_Akademi',
    'logout': 'Logout',
    'aboutApp': 'About App',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'remove': 'Remove',
    'back': 'Back',
    'save': 'Save',
    'continue_': 'Continue',
    'tryAgain': 'Try Again',
    'loading': 'Loading...',
    'error': 'Error',
    'success': 'Success',
    'language': 'Language',
    'english': 'English',
    'turkish': 'Türkçe',

    // ── Auth ──
    'welcomeBack': 'Welcome Back',
    'signInToContinue': 'Your success starts here',
    'email': 'Email',
    'emailHint': 'example@karabuk.edu.tr',
    'studentEmailHint': 'e.g., StudentNo@ogrenci.karabuk.edu.tr',
    'doctorEmailHint': 'e.g., Name@karabuk.edu.tr',
    'password': 'Password',
    'signIn': 'Sign In',
    'signInFailed': 'Sign in failed. Please try again.',
    'noAccount': "Don't have an account?",
    'createAccount': 'Create Account',
    'haveAccount': 'Already have an account?',
    'createNewAccount': 'Create New Account',
    'chooseRoleAndComplete': 'Choose account type and complete details',
    'fullName': 'Full Name',
    'studentNameHint': 'John Doe',
    'doctorNameHint': 'Dr. John Doe',
    'studentId': 'Student ID',
    'studentIdHint': '20210001',
    'department': 'Department',
    'departmentHint': 'Computer Science',
    'student': 'Student',
    'doctor': 'Doctor',
    'registerFailed': 'Account creation failed',

    // ── Validation ──
    'enterEmail': 'Please enter your email',
    'enterValidEmail': 'Please enter a valid email',
    'enterPassword': 'Please enter your password',
    'passwordMinLength': 'Password must be at least 6 characters',
    'enterName': 'Please enter your name',
    'enterStudentId': 'Please enter your student ID',
    'enterDepartment': 'Please enter your department',
    'invalidUniversityEmail': 'Please enter your valid university ID/Name with the correct domain.',

    // ── Doctor Home ──
    'helloProfessor': 'Hello Professor,',
    'defaultDoctor': 'Professor',
    'courses': 'Courses',
    'totalStudents': 'Total Students',
    'todaySessions': "Today's Sessions",
    'noCoursesYet': 'No courses yet',
    'tapPlusToCreate': 'Tap + to create a new course',

    // ── Student Home ──
    'hello': 'Hello,',
    'defaultStudent': 'Student',
    'scanQr': 'Scan QR',
    'attendanceRate': 'Attendance Rate',
    'registerFaceFirst': 'Register Your Face First',
    'requiredForAttendance': 'Required for attendance',
    'noCoursesStudentYet': 'No courses yet',
    'doctorWillAdd': 'Your professor will add you to courses',

    // ── Create Course ──
    'newCourse': 'New Course',
    'enterCourseData': 'Enter new course details',
    'courseName': 'Course Name',
    'courseNameHint': 'e.g. Data Structures',
    'courseCode': 'Course Code',
    'courseCodeHint': 'e.g. CS201',
    'descriptionOptional': 'Description (optional)',
    'descriptionHint': 'Enter a brief description',
    'createCourse': 'Create Course',
    'courseCreated': 'Course created successfully',
    'courseCreateFailed': 'Failed to create course',
    'courseNameTooShort': 'Course name is too short',
    'enterCourseName': 'Please enter the course name',
    'enterCourseCode': 'Please enter the course code',
    'creatingCourse': 'Creating course...',

    // ── Course Detail ──
    'studentLabel': 'Student',
    'students': 'Students',
    'sessions': 'Sessions',
    'exportReport': 'Export Attendance Report',
    'deleteCourse': 'Delete Course',
    'deleteConfirm': 'Are you sure you want to delete "{name}"?\nThis action cannot be undone.',
    'removeStudent': 'Remove Student',
    'removeStudentConfirm': 'Do you want to remove student {id} from the course?',
    'noStudentsEnrolled': 'No students enrolled',
    'importFromCsv': 'Import students from CSV',
    'importCsvButton': 'Import Students from CSV',
    'noSessionsYet': 'No sessions yet',
    'startNewSession': 'Start a new attendance session',
    'startSession': 'Start Attendance Session',

    // ── QR Display ──
    'startingSession': 'Starting session...',
    'sessionStartFailed': 'Failed to start session',
    'live': 'LIVE',
    'studentsPresentOf': '{count} student(s) present out of {total}',
    'attendance': 'Attendance',
    'endSession': 'End Session',

    // ── Live Attendance ──
    'attendees': 'Attendees',
    'recordsPresent': '{records} records • {present} present out of {total}',
    'waitingForStudents': 'Waiting for students to check in',
    'studentsAppearHere': 'Each student will appear here after checking in',
    'face': 'Face',

    // ── QR Scanner ──
    'pleaseLoginFirst': 'Please log in first',
    'qrVerified': 'QR code verified successfully!',
    'qrVerifyError': 'Error verifying QR code',
    'qrExpired': 'QR code expired. Scan again.',
    'sessionEnded': 'Session has ended.',
    'sessionNotFound': 'Session not found.',
    'notEnrolled': 'Not enrolled in this course.',
    'alreadyRecorded': 'Already recorded attendance.',
    'invalidQr': 'Invalid QR code.',
    'incompleteQr': 'Incomplete QR data.',
    'cameraPermission': 'Please allow camera access in settings',
    'cameraFailed': 'Failed to open camera',
    'pointCameraToQr': 'Point the camera at the QR code displayed by the professor',
    'verifyingQr': 'Verifying QR code...',

    // ── Selfie Verification ──
    'initializingCamera': 'Initializing camera...',
    'pointCameraToFace': 'Point the camera at your face',
    'initFailed': 'Initialization failed: {error}',
    'noCameraAvailable': 'No camera available',
    'cameraOpenFailed': 'Failed to open camera. Check permissions.',
    'capturingPhoto': 'Capturing photo...',
    'uploadingPhoto': 'Uploading photo...',
    'uploadFailed': 'Failed to upload photo',
    'detectingFace': 'Detecting face...',
    'processingFace': 'Processing face...',
    'creatingEmbedding': 'Creating face embedding...',
    'comparingFace': 'Comparing face...',
    'noReferenceFound': 'No reference embeddings found. Register your face first.',
    'noFaceDetected': 'No face detected. Try again.',

    // ── Face Registration ──
    'faceRegistration': 'Face Registration',
    'registerFace': 'Register Face',
    'faceRegistered': 'Face registered successfully',
    'faceRegFailed': 'Face registration failed',
    'takePhoto': 'Take Photo',
    'retake': 'Retake',
    'photoCount': '{count} of {total} photos',
    'instructionTitle': 'Face Registration Instructions',
    'lookStraight': 'Look straight at the camera',
    'goodLighting': 'Ensure good lighting',
    'noAccessories': 'Remove glasses/hat if possible',
    'skipRegistration': 'Skip for now',

    // ── Multi-Photo Registration ──
    'multiPhotoSubtitle': 'Take {count} photos from different angles',
    'lookStraightPrompt': 'Look straight at the camera',
    'turnLeftPrompt': 'Slightly turn your head left',
    'turnRightPrompt': 'Slightly turn your head right',
    'lookUpPrompt': 'Tilt your head slightly up',
    'lookDownPrompt': 'Tilt your head slightly down',
    'smilePrompt': 'Smile naturally',
    'neutralPrompt': 'Keep a neutral expression',
    'photoProgress': '{current} / {total}',
    'validatingPhotos': 'Validating photos...',
    'photosAccepted': '{count} photos accepted',
    'photosRejected': '{count} photos rejected',
    'noFaceInPhoto': 'No face detected',
    'differentPerson': 'Different person detected',
    'multipleFaces': 'Multiple faces detected',
    'notEnoughPhotos': 'At least {min} valid photos required',
    'retakeRejected': 'Retake rejected photos',
    'registrationComplete': 'Registration complete!',
    'startCapture': 'Start Capture',
    'savingFaceData': 'Saving face data...',
    'completeRegistration': 'Complete Registration',

    // ── Attendance History ──
    'attendanceHistory': 'Attendance History',
    'sessionDetails': 'Session Details',
    'totalSessions': 'Total Sessions',
    'present': 'Present',
    'absent': 'Absent',
    'noSessionsRecorded': 'No sessions yet',
    'attendanceWillAppear': 'Attendance records will appear here',

    // ── Import CSV ──
    'importStudents': 'Import Students',
    'selectCsvFile': 'Select CSV File',
    'selectAnotherFile': 'Select Another File',
    'importing': 'Importing...',
    'importSuccess': '{count} students imported successfully',
    'importFailed': 'Failed to import students',
    'filePickFailed': 'Failed to select file: {error}',
    'csvFileFormat': 'CSV File Format',
    'csvFormatDescription': 'The file should contain student IDs in the first column:',
    'csvExampleData': 'student_id, name\n20210001, John Doe\n20210002, Jane Smith',
    'foundStudents': 'Found {count} students',
    'importStudentsCount': 'Import {count} Students',
    'dataPreview': 'Data Preview',
    'universityId': 'University ID',
    'name': 'Name',
    'andMoreStudents': 'and {count} more students...',
    'csvEmpty': 'CSV file is empty',
    'noStudentDataFound': 'No student data found in the file',

    // ── Export Report ──
    'exportingReport': 'Exporting report...',
    'reportExported': 'Report exported successfully',
    'shareReport': 'Share Report',

    // ── Provider Errors ──
    'emailInUse': 'This email is already registered',
    'invalidEmail': 'The email address is not valid',
    'operationNotAllowed': 'This operation is not allowed',
    'weakPassword': 'Password is too weak',
    'userDisabled': 'This account has been disabled',
    'userNotFound': 'No account found with this email',
    'wrongPassword': 'Incorrect password. Please try again.',
    'invalidCredential': 'Incorrect email or password. Please check your credentials and try again.',
    'tooManyRequests': 'Too many attempts. Please try again later.',
    'networkError': 'Network error. Please check your internet connection.',
    'unknownError': 'An unexpected error occurred. Please try again.',
    'accountCreationFailed': 'Failed to create account. Please try again.',
    'userDataNotFound': 'User data not found. Please contact support.',
    'studentIdRequired': 'Student ID is required for student registration',
    'departmentRequired': 'Department is required for doctor registration',
    'sessionExpired': 'Session expired',
    'qrDataMissing': 'QR data is incomplete',
    'qrInvalid': 'QR code is invalid',
    'notEnrolledInCourse': 'You are not enrolled in this course',
    'attendanceAlreadyRecorded': 'Attendance already recorded',
    'sessionNotActive': 'Session is not active',

    // ── Provider Errors ──
    'loadAttendanceFailed': 'Failed to load attendance data',
    'loadCourseDataFailed': 'Failed to load course data',
    'createAttendanceFailed': 'Failed to create attendance record',
    'updateAttendanceFailed': 'Failed to update attendance record',
    'exportReportFailed': 'Failed to export report',
    'exportSummaryFailed': 'Failed to export summary',
    'attendanceReport': 'Attendance Report',
    'shareFileFailed': 'Failed to share file',
    'loadCoursesFailed': 'Failed to load courses',
    'deleteCourseFailed': 'Failed to delete course',
    'noValidStudentIds': 'No valid student IDs found',
    'addStudentsFailed': 'Failed to add students',
    'removeStudentFailed': 'Failed to remove student',
    'endSessionFailed': 'Failed to end session',
    'inProgress': 'In Progress',

    // ── QR Service ──
    'courseNotFound': 'Course not found',
    'verificationError': 'Verification error',
    'verificationSuccess': 'Verified successfully',

    // ── Face Recognition ──
    'faceDetectionError': 'Face detection error',
    'lookStraightRight': 'Face the camera (don\'t turn right)',
    'lookStraightLeft': 'Face the camera (don\'t turn left)',
    'keepHeadStraight': 'Keep your head straight (don\'t tilt)',
    'moveCameraCloser': 'Move a little closer to the camera',
    'facePositionGood': 'Face position is excellent ✓',

    // ── Export Report Screen ──
    'detailedReport': 'Detailed Report',
    'attendanceSummaryReport': 'Attendance Summary',
    'exportFailed': 'Export failed',
    'reportCreatedSuccess': 'Report created successfully',
    'shareFile': 'Share File',
    'done': 'Done',
    'loadingReport': 'Loading report...',
    'retryButton': 'Retry',
    'noAttendanceData': 'No attendance data yet',
    'attendanceTable': 'Attendance Table',
    'statistics': 'Statistics',
    'lectures': 'Lectures',
    'attendanceAverage': 'Attendance Rate',
    'highestAttendance': 'Highest Attendance',
    'lowestAttendance': 'Lowest Attendance',
    'idNumber': 'ID',
    'nameColumn': 'Name',
    'presentColumn': 'Present',
    'rateColumn': 'Rate',
    'sortByName': 'Name',
    'sortById': 'University ID',
    'sortByAttendance': 'Attendance Rate',
    'summary': 'Summary',
    'exportingCsv': 'Exporting...',
    'exportCsv': 'Export CSV',
    'studentCount': 'student(s)',
  };

  // ═══════════════════════════════════════════════════════════════
  // TURKISH
  // ═══════════════════════════════════════════════════════════════
  static const Map<String, String> _tr = {
    // ── Genel ──
    'appName': 'E_Akademi',
    'logout': 'Çıkış Yap',
    'aboutApp': 'Uygulama Hakkında',
    'cancel': 'İptal',
    'delete': 'Sil',
    'remove': 'Kaldır',
    'back': 'Geri',
    'save': 'Kaydet',
    'continue_': 'Devam Et',
    'tryAgain': 'Tekrar Dene',
    'loading': 'Yükleniyor...',
    'error': 'Hata',
    'success': 'Başarılı',
    'language': 'Dil',
    'english': 'English',
    'turkish': 'Türkçe',

    // ── Giriş ──
    'welcomeBack': 'Tekrar Hoşgeldiniz',
    'signInToContinue': 'Başarın burada başlıyor',
    'email': 'E-posta',
    'emailHint': 'ornek@karabuk.edu.tr',
    'studentEmailHint': 'Örn: OgrenciNo@ogrenci.karabuk.edu.tr',
    'doctorEmailHint': 'Örn: Name@karabuk.edu.tr',
    'password': 'Şifre',
    'signIn': 'Giriş Yap',
    'signInFailed': 'Giriş başarısız. Lütfen tekrar deneyin.',
    'noAccount': 'Hesabınız yok mu?',
    'createAccount': 'Hesap Oluştur',
    'haveAccount': 'Zaten hesabınız var mı?',
    'createNewAccount': 'Yeni Hesap Oluştur',
    'chooseRoleAndComplete': 'Hesap türünü seçin ve bilgileri tamamlayın',
    'fullName': 'Ad Soyad',
    'studentNameHint': 'Ahmet Yılmaz',
    'doctorNameHint': 'Dr. Mehmet Öz',
    'studentId': 'Öğrenci Numarası',
    'studentIdHint': '20210001',
    'department': 'Bölüm',
    'departmentHint': 'Bilgisayar Mühendisliği',
    'student': 'Öğrenci',
    'doctor': 'Öğretim Üyesi',
    'registerFailed': 'Hesap oluşturulamadı',

    // ── Doğrulama ──
    'enterEmail': 'Lütfen e-posta adresinizi girin',
    'enterValidEmail': 'Lütfen geçerli bir e-posta adresi girin',
    'enterPassword': 'Lütfen şifrenizi girin',
    'passwordMinLength': 'Şifre en az 6 karakter olmalıdır',
    'enterName': 'Lütfen adınızı girin',
    'enterStudentId': 'Lütfen öğrenci numaranızı girin',
    'enterDepartment': 'Lütfen bölümünüzü girin',
    'invalidUniversityEmail': 'Lütfen geçerli üniversite numaranızı/isminizi ve doğru uzantıyı giriniz.',

    // ── Öğretim Üyesi Ana Sayfa ──
    'helloProfessor': 'Merhaba Hocam,',
    'defaultDoctor': 'Hoca',
    'courses': 'Dersler',
    'totalStudents': 'Toplam Öğrenci',
    'todaySessions': 'Bugünkü Oturumlar',
    'noCoursesYet': 'Henüz ders yok',
    'tapPlusToCreate': 'Yeni ders oluşturmak için + basın',

    // ── Öğrenci Ana Sayfa ──
    'hello': 'Merhaba,',
    'defaultStudent': 'Öğrenci',
    'scanQr': 'QR Tara',
    'attendanceRate': 'Devam Oranı',
    'registerFaceFirst': 'Önce Yüzünüzü Kaydedin',
    'requiredForAttendance': 'Devam için gereklidir',
    'noCoursesStudentYet': 'Henüz ders yok',
    'doctorWillAdd': 'Hocanız sizi derslere ekleyecektir',

    // ── Ders Oluştur ──
    'newCourse': 'Yeni Ders',
    'enterCourseData': 'Yeni ders bilgilerini girin',
    'courseName': 'Ders Adı',
    'courseNameHint': 'örn. Veri Yapıları',
    'courseCode': 'Ders Kodu',
    'courseCodeHint': 'örn. CS201',
    'descriptionOptional': 'Açıklama (isteğe bağlı)',
    'descriptionHint': 'Kısa bir açıklama girin',
    'createCourse': 'Ders Oluştur',
    'courseCreated': 'Ders başarıyla oluşturuldu',
    'courseCreateFailed': 'Ders oluşturulamadı',
    'courseNameTooShort': 'Ders adı çok kısa',
    'enterCourseName': 'Lütfen ders adını girin',
    'enterCourseCode': 'Lütfen ders kodunu girin',
    'creatingCourse': 'Ders oluşturuluyor...',

    // ── Ders Detay ──
    'studentLabel': 'Öğrenci',
    'students': 'Öğrenciler',
    'sessions': 'Oturumlar',
    'exportReport': 'Devam Raporunu Dışa Aktar',
    'deleteCourse': 'Dersi Sil',
    'deleteConfirm': '"{name}" dersini silmek istediğinize emin misiniz?\nBu işlem geri alınamaz.',
    'removeStudent': 'Öğrenciyi Kaldır',
    'removeStudentConfirm': '{id} numaralı öğrenciyi dersten kaldırmak istiyor musunuz?',
    'noStudentsEnrolled': 'Kayıtlı öğrenci yok',
    'importFromCsv': 'CSV dosyasından öğrenci içe aktarın',
    'importCsvButton': 'CSV\'den Öğrenci İçe Aktar',
    'noSessionsYet': 'Henüz oturum yok',
    'startNewSession': 'Yeni bir yoklama oturumu başlatın',
    'startSession': 'Yoklama Oturumu Başlat',

    // ── QR Gösterim ──
    'startingSession': 'Oturum başlatılıyor...',
    'sessionStartFailed': 'Oturum başlatılamadı',
    'live': 'CANLI',
    'studentsPresentOf': '{total} öğrenciden {count} kişi mevcut',
    'attendance': 'Yoklama',
    'endSession': 'Oturumu Bitir',

    // ── Canlı Yoklama ──
    'attendees': 'Katılımcılar',
    'recordsPresent': '{records} kayıt • {total} kişiden {present} mevcut',
    'waitingForStudents': 'Öğrencilerin kaydı bekleniyor',
    'studentsAppearHere': 'Her öğrenci kaydolduktan sonra burada görünecek',
    'face': 'Yüz',

    // ── QR Tarayıcı ──
    'pleaseLoginFirst': 'Lütfen önce giriş yapın',
    'qrVerified': 'QR kodu başarıyla doğrulandı!',
    'qrVerifyError': 'QR kodu doğrulanırken hata oluştu',
    'qrExpired': 'QR kodunun süresi doldu. Tekrar tarayın.',
    'sessionEnded': 'Oturum sona erdi.',
    'sessionNotFound': 'Oturum bulunamadı.',
    'notEnrolled': 'Bu derse kayıtlı değilsiniz.',
    'alreadyRecorded': 'Yoklama zaten alındı.',
    'invalidQr': 'Geçersiz QR kodu.',
    'incompleteQr': 'Eksik QR verisi.',
    'cameraPermission': 'Lütfen ayarlardan kamera erişimine izin verin',
    'cameraFailed': 'Kamera açılamadı',
    'pointCameraToQr': 'Kamerayı hocanın gösterdiği QR koduna yönlendirin',
    'verifyingQr': 'QR kodu doğrulanıyor...',

    // ── Selfie Doğrulama ──
    'initializingCamera': 'Kamera başlatılıyor...',
    'pointCameraToFace': 'Kamerayı yüzünüze yönlendirin',
    'initFailed': 'Başlatma başarısız: {error}',
    'noCameraAvailable': 'Kullanılabilir kamera yok',
    'cameraOpenFailed': 'Kamera açılamadı. İzinleri kontrol edin.',
    'capturingPhoto': 'Fotoğraf çekiliyor...',
    'uploadingPhoto': 'Fotoğraf yükleniyor...',
    'uploadFailed': 'Fotoğraf yüklenemedi',
    'detectingFace': 'Yüz algılanıyor...',
    'processingFace': 'Yüz işleniyor...',
    'creatingEmbedding': 'Yüz imzası oluşturuluyor...',
    'comparingFace': 'Yüz karşılaştırılıyor...',
    'noReferenceFound': 'Referans yüz bulunamadı. Önce yüzünüzü kaydedin.',
    'noFaceDetected': 'Yüz algılanamadı. Tekrar deneyin.',

    // ── Yüz Kaydı ──
    'faceRegistration': 'Yüz Kaydı',
    'registerFace': 'Yüz Kaydet',
    'faceRegistered': 'Yüz başarıyla kaydedildi',
    'faceRegFailed': 'Yüz kaydı başarısız',
    'takePhoto': 'Fotoğraf Çek',
    'retake': 'Yeniden Çek',
    'photoCount': '{total} fotoğraftan {count}. fotoğraf',
    'instructionTitle': 'Yüz Kayıt Talimatları',
    'lookStraight': 'Kameraya doğrudan bakın',
    'goodLighting': 'İyi aydınlatma sağlayın',
    'noAccessories': 'Mümkünse gözlük/şapka çıkarın',
    'skipRegistration': 'Şimdilik atla',

    // ── Çoklu Fotoğraf Kaydı ──
    'multiPhotoSubtitle': 'Farklı açılardan {count} fotoğraf çekin',
    'lookStraightPrompt': 'Kameraya düz bakın',
    'turnLeftPrompt': 'Başınızı hafifçe sola çevirin',
    'turnRightPrompt': 'Başınızı hafifçe sağa çevirin',
    'lookUpPrompt': 'Başınızı hafifçe yukarı kaldırın',
    'lookDownPrompt': 'Başınızı hafifçe aşağı eğin',
    'smilePrompt': 'Doğal bir şekilde gülümseyin',
    'neutralPrompt': 'Nötr bir ifade yapın',
    'photoProgress': '{current} / {total}',
    'validatingPhotos': 'Fotoğraflar doğrulanıyor...',
    'photosAccepted': '{count} fotoğraf kabul edildi',
    'photosRejected': '{count} fotoğraf reddedildi',
    'noFaceInPhoto': 'Yüz algılanmadı',
    'differentPerson': 'Farklı kişi algılandı',
    'multipleFaces': 'Birden fazla yüz algılandı',
    'notEnoughPhotos': 'En az {min} geçerli fotoğraf gereklidir',
    'retakeRejected': 'Reddedilen fotoğrafları tekrar çekin',
    'registrationComplete': 'Kayıt tamamlandı!',
    'startCapture': 'Çekimi Başlat',
    'savingFaceData': 'Yüz verileri kaydediliyor...',
    'completeRegistration': 'Kaydı Tamamla',

    // ── Yoklama Geçmişi ──
    'attendanceHistory': 'Yoklama Geçmişi',
    'sessionDetails': 'Oturum Detayları',
    'totalSessions': 'Toplam Oturum',
    'present': 'Mevcut',
    'absent': 'Yok',
    'noSessionsRecorded': 'Henüz oturum yok',
    'attendanceWillAppear': 'Yoklama kayıtları burada görünecek',

    // ── CSV İçe Aktar ──
    'importStudents': 'Öğrenci İçe Aktar',
    'selectCsvFile': 'CSV Dosyası Seç',
    'selectAnotherFile': 'Başka Dosya Seç',
    'importing': 'İçe aktarılıyor...',
    'importSuccess': '{count} öğrenci başarıyla içe aktarıldı',
    'importFailed': 'Öğrenci içe aktarılamadı',
    'filePickFailed': 'Dosya seçilemedi: {error}',
    'csvFileFormat': 'CSV Dosya Formatı',
    'csvFormatDescription': 'Dosya, ilk sütunda öğrenci numaralarını içermelidir:',
    'csvExampleData': 'student_id, name\n20210001, Ahmet Yılmaz\n20210002, Ayşe Demir',
    'foundStudents': '{count} öğrenci bulundu',
    'importStudentsCount': '{count} Öğrenci İçe Aktar',
    'dataPreview': 'Veri Önizleme',
    'universityId': 'Öğrenci Numarası',
    'name': 'Ad',
    'andMoreStudents': 've {count} öğrenci daha...',
    'csvEmpty': 'CSV dosyası boş',
    'noStudentDataFound': 'Dosyada öğrenci verisi bulunamadı',

    // ── Rapor Dışa Aktar ──
    'exportingReport': 'Rapor dışa aktarılıyor...',
    'reportExported': 'Rapor başarıyla dışa aktarıldı',
    'shareReport': 'Raporu Paylaş',

    // ── Provider Hataları ──
    'emailInUse': 'Bu e-posta zaten kayıtlı',
    'invalidEmail': 'E-posta adresi geçerli değil',
    'operationNotAllowed': 'Bu işleme izin verilmiyor',
    'weakPassword': 'Şifre çok zayıf',
    'userDisabled': 'Bu hesap devre dışı bırakılmış',
    'userNotFound': 'Bu e-posta ile kayıtlı hesap bulunamadı',
    'wrongPassword': 'Yanlış şifre. Lütfen tekrar deneyin.',
    'invalidCredential': 'E-posta veya şifre hatalı. Lütfen bilgilerinizi kontrol edip tekrar deneyin.',
    'tooManyRequests': 'Çok fazla deneme yapıldı. Lütfen daha sonra tekrar deneyin.',
    'networkError': 'Ağ hatası. Lütfen internet bağlantınızı kontrol edin.',
    'unknownError': 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
    'accountCreationFailed': 'Hesap oluşturulamadı. Lütfen tekrar deneyin.',
    'userDataNotFound': 'Kullanıcı verileri bulunamadı. Lütfen destek ile iletişime geçin.',
    'studentIdRequired': 'Öğrenci kaydı için öğrenci numarası gereklidir',
    'departmentRequired': 'Öğretim üyesi kaydı için bölüm gereklidir',
    'sessionExpired': 'Oturum süresi doldu',
    'qrDataMissing': 'QR verisi eksik',
    'qrInvalid': 'QR kodu geçersiz',
    'notEnrolledInCourse': 'Bu derse kayıtlı değilsiniz',
    'attendanceAlreadyRecorded': 'Yoklama zaten alınmış',
    'sessionNotActive': 'Oturum aktif değil',

    // ── Provider Hataları ──
    'loadAttendanceFailed': 'Yoklama verileri yüklenemedi',
    'loadCourseDataFailed': 'Ders verileri yüklenemedi',
    'createAttendanceFailed': 'Yoklama kaydı oluşturulamadı',
    'updateAttendanceFailed': 'Yoklama kaydı güncellenemedi',
    'exportReportFailed': 'Rapor dışa aktarılamadı',
    'exportSummaryFailed': 'Özet dışa aktarılamadı',
    'attendanceReport': 'Yoklama Raporu',
    'shareFileFailed': 'Dosya paylaşılamadı',
    'loadCoursesFailed': 'Dersler yüklenemedi',
    'deleteCourseFailed': 'Ders silinemedi',
    'noValidStudentIds': 'Geçerli öğrenci numarası bulunamadı',
    'addStudentsFailed': 'Öğrenciler eklenemedi',
    'removeStudentFailed': 'Öğrenci kaldırılamadı',
    'endSessionFailed': 'Oturum sonlandırılamadı',
    'inProgress': 'Devam Ediyor',

    // ── QR Hizmeti ──
    'courseNotFound': 'Ders bulunamadı',
    'verificationError': 'Doğrulama hatası',
    'verificationSuccess': 'Doğrulama başarılı',

    // ── Yüz Tanıma ──
    'faceDetectionError': 'Yüz algılama hatası',
    'lookStraightRight': 'Kameraya bakın (sağa dönmeyin)',
    'lookStraightLeft': 'Kameraya bakın (sola dönmeyin)',
    'keepHeadStraight': 'Başınızı düz tutun (eğmeyin)',
    'moveCameraCloser': 'Kameraya biraz yaklaşın',
    'facePositionGood': 'Yüz pozisyonu mükemmel ✓',

    // ── Rapor Dışa Aktarma Ekranı ──
    'detailedReport': 'Detaylı Rapor',
    'attendanceSummaryReport': 'Yoklama Özeti',
    'exportFailed': 'Dışa aktarma başarısız',
    'reportCreatedSuccess': 'Rapor başarıyla oluşturuldu',
    'shareFile': 'Dosyayı Paylaş',
    'done': 'Tamam',
    'loadingReport': 'Rapor yükleniyor...',
    'retryButton': 'Tekrar Dene',
    'noAttendanceData': 'Henüz yoklama verisi yok',
    'attendanceTable': 'Yoklama Tablosu',
    'statistics': 'İstatistikler',
    'lectures': 'Dersler',
    'attendanceAverage': 'Yoklama Oranı',
    'highestAttendance': 'En Yüksek Yoklama',
    'lowestAttendance': 'En Düşük Yoklama',
    'idNumber': 'Numara',
    'nameColumn': 'Ad',
    'presentColumn': 'Mevcut',
    'rateColumn': 'Oran',
    'sortByName': 'Ad',
    'sortById': 'Öğrenci Numarası',
    'sortByAttendance': 'Yoklama Oranı',
    'summary': 'Özet',
    'exportingCsv': 'Dışa aktarılıyor...',
    'exportCsv': 'CSV Dışa Aktar',
    'studentCount': 'öğrenci',
  };
}

/// Delegate for the localization system
class AppTranslationsDelegate extends LocalizationsDelegate<AppTranslations> {
  final String locale;
  const AppTranslationsDelegate(this.locale);

  @override
  bool isSupported(Locale locale) => ['en', 'tr'].contains(locale.languageCode);

  @override
  Future<AppTranslations> load(Locale locale) async {
    return AppTranslations(this.locale);
  }

  @override
  bool shouldReload(AppTranslationsDelegate old) => old.locale != locale;
}
