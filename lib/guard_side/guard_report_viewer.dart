// lib/guard_side/guard_report_viewer.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:demo_app/guard_side/custom_appbar.dart';
import 'package:video_player/video_player.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';

class GuardReportViewer extends StatefulWidget {
  final Map<String, dynamic> reportData;
  final String source; // 'normal' or 'sos'

  const GuardReportViewer({
    super.key,
    required this.reportData,
    this.source = 'normal',
  });

  @override
  State<GuardReportViewer> createState() => _GuardReportViewerState();
}

class _GuardReportViewerState extends State<GuardReportViewer> {
  final _formKey = GlobalKey<FormState>();
  final _remarksController = TextEditingController();
  VideoPlayerController? _videoController; // make it nullable
  bool _isVideoInitialized = false;

  String? selectedStatus;
  List<File> evidenceFiles = [];
  String? _studentName;
  String? _enrollmentNumber;


  final _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  final List<String> statuses = [
    'pending',
    'taking action',
    'resolved',
  ];

  @override
  void initState() {
    super.initState();
    selectedStatus = widget.reportData['status'] ?? 'pending';

    // Debug prints
    print("Guard UID: ${_supabase.auth.currentUser?.id}");
    print("Current session: ${_supabase.auth.currentSession}");

    // Initialize video controller if video_url exists
    final videoUrl = widget.reportData['video_url'];
    if (videoUrl != null && videoUrl.isNotEmpty) {
      _videoController = VideoPlayerController.networkUrl(Uri.parse(videoUrl))
        ..initialize().then((_) {
          if (!mounted) return;
          setState(() {
            _isVideoInitialized = true;
          });
        });
    }

    // 🔽 Fetch student name & enrollment number from student_details
    final studentId = widget.reportData['student_id'];
    if (studentId != null) {
      _supabase
          .from('student_details')
          .select('student_name, enrollment_number')
          .eq('id', studentId)
          .single()
          .then((data) {
        if (!mounted) return;
        setState(() {
          _studentName = data['student_name']?.toString();
          _enrollmentNumber = data['enrollment_number']?.toString();
        });
      }).catchError((e) {
        print('Failed to fetch student details: $e');
      });
    }
  }


  @override
  void dispose() {
    _remarksController.dispose();
    _videoController?.dispose(); // dispose safely if initialized
    super.dispose();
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
    final bucket = _supabase.storage.from('evidence'); // ensure bucket exists
    final urls = <String>[];

    for (final file in evidenceFiles) {
      final filename = p.basename(file.path);
      final path = 'normal/$reportId/$filename'; // folder by report
      await bucket.upload(path, file, fileOptions: const FileOptions(upsert: true));
      final publicUrl = bucket.getPublicUrl(path);
      urls.add(publicUrl);
    }
    return urls;
  }

  Future<void> _updateStatus() async {
    if (!_formKey.currentState!.validate()) {
      print("Form validation failed");
      return;
    }

    final reportId = widget.reportData['id'];
    print("Debug → reportId=$reportId");

    if (reportId == null) {
      print("Report ID is null");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid report ID')),
      );
      return;
    }

    // 1) Upload evidence (isolated try/catch)
    List<String> urls = [];
    try {
      if (evidenceFiles.isNotEmpty) {
        urls = await _uploadEvidence(reportId.toString());
        print("Evidence uploaded → $urls");
      } else {
        print("No evidence to upload");
      }
    } catch (e) {
      print("Storage upload failed: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Evidence upload failed: $e')),
      );
      // return; // optional
    }

