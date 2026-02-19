/*
 * Screen Recording Model
 * ======================
 * Stores screen captures and recordings from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class ScreenRecording {
  final String id;
  final String fileUrl;
  final String thumbnailUrl;
  final RecordingType type;
  final DateTime timestamp;
  final String? appName;
  final String? packageName;
  final int duration; // in seconds (for videos)
  final int fileSize;
  final Map<String, dynamic>? metadata;

  ScreenRecording({
    required this.id,
    required this.fileUrl,
    required this.thumbnailUrl,
    required this.type,
    required this.timestamp,
    this.appName,
    this.packageName,
    this.duration = 0,
    required this.fileSize,
    this.metadata,
  });

  factory ScreenRecording.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return ScreenRecording(
      id: doc.id,
      fileUrl: data['fileUrl'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? '',
      type: RecordingType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => RecordingType.screenshot,
      ),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      appName: data['appName'],
      packageName: data['packageName'],
      duration: data['duration'] ?? 0,
      fileSize: data['fileSize'] ?? 0,
      metadata: data['metadata'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fileUrl': fileUrl,
      'thumbnailUrl': thumbnailUrl,
      'type': type.name,
      'timestamp': Timestamp.fromDate(timestamp),
      'appName': appName,
      'packageName': packageName,
      'duration': duration,
      'fileSize': fileSize,
      'metadata': metadata,
    };
  }

  String get formattedSize {
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get formattedDuration {
    if (type == RecordingType.screenshot) return '';
    final mins = duration ~/ 60;
    final secs = duration % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  bool get isScreenshot => type == RecordingType.screenshot;
  bool get isVideo => type == RecordingType.video;
  bool get isLiveStream => type == RecordingType.liveStream;
}

enum RecordingType { screenshot, video, liveStream }

/*
 * Screen Recording Settings Model
 */
class ScreenRecordingSettings {
  final bool isEnabled;
  final RecordingType type;
  final int captureInterval; // in minutes for screenshots
  final int videoDuration; // in seconds for recordings
  final List<String>? targetApps; // Only capture these apps
  final bool captureOnKeyword;
  final List<String>? keywords;

  ScreenRecordingSettings({
    required this.isEnabled,
    required this.type,
    this.captureInterval = 5,
    this.videoDuration = 30,
    this.targetApps,
    this.captureOnKeyword = false,
    this.keywords,
  });

  factory ScreenRecordingSettings.fromMap(Map<String, dynamic> map) {
    return ScreenRecordingSettings(
      isEnabled: map['isEnabled'] ?? false,
      type: RecordingType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => RecordingType.screenshot,
      ),
      captureInterval: map['captureInterval'] ?? 5,
      videoDuration: map['videoDuration'] ?? 30,
      targetApps: map['targetApps'] != null ? List<String>.from(map['targetApps']) : null,
      captureOnKeyword: map['captureOnKeyword'] ?? false,
      keywords: map['keywords'] != null ? List<String>.from(map['keywords']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isEnabled': isEnabled,
      'type': type.name,
      'captureInterval': captureInterval,
      'videoDuration': videoDuration,
      'targetApps': targetApps,
      'captureOnKeyword': captureOnKeyword,
      'keywords': keywords,
    };
  }
}
