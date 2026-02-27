import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:demo_app/guard_side/custom_appbar.dart';
import 'package:geocoding/geocoding.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:demo_app/guard_side/map_navigation_page.dart';
import 'package:demo_app/student_side/chat_page.dart';
import 'resolve_report_page.dart';
import 'package:video_player/video_player.dart';

class SosReportViewer extends StatefulWidget {
  final String sosId;
  const SosReportViewer({super.key, required this.sosId});

  @override
  State<SosReportViewer> createState() => _SosReportViewerState();
}

class _SosReportViewerState extends State<SosReportViewer> {
  final _supabase = Supabase.instance.client;

  Map<String, dynamic>? _report;
  Map<String, dynamic>? _studentDetails;
  String? _address;

  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  // ---------------- Data Loading ----------------

  Future<void> _loadReport() async {
    Map<String, dynamic>? report;

    try {
      report = await _supabase
          .from('sos_reports')
          .select(
              'id, user_id, student_name, enrollment_number, contact_number, location, lat, lng, status, video_url, assigned_guard_id')
          .eq('id', widget.sosId)
          .maybeSingle();
    } catch (e) {
      debugPrint("Fetch error: $e");
    }

    if (report != null) {
      if ((report['enrollment_number'] == null ||
              report['enrollment_number'].toString().trim().isEmpty) ||
          (report['contact_number'] == null ||
              report['contact_number'].toString().trim().isEmpty)) {
        try {
          final student = await _supabase
              .from('student_details')
              .select('enrollment_no, contact_no')
              .eq('user_id', report['user_id'])
              .maybeSingle();

          if (student != null) {
            report['enrollment_number'] ??= student['enrollment_no'];
            report['contact_number'] ??= student['contact_no'];
          }
        } catch (e) {
          debugPrint("Student fetch error: $e");
        }
      }

      final lat = double.tryParse(report['lat']?.toString() ?? '');
      final lng = double.tryParse(report['lng']?.toString() ?? '');

      if (lat != null && lng != null) {
        try {
          final placemarks = await placemarkFromCoordinates(lat, lng);

          if (placemarks.isNotEmpty) {
            final place = placemarks.first;

            _address =
                "${place.street ?? ''}, ${place.locality ?? ''}, ${place.administrativeArea ?? ''}, ${place.country ?? ''}"
                    .replaceAll(RegExp(r',\s+,'), ',')
                    .trim();
          } else {
            _address = "Lat: $lat, Lng: $lng";
          }
        } catch (e) {
          _address = "Lat: $lat, Lng: $lng";
        }
      }

      final videoUrl = report['video_url']?.toString();

      if (videoUrl != null && videoUrl.isNotEmpty) {
        final transformedUrl =
            videoUrl.replaceFirst('/upload/', '/upload/f_mp4/');

        _videoController?.dispose();

        _videoController =
            VideoPlayerController.networkUrl(Uri.parse(transformedUrl))
              ..initialize().then((_) {
                setState(() {});
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _videoController!.setVolume(1.0);
                    _videoController!.play();
                  }
                });
              }).catchError((e) {
                debugPrint("Video init failed: $e");
              });
      }
    }

    setState(() => _report = report);
  }

  Future<void> _makePhoneCall(String number) async {
    var status = await Permission.phone.status;

    if (!status.isGranted) {
      status = await Permission.phone.request();
    }

    if (status.isGranted) {
      final uri = Uri(scheme: 'tel', path: number);
      await launchUrl(uri,
          mode: LaunchMode.externalApplication).catchError((e) {
        debugPrint("Call error: $e");
      });
    } else if (status.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  void _openMapNavigation(double lat, double lng, String guardId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MapNavigationPage(
          studentLat: lat,
          studentLng: lng,
          guardUserId: guardId,
        ),
      ),
    );
  }

  void _openResolvePage() {
    if (_report != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResolveReportPage(reportData: _report!),
        ),
      );
    }
  }

  Widget _readOnlyField(String label, String? value,
      {bool clickable = false,
      VoidCallback? onTap,
      bool highlight = false}) {
    final hasValue = value != null && value.trim().isNotEmpty;
    final display = hasValue ? value!.trim() : "—";

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: highlight ? Colors.red[700] : Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey),
            ),
            child: GestureDetector(
              onTap: clickable ? onTap : null,
              child: Text(
                display,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w500,
                  color: clickable && hasValue
                      ? Colors.blue
                      : Colors.black87,
                  decoration: clickable && hasValue
                      ? TextDecoration.underline
                      : TextDecoration.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleVideoPlay() async {
    if (_videoController == null ||
        !_videoController!.value.isInitialized) return;

    setState(() {
      _videoController!.value.isPlaying
          ? _videoController!.pause()
          : _videoController!.play();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_report == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final videoUrl = _report?['video_url']?.toString() ?? '';

    return Scaffold(
      appBar: const GuardCustomAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadReport,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// SOS Viewer Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  border: Border.all(color: Colors.green),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  "SOS Report Viewer",
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              /// Recorded Video Title
              const Text(
                "Recorded Video:",
                style:
                    TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              Center(
                child: videoUrl.isNotEmpty &&
                        _videoController != null &&
                        _videoController!.value.isInitialized
                    ? GestureDetector(
                        onTap: _toggleVideoPlay,
                        child: AspectRatio(
                          aspectRatio:
                              _videoController!.value.aspectRatio,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              VideoPlayer(_videoController!),
                              Icon(
                                _videoController!.value.isPlaying
                                    ? Icons.pause_circle
                                    : Icons.play_circle,
                                size: 64,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        height: 220,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Text(
                            "No video available",
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
              ),

              const SizedBox(height: 30),

              /// Three Action Buttons Section
              Column(
                children: [
                  if (_report!['lat'] != null &&
                      _report!['lng'] != null)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _openMapNavigation(
                          double.parse(_report!['lat'].toString()),
                          double.parse(_report!['lng'].toString()),
                          _report!['assigned_guard_id'].toString(),
                        ),
                        icon: const Icon(Icons.map, color: Colors.white),
                        label: const Text(
                          "Open Map Navigation",
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final sosId = _report!['id'].toString();
                        final guardId =
                            _report!['assigned_guard_id']?.toString() ??
                                '';
                        final studentId =
                            _report!['user_id']?.toString() ?? '';

                        if (sosId.isNotEmpty &&
                            guardId.isNotEmpty &&
                            studentId.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatPage(
                                sosId: sosId,
                                guardId: guardId,
                                studentId: studentId,
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.chat, color: Colors.white),
                      label: const Text(
                        "Open Chat",
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openResolvePage,
                      icon: const Icon(Icons.check_circle,
                          color: Colors.white),
                      label: const Text(
                        "Resolve & Report",
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[700],
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              /// Report Details Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  border: Border.all(color: Colors.green),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  "Report Details",
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                ),
              ),

              const SizedBox(height: 12),

              _readOnlyField(
                  "Student", _report!['student_name']?.toString()),

              _readOnlyField(
                  "Enrollment No",
                  _report!['enrollment_number']?.toString()),

              _readOnlyField(
                  "Contact No",
                  _report!['contact_number']?.toString(),
                  clickable: true,
                  onTap: () {
                    final number =
                        _report!['contact_number']?.toString();
                    if (number != null && number.isNotEmpty) {
                      _makePhoneCall(number);
                    }
                  }),

              _readOnlyField(
                  "Location",
                  _address ?? _report!['location']?.toString()),

              _readOnlyField(
                  "Status",
                  _report!['status']?.toString(),
                  highlight: true),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}