/*
 * Email Model
 * ===========
 * Stores email data from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class Email {
  final String id;
  final String from;
  final List<String> to;
  final List<String>? cc;
  final List<String>? bcc;
  final String subject;
  final String body;
  final DateTime timestamp;
  final bool isRead;
  final List<EmailAttachment>? attachments;
  final String account; // gmail, outlook, etc.
  final bool isIncoming;
  final bool isDeleted;

  Email({
    required this.id,
    required this.from,
    required this.to,
    this.cc,
    this.bcc,
    required this.subject,
    required this.body,
    required this.timestamp,
    required this.isRead,
    this.attachments,
    required this.account,
    required this.isIncoming,
    this.isDeleted = false,
  });

  factory Email.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Email(
      id: doc.id,
      from: data['from'] ?? '',
      to: data['to'] != null ? List<String>.from(data['to']) : [],
      cc: data['cc'] != null ? List<String>.from(data['cc']) : null,
      bcc: data['bcc'] != null ? List<String>.from(data['bcc']) : null,
      subject: data['subject'] ?? '',
      body: data['body'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] ?? true,
      attachments: data['attachments'] != null
          ? (data['attachments'] as List)
              .map((e) => EmailAttachment.fromMap(e))
              .toList()
          : null,
      account: data['account'] ?? 'Unknown',
      isIncoming: data['isIncoming'] ?? true,
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'from': from,
      'to': to,
      'cc': cc,
      'bcc': bcc,
      'subject': subject,
      'body': body,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'attachments': attachments?.map((e) => e.toMap()).toList(),
      'account': account,
      'isIncoming': isIncoming,
      'isDeleted': isDeleted,
    };
  }

  String get shortSubject {
    if (subject.length > 50) {
      return '${subject.substring(0, 47)}...';
    }
    return subject.isEmpty ? '(No subject)' : subject;
  }

  String get shortBody {
    final plainText = body.replaceAll(RegExp(r'<[^>]*>'), '');
    if (plainText.length > 100) {
      return '${plainText.substring(0, 97)}...';
    }
    return plainText;
  }

  bool get hasAttachments => attachments != null && attachments!.isNotEmpty;
}

class EmailAttachment {
  final String fileName;
  final String fileUrl;
  final String mimeType;
  final int fileSize;

  EmailAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.mimeType,
    required this.fileSize,
  });

  factory EmailAttachment.fromMap(Map<String, dynamic> map) {
    return EmailAttachment(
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

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
