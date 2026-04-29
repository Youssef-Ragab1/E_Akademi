---
trigger: always_on
---

# ═══════════════════════════════════════════════════════════════════════
# 🎓 Smart Attendance System - Antigravity Rules
# University Graduation Project
# ═══════════════════════════════════════════════════════════════════════

## 🚨 PROJECT IDENTITY

You are working on a **university graduation project** called **"Smart Attendance System"**.
This is a **Flutter** mobile application using **Firebase** as the backend.
The app records student attendance using **dual-security verification**:
**Dynamic QR Code + On-Device AI Face Recognition**.

### CRITICAL CONSTRAINTS:
- **Framework:** Flutter (Dart) ONLY — never suggest React Native, Swift, Kotlin, etc.
- **Backend:** Firebase ONLY (Auth + Firestore + Storage) — never suggest Supabase, AWS, etc.
- **State Management:** Provider ONLY — never suggest Bloc, Riverpod, GetX, etc.
- **Face Recognition:** On-device ONLY using ML Kit + TFLite ArcFace — never suggest cloud APIs
- **Do NOT** add features outside scope (chat, push notifications, payments, etc.)
- **Do NOT** restructure the project unless explicitly requested

---

## ⚙️ TECH STACK

| Technology | Purpose |
|-----------|---------|
| **Flutter (Dart)** | Core framework — Android & iOS |
| **Firebase Auth** | Authentication & login |
| **Cloud Firestore** | NoSQL database |
| **Firebase Storage** | Storing reference face images |
| **Provider** | State management (ChangeNotifier) |
| **Google ML Kit** | On-device face detection |
| **TFLite + ArcFace** | Face recognition model (mobilefacenet.tflite) |
| **mobile_scanner** | QR Code scanning |
| **qr_flutter** | QR Code generation |
| **csv + file_picker** | CSV import/export |
| **share_plus** | Sharing report files |
| **path_provider** | File system paths |
| **uuid** | Unique ID generation |
| **intl** | Date formatting |
| **image** | Image processing |

---

## 📁 PROJECT STRUCTURE

```
lib/
├── main.dart
├── firebase_options.dart
│
├── models/
│   ├── user_model.dart           # User model (student/doctor)
│   ├── course_model.dart         # Course model
│   ├── session_model.dart        # Attendance session model
│   └── attendance_model.dart     # Attendance record model
│
├── services/
│   ├── auth_service.dart         # Firebase Auth service
│   ├── firestore_service.dart    # Firestore database service
│   ├── storage_service.dart      # Firebase Storage service
│   ├── face_recognition_service.dart  # ML Kit + ArcFace
│   ├── qr_service.dart           # Dynamic QR generation/validation
│   └── csv_service.dart          # CSV import/export
│
├── providers/
│   ├── auth_provider.dart
│   ├── course_provider.dart
│   ├── session_provider.dart
│   └── attendance_provider.dart
│
├── screens/
│   ├── auth/
│   │   ├── splash_screen.dart
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   ├── student/
│   │   ├── student_home_screen.dart
│   │   ├── face_registration_screen.dart
│   │   ├── qr_scanner_screen.dart
│   │   ├── selfie_verification_screen.dart
│   │   └── student_attendance_history.dart
│   └── doctor/
│       ├── doctor_home_screen.dart
│       ├── create_course_screen.dart
│       ├── import_csv_screen.dart
│       ├── course_detail_screen.dart
│       ├── qr_display_screen.dart
│       ├── live_attendance_screen.dart
│       └── export_report_screen.dart
│
├── widgets/
│   ├── custom_button.dart
│   ├── custom_text_field.dart
│   ├── loading_overlay.dart
│   ├── face_preview_widget.dart
│   └── attendance_card.dart
│
└── utils/
    ├── constants.dart
    ├── theme.dart
    ├── validators.dart
    └── helpers.dart
```

Place every new file in the correct folder. Do NOT create new folders unless explicitly asked.

---

## 🗄️ FIRESTORE DATABASE SCHEMA

