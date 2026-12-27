# 🛡️ Campus Security – Smart Campus Safety & Emergency Response System

**A Flutter-based campus security application designed to improve student safety through emergency SOS alerts, video evidence recording, incident reporting, and real-time communication between students and security guards.**

---

## 📌 About the Project

Campus Security is a mobile-based safety and emergency response application developed to create a safer campus environment for students.

The application provides students with a simple and accessible way to report incidents and request immediate assistance during emergencies. With a dedicated guard interface, security personnel can receive SOS alerts, review incident information, monitor reports, and respond accordingly.

The system also includes an administrative module for managing campus security operations.

Our primary objective is to reduce the communication gap between students and campus security personnel while making emergency assistance easier to access.

## 🎯 Key Objectives

- Provide students with a quick and accessible emergency SOS mechanism.
- Enable automatic video recording during emergency activation.
- Facilitate communication between students and security guards.
- Allow students to submit and track incident reports.
- Help security personnel monitor and manage emergency situations.
- Improve transparency and coordination in campus security operations.

---

## ✨ Features

### 👨‍🎓 1. Student Module

- **Student Authentication:** Secure login and authentication.
- **Student Profile:** Maintain personal information and profile photograph.
- **Interactive Tutorial:** Introduction to application features and emergency procedures.
- **One-Tap SOS:** Easily accessible emergency button.
- **Automatic Video Recording:** Initiates video recording when the SOS process is activated.
- **Location Access:** Requests location permission to support emergency location sharing.
- **Incident Reporting:** Submit reports about security-related incidents.
- **Report Tracking:** View submitted and resolved reports.
- **SOS Status:** View pending SOS alerts and previous SOS records.
- **Communication:** Chat interface for communication with security personnel.

### 👮 2. Security Guard Module

- **Guard Authentication:** Dedicated guard login.
- **SOS Notifications:** Receive emergency alerts from students.
- **SOS Monitoring:** View and manage incoming emergency requests.
- **Incident Management:** Review student-submitted reports.
- **Report Resolution:** Update report status and record actions taken.
- **Evidence Review:** Access available emergency recordings and incident information.
- **Student Communication:** Communicate with students through the chat functionality.
- **SOS History:** Access previously resolved emergency cases.

### 🛠️ 3. Admin Module

- Dedicated administrative dashboard.
- Administrative access and session management.
- Centralized access to campus security operations.

---

## 🔄 Application Workflow

### Emergency SOS Workflow

1. Student logs into the application.
2. Student completes the introductory tutorial.
3. Student reaches the home screen.
4. Student presses the prominent SOS button.
5. The application requests the required camera, microphone, and location permissions.
6. Once permissions are granted, the emergency recording screen opens.
7. Video recording captures emergency evidence for a predefined duration.
8. Emergency information is processed and made available through the SOS system.
9. Security personnel receive notifications and can review the emergency information.
10. Guards respond to the emergency and update its status.

### Incident Reporting Workflow

1. Student selects the **Report** option.
2. Student submits details about the incident.
3. The report is stored in the backend.
4. Security personnel review the submitted report.
5. Guards take appropriate action and update its status.
6. Students can view the report's progress and resolution details.

---

## 🧰 Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile application development |
| Dart | Application programming language |
| Supabase | Backend services, authentication, database and storage |
| PostgreSQL | Relational database |
| Firebase Core | Firebase initialization |
| Firebase Cloud Messaging | Push notification functionality |
| Flutter Local Notifications | Local notification display |
| Image Picker | Profile photo selection |
| Permission Handler | Runtime permission management |
| WebView Flutter | Web content integration |
| Git & GitHub | Version control and source code management |

---

## 🏗️ System Architecture

The application follows a client-server architecture.

**1. Mobile Application – Flutter**
- Student interface
- Security guard interface
- Application navigation
- SOS activation
- Video recording
- Incident reporting
- Communication interface

**2. Backend – Supabase**
- User authentication
- PostgreSQL database
- Student and guard information
- SOS records
- Incident reports
- Profile photo storage

**3. Notification Services – Firebase**
- Push notification integration
- Background notification handling
- Foreground notification handling

**4. Administrative Interface**
- Administrative dashboard
- Security operation management

---

## 🗄️ Database

The application uses Supabase with PostgreSQL for structured data management.

The database manages information related to:

- Student details
- Guard details
- SOS reports
- Normal incident reports
- Guard actions and report resolutions
- Chat and communication records

Supabase Storage is used for profile photo storage.

---

## 📱 Application Screens

The application consists of three primary modules:

| Module | Interface |
|---|---|
| Student | Login, Profile, Tutorial, Home, SOS, Reports and Chat |
| Security Guard | Login, Dashboard, SOS Monitoring and Report Management |
| Admin | Administrative Dashboard |

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android device or emulator
- Supabase project
- Firebase project

### Installation

**1. Clone the repository**

```bash
git clone https://github.com/duckchickfila/campus-security.git
```

**2. Navigate to the project directory**

```bash
cd campus-security
```

**3. Install dependencies**

```bash
flutter pub get
```

**4. Configure backend services**

Configure your Supabase project credentials and Firebase configuration files.

Do not commit private credentials, service-role keys, or signing secrets to GitHub.

**5. Run the application**

```bash
flutter run
```

---

## 🔐 Security & Permissions

The application uses Android runtime permissions for features requiring access to device resources.

- Camera permission for video recording.
- Microphone permission for audio recording.
- Location permission for emergency location-related functionality.
- Notification permission for receiving alerts.

Access to backend data should be protected through appropriate Supabase Row Level Security (RLS) policies and authenticated user access.

---

## 💡 What Makes This Project Useful?

- **Accessibility:** A simple interface with a prominent SOS button makes emergency activation straightforward.
- **Quick Access:** Students can initiate the emergency workflow directly from the home screen.
- **Evidence Collection:** Automatic video recording helps capture information related to an emergency.
- **Communication:** Connects students and campus security personnel.
- **Transparency:** Students can track submitted reports and their resolution.
- **Centralized Monitoring:** Security personnel can manage SOS alerts and incident reports through a dedicated interface.

---

## 🔮 Future Scope

- Improved real-time emergency location tracking.
- Enhanced emergency notification delivery.
- Additional emergency contact integrations.
- Improved analytics for campus security incidents.
- Expanded administrative monitoring and reporting.
- Further accessibility improvements.

---

## 👥 Project Information

**Project Name:** Campus Security

**Domain:** Mobile Application Development | Campus Safety

**Platform:** Android

**Frontend:** Flutter & Dart

**Backend:** Supabase

**Notifications:** Firebase

**Version Control:** Git & GitHub

---

## 📄 License

This project is developed for academic and educational purposes. Licensing and reuse permissions can be defined by the project contributors.

---

**Building a safer campus through accessible technology and faster emergency communication.** 🛡️
