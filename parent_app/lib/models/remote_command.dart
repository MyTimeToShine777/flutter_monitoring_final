/*
 * Remote Command Model
 * ====================
 * Stores remote commands sent to monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class RemoteCommand {
  final String id;
  final CommandType type;
  final Map<String, dynamic> data;
  final CommandStatus status;
  final DateTime createdAt;
  final DateTime? executedAt;
  final Map<String, dynamic>? result;
  final String? errorMessage;

  RemoteCommand({
    required this.id,
    required this.type,
    required this.data,
    required this.status,
    required this.createdAt,
    this.executedAt,
    this.result,
    this.errorMessage,
  });

  factory RemoteCommand.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return RemoteCommand(
      id: doc.id,
      type: CommandType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => CommandType.unknown,
      ),
      data: data['data'] ?? {},
      status: CommandStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => CommandStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      executedAt: (data['executedAt'] as Timestamp?)?.toDate(),
      result: data['result'],
      errorMessage: data['errorMessage'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'data': data,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'executedAt': executedAt != null ? Timestamp.fromDate(executedAt!) : null,
      'result': result,
      'errorMessage': errorMessage,
    };
  }

  String get displayName {
    switch (type) {
      case CommandType.lockDevice:
        return 'Lock Device';
      case CommandType.wipeData:
        return 'Wipe Data';
      case CommandType.takePhoto:
        return 'Take Photo';
      case CommandType.recordAudio:
        return 'Record Audio';
      case CommandType.startScreenStream:
        return 'Start Screen Stream';
      case CommandType.stopScreenStream:
        return 'Stop Screen Stream';
      case CommandType.blockApp:
        return 'Block App';
      case CommandType.unblockApp:
        return 'Unblock App';
      case CommandType.blockWebsite:
        return 'Block Website';
      case CommandType.unblockWebsite:
        return 'Unblock Website';
      case CommandType.blockWiFi:
        return 'Block WiFi';
      case CommandType.unblockWiFi:
        return 'Unblock WiFi';
      case CommandType.restartDevice:
        return 'Restart Device';
      case CommandType.updateLocation:
        return 'Update Location';
      case CommandType.enableKeylogger:
        return 'Enable Keylogger';
      case CommandType.disableKeylogger:
        return 'Disable Keylogger';
      case CommandType.takeScreenshot:
        return 'Take Screenshot';
      case CommandType.recordScreen:
        return 'Record Screen';
      case CommandType.hideApp:
        return 'Hide App';
      case CommandType.showApp:
        return 'Show App';
      case CommandType.ringDevice:
        return 'Ring Device';
      case CommandType.sendMessage:
        return 'Send Message';
      case CommandType.syncData:
        return 'Sync Data';
      case CommandType.unknown:
        return 'Unknown Command';
    }
  }
}

enum CommandType {
  lockDevice,
  wipeData,
  takePhoto,
  recordAudio,
  startScreenStream,
  stopScreenStream,
  blockApp,
  unblockApp,
  blockWebsite,
  unblockWebsite,
  blockWiFi,
  unblockWiFi,
  restartDevice,
  updateLocation,
  enableKeylogger,
  disableKeylogger,
  takeScreenshot,
  recordScreen,
  hideApp,
  showApp,
  ringDevice,
  sendMessage,
  syncData,
  unknown,
}

enum CommandStatus { pending, executing, completed, failed }

/*
 * Remote Photo Model
 */
class RemotePhoto {
  final String id;
  final String fileUrl;
  final PhotoSource source;
  final DateTime capturedAt;
  final String? cameraType; // front, back
  final GeoPoint? location;

  RemotePhoto({
    required this.id,
    required this.fileUrl,
    required this.source,
    required this.capturedAt,
    this.cameraType,
    this.location,
  });

  factory RemotePhoto.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return RemotePhoto(
      id: doc.id,
      fileUrl: data['fileUrl'] ?? '',
      source: PhotoSource.values.firstWhere(
        (e) => e.name == data['source'],
        orElse: () => PhotoSource.camera,
      ),
      capturedAt: (data['capturedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      cameraType: data['cameraType'],
      location: data['location'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fileUrl': fileUrl,
      'source': source.name,
      'capturedAt': Timestamp.fromDate(capturedAt),
      'cameraType': cameraType,
      'location': location,
    };
  }
}

enum PhotoSource { camera, screenshot }

/*
 * Audio Recording Model
 */
class AudioRecording {
  final String id;
  final String fileUrl;
  final AudioSource source;
  final DateTime startedAt;
  final int duration; // in seconds
  final int fileSize;

  AudioRecording({
    required this.id,
    required this.fileUrl,
    required this.source,
    required this.startedAt,
    required this.duration,
    required this.fileSize,
  });

  factory AudioRecording.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return AudioRecording(
      id: doc.id,
      fileUrl: data['fileUrl'] ?? '',
      source: AudioSource.values.firstWhere(
        (e) => e.name == data['source'],
        orElse: () => AudioSource.ambient,
      ),
      startedAt: (data['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      duration: data['duration'] ?? 0,
      fileSize: data['fileSize'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fileUrl': fileUrl,
      'source': source.name,
      'startedAt': Timestamp.fromDate(startedAt),
      'duration': duration,
      'fileSize': fileSize,
    };
  }

  String get formattedDuration {
    final mins = duration ~/ 60;
    final secs = duration % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}

enum AudioSource { ambient, call }