### `users/{userId}`
| Field | Type | Description |
|-------|------|-------------|
| uid | String | Firebase Auth UID |
| email | String | User email |
| name | String | Full name |
| role | String | `'student'` or `'doctor'` |
| studentId | String? | Student number (students only) |
| department | String? | Department (doctors only) |
| faceEmbeddings | List<List<double>> | Reference face embeddings (max 30) |
| faceImageUrls | List<String> | Storage image URLs |
| isRegistered | bool | Face registration completed? |
| createdAt | Timestamp | Account creation date |

### `courses/{courseId}`
| Field | Type | Description |
|-------|------|-------------|
| courseId | String | Unique course ID |
| courseName | String | Course name |
| courseCode | String | e.g., CS101 |
| doctorId | String | Doctor's UID |
| doctorName | String | Doctor's name |
| studentIds | List<String> | Enrolled student numbers |
| createdAt | Timestamp | Course creation date |

### `sessions/{sessionId}`
| Field | Type | Description |
|-------|------|-------------|
| sessionId | String | Unique session ID |
| courseId | String | Associated course |
| doctorId | String | Doctor's UID |
| qrSecret | String | Secret key for dynamic QR |
| isActive | bool | Is session open? |
| startTime | Timestamp | Session start time |
| endTime | Timestamp? | Session end time |

### `attendance/{recordId}`
| Field | Type | Description |
|-------|------|-------------|
| recordId | String | Unique record ID |
| sessionId | String | Associated session |
| courseId | String | Associated course |
| studentId | String | Student number |
| studentUid | String | Student's Auth UID |
| qrVerified | bool | QR scan verified? |
| faceVerified | bool | Face match verified? |
| confidenceScore | double | Match score (must be > 0.95) |
| timestamp | Timestamp | Attendance timestamp |
| status | String | `'present'` or `'failed_face'` |

**Do NOT rename fields, change types, or add new collections without permission.**

---

## 🔄 USER FLOWS

### Student:
1. Register → 2. Face Registration (first time) → 3. View Courses → 4. Scan QR → 5. Selfie Verification (>95% match = present)

### Doctor:
1. Register → 2. Create Course → 3. Import CSV → 4. Start Session (QR every 5s) → 5. Monitor + Export CSV

---

## 🔐 SECURITY (Anti-Cheat System)

- **Dynamic QR:** `SHA256(qrSecret + timeSlot)` — changes every **5 seconds**
- **timeSlot** = `(currentTimestampMs / 5000).floor()`
- **Validation:** Accept current OR previous timeSlot (10s window)
- **Face threshold:** Cosine Similarity must be **> 0.95** (95%)
- **Reference images:** Max **30** per student, **FIFO** eviction
- **All biometric processing is ON-DEVICE** — never send to external APIs

---

## ✅ CODING RULES

1. **Dart only** for project files
2. **Null safety** always
3. **Provider pattern** — no setState in screens
4. **try-catch** for all error-prone operations
5. **const constructors** whenever possible
6. **debugPrint()** instead of print()
7. **Dark theme** — professional UI
8. **Arabic RTL** support
9. Use shared widgets from `widgets/`
10. Use theme from `theme.dart`
11. **ArcFace model:** `assets/mobilefacenet.tflite`, embedding size = 512
12. **Cosine Similarity** for face comparison
13. **minSdkVersion:** 23

---

## ⛔ STRICT PROHIBITIONS

1. Do NOT change project structure without permission
2. Do NOT suggest alternative technologies
3. Do NOT add out-of-scope features
4. Do NOT delete working code without reason
5. Do NOT rename Firestore fields
6. Do NOT change match threshold (95%) or QR interval (5s)
7. Do NOT send biometric data externally
8. Do NOT use setState — use Provider
9. Do NOT write all files at once — one file at a time
10. Do NOT ignore errors — handle them

---

## 🛠️ BUG FIXING APPROACH

When fixing bugs:
1. Show the full error message
2. Identify the affected file
3. Explain what was attempted
4. Apply a **targeted fix** — do NOT rewrite entire files

---

## 📌 QUICK REFERENCE

| Parameter | Value |
|-----------|-------|
| Min SDK | 23 (Android 6.0+) |
| Face Embedding Size | 512 floats |
| Match Threshold | > 0.95 (95%) |
| QR Refresh Rate | 5 seconds |
| Max Reference Images | 30 (FIFO) |
| CSV Columns | student_id, name, email |
| UI Language | Arabic (RTL) |
| Theme | Dark |
