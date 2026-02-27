import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:intl/intl.dart';
import 'package:geocoding/geocoding.dart';

class ResolvedSosViewer extends StatefulWidget {
  final Map<String, dynamic> reportData;

  const ResolvedSosViewer({
    super.key,
    required this.reportData,
  });

  @override
  State<ResolvedSosViewer> createState() => _ResolvedSosViewerState();
}

class _ResolvedSosViewerState extends State<ResolvedSosViewer> {
  VideoPlayerController? _videoController;
  String? _resolvedLocation;

  @override
  void initState() {
    super.initState();
    _initializeInlineVideo();
    _resolveLocation();
  }

  void _initializeInlineVideo() {
    final videoUrl = widget.reportData['video_url']?.toString() ?? '';
    if (videoUrl.isEmpty) return;

    final controller =
        VideoPlayerController.networkUrl(Uri.parse(videoUrl));

    controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      controller.play();
    });

    _videoController = controller;
  }

  Future<void> _resolveLocation() async {
    final rawLocation =
        widget.reportData['location']?.toString().trim() ?? '';

    if (rawLocation.isEmpty) {
      setState(() => _resolvedLocation = '—');
      return;
    }

    if (!rawLocation.contains(',')) {
      setState(() => _resolvedLocation = rawLocation);
      return;
    }

    try {
      final parts = rawLocation.split(',');

      if (parts.length != 2) {
        setState(() => _resolvedLocation = rawLocation);
        return;
      }

      final lat = double.tryParse(parts[0].trim());
      final lng = double.tryParse(parts[1].trim());

      if (lat == null || lng == null) {
        setState(() => _resolvedLocation = rawLocation);
        return;
      }

      final placemarks = await placemarkFromCoordinates(lat, lng);

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;

        final readable = [
          p.street,
          p.locality,
          p.administrativeArea,
          p.country
        ].where((e) => e != null && e!.isNotEmpty).join(', ');

        setState(() {
          _resolvedLocation =
              readable.isNotEmpty ? readable : rawLocation;
        });
      } else {
        setState(() => _resolvedLocation = rawLocation);
      }
    } catch (_) {
      setState(() => _resolvedLocation = rawLocation);
    }
  }

  String _formatDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '—';

    try {
      final parsed = DateTime.parse(rawDate).toLocal();
      return DateFormat("dd MMM yyyy • hh:mm a").format(parsed);
    } catch (_) {
      return rawDate;
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reportData;

    return Scaffold(
      appBar: AppBar(title: const Text("Resolved SOS Report")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border.all(color: Colors.green),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                "This report has been viewed and cannot be edited",
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                "RESOLVED",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),

            const SizedBox(height: 24),

            _readOnlyField("Student", r['student_name']),
            _readOnlyField("Enrollment", r['enrollment_number']),
            _readOnlyField("Contact", r['contact_number']),
            _readOnlyField(
                "Location", _resolvedLocation ?? "Loading location..."),
            _readOnlyField(
                "Status", r['resolution_status'] ?? r['status']),
            _readOnlyField(
                "Resolved At", _formatDate(r['resolved_at'])),
            _readOnlyField("Remarks", r['resolution_remarks']),

            const SizedBox(height: 24),

            if (_videoController?.value.isInitialized == true)
              AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: VideoPlayer(_videoController!),
              ),

            const SizedBox(height: 24),

            if (r['guard_attachments'] != null)
              _attachmentsSection(
                List<String>.from(r['guard_attachments']),
              ),
          ],
        ),
      ),
    );
  }

  Widget _readOnlyField(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.grey,
              ),
            ),
            child: Text(
              value ?? '—',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _attachmentsSection(List<String> attachments) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Attachments",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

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
              children: attachments.map((url) {
                final lower = url.toLowerCase();

                Widget preview;

                if (lower.endsWith('.jpg') || lower.endsWith('.png')) {
                  preview = Image.network(url, fit: BoxFit.cover);
                } else if (lower.endsWith('.mp4')) {
                  preview = const Icon(
                    Icons.videocam,
                    size: 40,
                    color: Colors.blue,
                  );
                } else {
                  preview = const Icon(
                    Icons.insert_drive_file,
                    size: 40,
                    color: Colors.grey,
                  );
                }

                return InkWell(
                  onTap: () => _handleAttachmentTap(url, lower),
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
            ),
          ),
        ],
      ),
    );
  }

  void _handleAttachmentTap(String url, String lower) {
    if (lower.endsWith('.jpg') || lower.endsWith('.png')) {
      showDialog(
        context: context,
        builder: (_) => Dialog(
          child: InteractiveViewer(
            child: Image.network(url),
          ),
        ),
      );
    } else if (lower.endsWith('.mp4')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(videoUrl: url),
        ),
      );
    }
  }
}

class VideoPlayerScreen extends StatefulWidget {
  final String videoUrl;

  const VideoPlayerScreen({
    super.key,
    required this.videoUrl,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.network(widget.videoUrl)
      ..initialize().then((_) {
        if (!mounted) return;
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
    final isInitialized = _controller.value.isInitialized;
    final isPlaying = _controller.value.isPlaying;

    return Scaffold(
      appBar: AppBar(title: const Text("Video Evidence")),
      body: Center(
        child: isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const CircularProgressIndicator(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            isPlaying ? _controller.pause() : _controller.play();
          });
        },
        child: Icon(
          isPlaying ? Icons.pause : Icons.play_arrow,
        ),
      ),
    );
  }
}