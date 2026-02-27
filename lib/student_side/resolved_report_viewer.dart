import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:intl/intl.dart';
import 'custom_appbar.dart';

class ResolvedReportViewer extends StatefulWidget {
  final Map<String, dynamic> reportData;

  const ResolvedReportViewer({super.key, required this.reportData});

  @override
  State<ResolvedReportViewer> createState() => _ResolvedReportViewerState();
}

class _ResolvedReportViewerState extends State<ResolvedReportViewer> {
  String _formatDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '—';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      fontSize: 22,
      fontFamily: 'Inter',
      fontWeight: FontWeight.bold,
      color: Colors.black,
    );

    const valueStyle = TextStyle(
      fontSize: 20,
      fontFamily: 'Inter',
      fontWeight: FontWeight.w600,
      color: Colors.black87,
    );

    final status = widget.reportData['status'] ?? 'pending';
    final studentAttachments =
        (widget.reportData['attachments'] as List<dynamic>?) ?? [];
    final guardActions =
        (widget.reportData['guard_actions'] as List<dynamic>?) ?? [];

    return Scaffold(
      appBar: const CustomAppBar(),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ===== Banner at top =====
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    "This report has been viewed and cannot be edited",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                // ===== Status =====
                _buildReadOnlyField(
                  'Status',
                  status,
                  labelStyle,
                  valueStyle,
                  boxColor: status == 'resolved'
                      ? const Color.fromARGB(255, 170, 255, 173)
                      : Colors.grey.shade200,
                ),

                const SizedBox(height: 20),

                _buildReadOnlyField(
                    'Type', widget.reportData['type'], labelStyle, valueStyle),

                const SizedBox(height: 20),

                _buildReadOnlyField('Location',
                    widget.reportData['location'], labelStyle, valueStyle),

                const SizedBox(height: 20),

                _buildReadOnlyField(
                  'Date',
                  _formatDate(widget.reportData['date'] ??
                      widget.reportData['date_submitted'] ??
                      widget.reportData['created_at']),
                  labelStyle,
                  valueStyle,
                ),

                const SizedBox(height: 20),

                _buildReadOnlyField('Details of Incident',
                    widget.reportData['details'], labelStyle, valueStyle),

                const SizedBox(height: 24),

                const Text(
                  'Student Attachments:',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Inter'),
                ),

                const SizedBox(height: 12),

                _buildAttachmentPreviews(studentAttachments),

                const SizedBox(height: 28),
                const Divider(),
                const SizedBox(height: 12),

                const Text(
                  'Guard Actions:',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Inter'),
                ),

                const SizedBox(height: 12),

                guardActions.isEmpty
                    ? const Text(
                        'No guard actions yet',
                        style: TextStyle(fontSize: 18),
                      )
                    : Column(
                        children: guardActions.map((action) {
                          final remarks = action['remarks'] ?? 'No remarks';
                          final evidence =
                              (action['evidence_urls'] as List<dynamic>?) ?? [];
                          final actionStatus =
                              action['status'] ?? 'no status';
                          final createdAt =
                              _formatDate(action['created_at']?.toString());

                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              border: Border.all(
                                  color: Colors.grey.shade300),
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                _buildReadOnlyField(
                                    'Status',
                                    actionStatus,
                                    labelStyle,
                                    valueStyle),
                                const SizedBox(height: 16),
                                _buildReadOnlyField(
                                    'Remarks',
                                    remarks,
                                    labelStyle,
                                    valueStyle),
                                const SizedBox(height: 16),
                                _buildReadOnlyField(
                                    'Date',
                                    createdAt,
                                    labelStyle,
                                    valueStyle),
                                const SizedBox(height: 16),
                                const Text(
                                  'Evidence:',
                                  style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Inter'),
                                ),
                                const SizedBox(height: 8),
                                _buildAttachmentPreviews(evidence),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReadOnlyField(
    String label,
    String? value,
    TextStyle labelStyle,
    TextStyle valueStyle, {
    Color? boxColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("$label:", style: labelStyle),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 255, 255, 255),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.grey.shade400,
                  width: 1,
                ),
              ),
          child: Text(value ?? '—', style: valueStyle),
        ),
      ],
    );
  }

  Widget _buildAttachmentPreviews(List<dynamic> attachments) {
    if (attachments.isEmpty) {
      return const Text('No attachments',
          style: TextStyle(fontSize: 18));
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: attachments.map((att) {
        final url = att.toString();

        Widget preview;
        if (url.toLowerCase().endsWith('.jpg') ||
            url.toLowerCase().endsWith('.png')) {
          preview = Image.network(url, fit: BoxFit.cover);
        } else if (url.toLowerCase().endsWith('.mp4')) {
          preview =
              const Icon(Icons.videocam, size: 40, color: Colors.blue);
        } else {
          preview = const Icon(Icons.insert_drive_file,
              size: 40, color: Colors.grey);
        }

        return InkWell(
          onTap: () {
            if (url.toLowerCase().endsWith('.jpg') ||
                url.toLowerCase().endsWith('.png')) {
              showDialog(
                context: context,
                builder: (_) => Dialog(
                  child: InteractiveViewer(
                    child: Image.network(url),
                  ),
                ),
              );
            } else if (url.toLowerCase().endsWith('.mp4')) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      VideoPlayerScreen(videoUrl: url),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Opening $url')),
              );
            }
          },
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: preview,
          ),
        );
      }).toList(),
    );
  }
}

class VideoPlayerScreen extends StatefulWidget {
  final String videoUrl;
  const VideoPlayerScreen({super.key, required this.videoUrl});

  @override
  State<VideoPlayerScreen> createState() =>
      _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        VideoPlayerController.network(widget.videoUrl)
          ..initialize().then((_) {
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
      appBar:
          AppBar(title: const Text("Video Evidence")),
      body: Center(
        child: _controller.value.isInitialized
            ? AspectRatio(
                aspectRatio:
                    _controller.value.aspectRatio,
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
          _controller.value.isPlaying
              ? Icons.pause
              : Icons.play_arrow,
        ),
      ),
    );
  }
}