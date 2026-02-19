/*
 * Media File Model
 * ================
 * Stores photos, videos, and audio files from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class MediaFile {
  final String id;
  final String fileName;
  final String fileUrl;
  final String thumbnailUrl;
  final MediaType type;
  final int fileSize;
  final DateTime createdAt;
  final DateTime? modifiedAt;
  final String? mimeType;
  final Map<String, dynamic>? metadata; // width, height, duration, etc.
  final bool isDeleted;
  final String? albumName;
  final GeoPoint? location; // GPS coordinates where photo was taken

  MediaFile({
    required this.id,
    required this.fileName,
    required this.fileUrl,
    required this.thumbnailUrl,
    required this.type,
    required this.fileSize,
    required this.createdAt,
    this.modifiedAt,
    this.mimeType,
    this.metadata,
    this.isDeleted = false,
    this.albumName,
    this.location,
  });

  factory MediaFile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return MediaFile(
      id: doc.id,
      fileName: data['fileName'] ?? '',
      fileUrl: data['fileUrl'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? data['fileUrl'] ?? '',
      type: MediaType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => MediaType.image,
      ),
      fileSize: data['fileSize'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      modifiedAt: (data['modifiedAt'] as Timestamp?)?.toDate(),
      mimeType: data['mimeType'],
      metadata: data['metadata'],
      isDeleted: data['isDeleted'] ?? false,
      albumName: data['albumName'],
      location: data['location'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fileName': fileName,
      'fileUrl': fileUrl,
      'thumbnailUrl': thumbnailUrl,
      'type': type.name,
      'fileSize': fileSize,
      'createdAt': Timestamp.fromDate(createdAt),
      'modifiedAt': modifiedAt != null ? Timestamp.fromDate(modifiedAt!) : null,
      'mimeType': mimeType,
      'metadata': metadata,
      'isDeleted': isDeleted,
      'albumName': albumName,
      'location': location,
    };
  }

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    if (fileSize < 1024 * 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  int? get width => metadata?['width'];
  int? get height => metadata?['height'];
  int? get duration => metadata?['duration']; // in seconds for videos/audio

  bool get isImage => type == MediaType.image;
  bool get isVideo => type == MediaType.video;
  bool get isAudio => type == MediaType.audio;
}

enum MediaType { image, video, audio, document }

/*
 * Media Album Model
 */
class MediaAlbum {
  final String id;
  final String name;
  final int itemCount;
  final String? coverPhotoUrl;
  final DateTime lastModified;

  MediaAlbum({
    required this.id,
    required this.name,
    required this.itemCount,
    this.coverPhotoUrl,
    required this.lastModified,
  });

  factory MediaAlbum.fromMap(Map<String, dynamic> map) {
    return MediaAlbum(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      itemCount: map['itemCount'] ?? 0,
      coverPhotoUrl: map['coverPhotoUrl'],
      lastModified: (map['lastModified'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'itemCount': itemCount,
      'coverPhotoUrl': coverPhotoUrl,
      'lastModified': Timestamp.fromDate(lastModified),
    };
  }
}
