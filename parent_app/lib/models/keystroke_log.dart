/*
 * Keystroke Log Model
 * ===================
 * Stores keylogger data from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class KeystrokeLog {
  final String id;
  final String appName;
  final String packageName;
  final String text;
  final DateTime timestamp;
  final String? windowTitle;
  final String? fieldName; // e.g., "search", "message", "password"

  KeystrokeLog({
    required this.id,
    required this.appName,
    required this.packageName,
    required this.text,
    required this.timestamp,
    this.windowTitle,
    this.fieldName,
  });

  factory KeystrokeLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return KeystrokeLog(
      id: doc.id,
      appName: data['appName'] ?? 'Unknown',
      packageName: data['packageName'] ?? '',
      text: data['text'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      windowTitle: data['windowTitle'],
      fieldName: data['fieldName'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'appName': appName,
      'packageName': packageName,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'windowTitle': windowTitle,
      'fieldName': fieldName,
    };
  }

  bool get containsPassword =>
      (fieldName?.toLowerCase().contains('password') ?? false) ||
      (fieldName?.toLowerCase().contains('pass') ?? false);

  bool get isSearchQuery =>
      fieldName?.toLowerCase().contains('search') ??
      false ||
          packageName.contains('browser') ||
          appName.toLowerCase().contains('chrome');
}

/*
 * Keyword Alert Model
 */
class KeywordAlert {
  final String id;
  final String keyword;
  final String? category; // drugs, violence, bullying, etc.
  final bool isActive;
  final DateTime createdAt;
  final int triggerCount;
  final DateTime? lastTriggered;

  KeywordAlert({
    required this.id,
    required this.keyword,
    this.category,
    required this.isActive,
    required this.createdAt,
    this.triggerCount = 0,
    this.lastTriggered,
  });

  factory KeywordAlert.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return KeywordAlert(
      id: doc.id,
      keyword: data['keyword'] ?? '',
      category: data['category'],
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      triggerCount: data['triggerCount'] ?? 0,
      lastTriggered: (data['lastTriggered'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'keyword': keyword,
      'category': category,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'triggerCount': triggerCount,
      'lastTriggered':
          lastTriggered != null ? Timestamp.fromDate(lastTriggered!) : null,
    };
  }
}

/*
 * Alert Trigger Model
 */
class AlertTrigger {
  final String id;
  final String keywordId;
  final String keyword;
  final String matchedText;
  final String appName;
  final DateTime triggeredAt;
  final bool isRead;

  AlertTrigger({
    required this.id,
    required this.keywordId,
    required this.keyword,
    required this.matchedText,
    required this.appName,
    required this.triggeredAt,
    this.isRead = false,
  });

  factory AlertTrigger.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return AlertTrigger(
      id: doc.id,
      keywordId: data['keywordId'] ?? '',
      keyword: data['keyword'] ?? '',
      matchedText: data['matchedText'] ?? '',
      appName: data['appName'] ?? '',
      triggeredAt:
          (data['triggeredAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'keywordId': keywordId,
      'keyword': keyword,
      'matchedText': matchedText,
      'appName': appName,
      'triggeredAt': Timestamp.fromDate(triggeredAt),
      'isRead': isRead,
    };
  }
}