    // 2) Insert guard action + update report status
    try {
      final payload = {
        'report_id': reportId,
        'remarks': _remarksController.text.trim(),
        'evidence_urls': urls,   // List<String> → Postgres text[]
        'status': selectedStatus,
      };

      print("DB payload → $payload");

      final response = await _supabase
          .from('guard_actions')
          .insert(payload)
          .select();

      print("Insert response: $response");

      // 🔄 Update the report’s status in normal_reports or sos_reports
      await _supabase
          .from(widget.source == 'sos' ? 'sos_reports' : 'normal_reports')
          .update({'status': selectedStatus})
          .eq('id', reportId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remark submitted')),
      );

      if (mounted) Navigator.pop(context);
    } catch (e) {
      print("DB insert/update failed: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit action: $e')),
      );
    }
  }

  Widget _buildReadOnlyField(
    String label,
    String? value,
    TextStyle labelStyle,
    TextStyle valueStyle, {
    bool isDate = false,
  }) {
    String displayValue = value ?? '';

    if (isDate && value != null && value.isNotEmpty) {
      try {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) {
          displayValue =
              DateFormat('dd-MM-yyyy').format(parsed.toLocal());
        }
      } catch (_) {
        displayValue = value;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Text(
            label,
            style: labelStyle,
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
              displayValue.isNotEmpty ? displayValue : '—',
              style: valueStyle,
            ),
          ),
        ],
      ),
    );
  }


  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    try {
      final dt = DateTime.tryParse(raw);
      if (dt == null) return raw;
      // Convert to local timezone and format
      return DateFormat('dd-MM-yyyy').format(dt.toLocal());
    } catch (_) {
      return raw;
    }
  }

  Widget _buildAttachmentPreviews(dynamic attachmentsRaw) {
    List<String> attachments;
    if (attachmentsRaw is List) {
      attachments = attachmentsRaw.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    } else if (attachmentsRaw is String) {
      attachments = attachmentsRaw
          .replaceAll('[', '')
          .replaceAll(']', '')
          .replaceAll('"', '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    } else {
      attachments = <String>[];
    }

    if (attachments.isEmpty) {
      return const Text('No attachments available');
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: attachments.map((url) {
        final lower = url.toLowerCase();

        // Decide preview based on file type
        Widget preview;
        if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png')) {
          preview = Image.network(url, fit: BoxFit.cover);
        } else if (lower.endsWith('.mp4')) {
          preview = const Icon(Icons.videocam, size: 40, color: Colors.blue);
        } else {
          preview = const Icon(Icons.insert_drive_file, size: 40, color: Colors.grey);
        }

        return InkWell(
          onTap: () {
            if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png')) {
              // Show image in dialog
              showDialog(
                context: context,
                builder: (_) => Dialog(
                  child: InteractiveViewer(
                    child: Image.network(url),
                  ),
                ),
              );
            } else if (lower.endsWith('.mp4')) {
              // Navigate to video player page
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VideoPlayerScreen(videoUrl: url),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Opening $url')),
              );
            }
          },
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey),
            ),
            clipBehavior: Clip.antiAlias,
            child: preview,
          ),
        );
      }).toList(),
    );
  }

  Widget _previewLocalFile(File file) {
    final lower = file.path.toLowerCase();
    final isImage = lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png');

    return InkWell(
      onTap: () {
        if (isImage) {
          showDialog(
            context: context,
            builder: (_) => Dialog(
              child: InteractiveViewer(
                child: Image.file(file),
              ),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VideoPlayerScreen(videoUrl: file.path),
            ),
          );
        }
      },
      child: isImage
          ? Image.file(file, fit: BoxFit.cover)
          : const Center(child: Icon(Icons.videocam, size: 40, color: Colors.blue)),
    );
  }

  // Inside your GuardReportViewerState class
  Widget _buildVideoPlayer() {
    final videoUrl = widget.reportData['video_url']?.toString() ?? '';

    if (_videoController == null) {
      return const Text("No video available");
    }

    if (_videoController!.value.hasError) {
      return Column(
        children: [
          Text("Video error: ${_videoController!.value.errorDescription}"),
        ],
      );
    }

    if (!_videoController!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_videoController!.value.position >= _videoController!.value.duration) {
            _videoController!.seekTo(Duration.zero);
            _videoController!.play();
          } else if (_videoController!.value.isPlaying) {
            _videoController!.pause();
          } else {
            _videoController!.play();
          }
        });
      },
      child: AspectRatio(
        aspectRatio: _videoController!.value.aspectRatio,
        child: VideoPlayer(_videoController!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.reportData['status'] ?? 'pending';

    const labelStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: Colors.black,
    );

    const valueStyle = TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w500,
      color: Colors.black87,
    );

    return Scaffold(
      appBar: const GuardCustomAppBar(),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  const SizedBox(height: 24),

                  /// Status Row
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: status == 'resolved'
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      border: Border.all(
                          color: status == 'resolved'
                              ? Colors.green
                              : Colors.red),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          status == 'resolved'
                              ? Icons.check_circle
                              : Icons.access_time,
                          color: status == 'resolved'
                              ? Colors.green
                              : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Status : $status",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  /// Report Details Header
                  Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                  ),
                  child: const Text(
                    "Report Details",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                  const SizedBox(height: 16),

                  /// Student Details Container
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        _buildReadOnlyField(
                            'Student Name',
                            widget.reportData['student_name'],
                            labelStyle,
                            valueStyle),

                        const SizedBox(height: 18),

                        _buildReadOnlyField(
                            'Enrollment No',
                            widget.reportData['enrollment_number'],
                            labelStyle,
                            valueStyle),

                        const SizedBox(height: 18),

                        _buildReadOnlyField(
                            'Location',
                            widget.reportData['location'],
                            labelStyle,
                            valueStyle),

                        const SizedBox(height: 18),

                        _buildReadOnlyField(
                            'Date',
                            _formatDate((widget.reportData['created_at'] ??
                                    widget.reportData['date'])
                                ?.toString()),
                            labelStyle,
                            valueStyle),

                        const SizedBox(height: 18),

                        _buildReadOnlyField(
                            'Details',
                            widget.reportData['details'],
                            labelStyle,
                            valueStyle),

                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  /// Attachments Section (Own Container)
                  if (widget.reportData['attachments'] != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Attachments",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 10),

                          _buildAttachmentPreviews(
                              widget.reportData['attachments']),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  /// Update Report Status Section (UNCHANGED FUNCTIONALITY)
                  if (status != 'resolved') ...[
                    const Text(
                      "Update Report Status",
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      items: statuses.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(s.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedStatus = val;
                        });
                      },
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Select Status',
                      ),
                    ),

                    const SizedBox(height: 20),

                    TextFormField(
                      controller: _remarksController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Remarks',
                        hintText: 'Enter remarks here...',
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Remarks cannot be empty';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: evidenceFiles.map((file) {
                        return SizedBox(
                          width: 100,
                          height: 100,
                          child: _previewLocalFile(file),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: _pickEvidence,
                          icon: const Icon(Icons.image),
                          label: const Text('Add Images'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: _pickVideo,
                          icon: const Icon(Icons.videocam),
                          label: const Text('Add Video'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    Center(
                      child: ElevatedButton(
                        onPressed: _updateStatus,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 14),
                          backgroundColor: Colors.blue,
                        ),
                        child: const Text(
                          'Submit Action',
                          style:
                              TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VideoPlayerScreen extends StatefulWidget {
  final String videoUrl;
  const VideoPlayerScreen({super.key, required this.videoUrl});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    // Handle both network and local file paths
    if (widget.videoUrl.startsWith('http')) {
      _controller = VideoPlayerController.network(widget.videoUrl);
    } else {
      _controller = VideoPlayerController.file(File(widget.videoUrl));
    }
    _controller.initialize().then((_) {
      setState(() {});
      _controller.play();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Video Evidence")),
      body: Center(
        child: _controller.value.isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const CircularProgressIndicator(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            if (_controller.value.isPlaying) {
              _controller.pause();
            } else {
              _controller.play();
            }
          });
        },
        child: Icon(
          _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
        ),
      ),
    );
  }
}