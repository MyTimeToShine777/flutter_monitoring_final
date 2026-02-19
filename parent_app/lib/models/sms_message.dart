/*
 * SMS Message Model
 * =================
 * Stores SMS/MMS message data from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class SmsMessage {
  final String id;
  final String threadId;
  final String address; // Phone number
  final String? contactName;
  final String body;
  final DateTime date;
  final SmsType type; // sent, received, draft
  final bool isRead;
  final bool isDeleted;
  final DateTime? deletedAt;
  final List<SmsAttachment>? attachments;

  SmsMessage({
    required this.id,
    required this.threadId,
    required this.address,
    this.contactName,
    required this.body,
    required this.date,
    required this.type,
    required this.isRead,
    this.isDeleted = false,
    this.deletedAt,
    this.attachments,
  });

  factory SmsMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return SmsMessage(
      id: doc.id,
      threadId: data['threadId'] ?? '',
      address: data['address'] ?? '',
      contactName: data['contactName'],
      body: data['body'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      type: SmsType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => SmsType.received,
      ),
      isRead: data['isRead'] ?? true,
      isDeleted: data['isDeleted'] ?? false,
      deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
      attachments: data['attachments'] != null
          ? (data['attachments'] as List)
              .map((e) => SmsAttachment.fromMap(e))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'threadId': threadId,
      'address': address,
      'contactName': contactName,
      'body': body,
      'date': Timestamp.fromDate(date),
      'type': type.name,
      'isRead': isRead,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'attachments': attachments?.map((e) => e.toMap()).toList(),
    };
  }

  String get formattedAddress {
    if (contactName != null && contactName!.isNotEmpty) {
      return contactName!;
    }
    return address;
  }
}

enum SmsType { sent, received, draft, outbox, failed, queued }

class SmsAttachment {
  final String fileName;
  final String fileUrl;
  final String mimeType;
  final int fileSize;

  SmsAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.mimeType,
    required this.fileSize,
  });

  factory SmsAttachment.fromMap(Map<String, dynamic> map) {
    return SmsAttachment(
      fileName: map['fileName'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      mimeType: map['mimeType'] ?? '',
      fileSize: map['fileSize'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fileName': fileName,
      'fileUrl': fileUrl,
      'mimeType': mimeType,
      'fileSize': fileSize,
    };
  }

  bool get isImage => mimeType.startsWith('image/');
  bool get isVideo => mimeType.startsWith('video/');
  bool get isAudio => mimeType.startsWith('audio/');
}

/*
 * SMS Thread Model
 * Groups messages by conversation
 */
class SmsThread {
  final String threadId;
  final String address;
  final String? contactName;
  final String lastMessage;
  final DateTime lastMessageDate;
  final int messageCount;
  final int unreadCount;
  final String? contactPhoto;

  SmsThread({
    required this.threadId,
    required this.address,
    this.contactName,
    required this.lastMessage,
    required this.lastMessageDate,
    required this.messageCount,
    required this.unreadCount,
    this.contactPhoto,
  });

  factory SmsThread.fromMap(Map<String, dynamic> map) {
    return SmsThread(
      threadId: map['threadId'] ?? '',
      address: map['address'] ?? '',
      contactName: map['contactName'],
      lastMessage: map['lastMessage'] ?? '',
      lastMessageDate: (map['lastMessageDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      messageCount: map['messageCount'] ?? 0,
      unreadCount: map['unreadCount'] ?? 0,
      contactPhoto: map['contactPhoto'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'threadId': threadId,
      'address': address,
      'contactName': contactName,
      'lastMessage': lastMessage,
      'lastMessageDate': Timestamp.fromDate(lastMessageDate),
      'messageCount': messageCount,
      'unreadCount': unreadCount,
      'contactPhoto': contactPhoto,
    };
  }

  String get displayName => contactName ?? address;
}
