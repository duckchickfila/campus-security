import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:geocoding/geocoding.dart';
import 'custom_appbar.dart';

class ResolveReportPage extends StatefulWidget {
  final Map<String, dynamic> reportData;

  const ResolveReportPage({super.key, required this.reportData});

  @override
  State<ResolveReportPage> createState() => _ResolveReportPageState();
}

class _ResolveReportPageState extends State<ResolveReportPage> {
  final _formKey = GlobalKey<FormState>();
  final _remarksController = TextEditingController();
  String? selectedStatus;
  List<File> evidenceFiles = [];

  final _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  final List<String> statuses = [
    'resolved',
    'false_alarm',
    'escalated',
  ];

  String? _reverseAddress;

  @override
  void initState() {
    super.initState();
    selectedStatus = widget.reportData['status'] ?? 'pending';
    _loadReverseAddress();
  }

  Future<void> _loadReverseAddress() async {
    final lat = double.tryParse(widget.reportData['lat']?.toString() ?? '');
    final lng = double.tryParse(widget.reportData['lng']?.toString() ?? '');
    if (lat != null && lng != null) {
      try {
        final placemarks = await placemarkFromCoordinates(lat, lng);
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          setState(() {
            _reverseAddress =
                "${place.street ?? ''}, ${place.locality ?? ''}, ${place.administrativeArea ?? ''}, ${place.country ?? ''}";
          });
        } else {
          setState(() {
            _reverseAddress = "Lat: $lat, Lng: $lng";
          });
        }
      } catch (e) {
        debugPrint("⚠️ Reverse geocoding failed: $e");
        setState(() {
          _reverseAddress = "Lat: $lat, Lng: $lng";
        });
      }
    }
  }

  Future<void> _pickEvidence() async {
    final List<XFile>? pickedFiles = await _picker.pickMultiImage();
    if (pickedFiles != null && pickedFiles.isNotEmpty) {
      setState(() {
        evidenceFiles.addAll(pickedFiles.map((f) => File(f.path)));
      });
    }
  }

  Future<void> _pickVideo() async {
    final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      setState(() {
        evidenceFiles.add(File(video.path));
      });
    }
  }

  Future<List<String>> _uploadEvidence(String reportId) async {
    final bucket = _supabase.storage.from('evidence');
    final urls = <String>[];

    for (final file in evidenceFiles) {
      final filename = p.basename(file.path);
      final path = 'sos/$reportId/$filename';
      await bucket.upload(path, file,
          fileOptions: const FileOptions(upsert: true));
      final publicUrl = bucket.getPublicUrl(path);
      urls.add(publicUrl);
    }
    return urls;
  }

  Future<void> _uploadSOSReport() async {
    if (!_formKey.currentState!.validate()) return;

    final reportId = widget.reportData['id'];
    if (reportId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid report ID')),
      );
      return;
    }

    List<String> urls = [];

    try {
      if (evidenceFiles.isNotEmpty) {
        urls = await _uploadEvidence(reportId.toString());
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Evidence upload failed: $e')),
      );
    }

    try {
      final guardId = _supabase.auth.currentUser?.id;

      final payload = {
        'student_name': widget.reportData['student_name'],
        'enrollment_number': widget.reportData['enrollment_number'],
        'contact_number': widget.reportData['contact_number'],
        'location': widget.reportData['location'],
        'lat': widget.reportData['lat'],
        'lng': widget.reportData['lng'],

        'status': 'resolved',
        'resolved_at': DateTime.now().toIso8601String(),
        'resolved_by': guardId,
        'resolution_status': selectedStatus,
        'resolution_remarks': _remarksController.text.trim(),
        'guard_attachments': urls,
      };

      if (selectedStatus == 'false_alarm') {
        final userId = widget.reportData['user_id'];
        if (userId != null) {
          try {
            final result = await _supabase
                .from('sos_reports')
                .select('false_alarm')
                .eq('user_id', userId);

            int totalFalseAlarms = 0;
            if (result != null && result is List) {
              totalFalseAlarms = result.fold<int>(
                0,
                (prev, element) =>
                    prev + (element['false_alarm'] as int? ?? 0),
              );
            }

            payload['false_alarm'] = totalFalseAlarms + 1;
          } catch (e) {
            debugPrint("❌ Failed to increment false_alarm: $e");
            payload['false_alarm'] = 1;
          }
        }
      }

      await _supabase
          .from('sos_reports')
          .update(payload)
          .eq('id', reportId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('SOS report uploaded successfully')));

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload SOS report: $e')));
    }
  }

  Widget _readOnlyField(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style:
                const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
            child: Text(
              value ?? '—',
              style: const TextStyle(
                  fontSize: 19, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewLocalFile(File file) {
    final lower = file.path.toLowerCase();
    final isImage = lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png');

    if (isImage) {
      return Image.file(file, fit: BoxFit.cover);
    }

    return const Center(
        child: Icon(Icons.videocam, size: 40, color: Colors.blue));
  }

  Widget _attachmentsSection() {
    if (evidenceFiles.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Attachments",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: evidenceFiles.map((f) {
                return Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _previewLocalFile(f),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.reportData;

    final currentStatus = report['status']?.toString().toLowerCase();
    final validStatuses = statuses.map((s) => s.toLowerCase()).toList();

    if (selectedStatus == null ||
        !validStatuses.contains(selectedStatus!.toLowerCase())) {
      selectedStatus =
          validStatuses.contains(currentStatus) ? currentStatus : null;
    }

    return Scaffold(
      appBar: const GuardCustomAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _readOnlyField('Student', report['student_name']),
                _readOnlyField('Enrollment No', report['enrollment_number']),
                _readOnlyField('Contact No', report['contact_number']),
                _readOnlyField(
                    'Location', _reverseAddress ?? report['location']),
                _readOnlyField('Status', report['status']),

                const SizedBox(height: 24),

                const Text('Guard Action',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  items: statuses
                      .map((s) => DropdownMenuItem(
                            value: s.toLowerCase(),
                            child: Text(
                              s,
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600),
                            ),
                          ))
                      .toList(),
                  onChanged: (val) =>
                      setState(() => selectedStatus = val),
                  decoration: InputDecoration(
                    labelText: 'Update Status',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  validator: (val) =>
                      val == null ? 'Please select a status' : null,
                ),

                const SizedBox(height: 20),

                TextFormField(
                  controller: _remarksController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Remarks',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),

                const SizedBox(height: 20),

                const Text(
                  "Evidence",
                  style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Add Evidence'),
                      onPressed: _pickEvidence,
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.videocam),
                      label: const Text('Add Video'),
                      onPressed: _pickVideo,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                _attachmentsSection(),

                const SizedBox(height: 16),

                Center(
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                      ),
                      onPressed: _uploadSOSReport,
                      child: const Text('Upload SOS Report'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}