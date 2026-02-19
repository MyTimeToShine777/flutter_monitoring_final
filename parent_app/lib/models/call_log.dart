/*
 * Call Log Model
 * ==============
 * Stores call history from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class CallLogEntry {
  final String id;
  final String phoneNumber;
  final String? contactName;
  final CallType type;
  final int duration; // in seconds
  final DateTime timestamp;
  final bool isDeleted;
  final DateTime? deletedAt;

  CallLogEntry({
    required this.id,
    required this.phoneNumber,
    this.contactName,
    required this.type,
    required this.duration,
    required this.timestamp,
    this.isDeleted = false,
    this.deletedAt,
  });

  factory CallLogEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return CallLogEntry(
      id: doc.id,
      phoneNumber: data['phoneNumber'] ?? '',
      contactName: data['contactName'],
      type: CallType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => CallType.missed,
      ),
      duration: data['duration'] ?? 0,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
      deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'phoneNumber': phoneNumber,
      'contactName': contactName,
      'type': type.name,
      'duration': duration,
      'timestamp': Timestamp.fromDate(timestamp),
      'isDeleted': isDeleted,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
    };
  }

  String get formattedDuration {
    if (duration < 60) {
      return '${duration}s';
    }
    final minutes = duration ~/ 60;
    final seconds = duration % 60;
    if (minutes < 60) {
      return seconds > 0 ? '${minutes}m ${seconds}s' : '${minutes}m';
    }
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return '${hours}h ${mins}m';
  }

  String get displayName => contactName ?? phoneNumber;

  String get typeLabel {
    switch (type) {
      case CallType.incoming:
        return 'Incoming';
      case CallType.outgoing:
        return 'Outgoing';
      case CallType.missed:
        return 'Missed';
      case CallType.rejected:
        return 'Rejected';
      case CallType.blocked:
        return 'Blocked';
      case CallType.voicemail:
        return 'Voicemail';
    }
  }
}

enum CallType { incoming, outgoing, missed, rejected, blocked, voicemail }

/*
 * Call Statistics Model
 */
class CallStatistics {
  final int totalCalls;
  final int incomingCalls;
  final int outgoingCalls;
  final int missedCalls;
  final int totalDuration;
  final Map<String, int> callsByContact;
  final Map<String, int> callsByHour;

  CallStatistics({
    required this.totalCalls,
    required this.incomingCalls,
    required this.outgoingCalls,
    required this.missedCalls,
    required this.totalDuration,
    required this.callsByContact,
    required this.callsByHour,
  });

  factory CallStatistics.fromCallLogs(List<CallLogEntry> logs) {
    final incoming = logs.where((l) => l.type == CallType.incoming).length;
    final outgoing = logs.where((l) => l.type == CallType.outgoing).length;
    final missed = logs.where((l) => l.type == CallType.missed).length;
    
    final duration = logs
        .where((l) => l.type == CallType.incoming || l.type == CallType.outgoing)
        .fold<int>(0, (sum, l) => sum + l.duration);

    final byContact = <String, int>{};
    final byHour = <String, int>{};

    for (final log in logs) {
      byContact[log.displayName] = (byContact[log.displayName] ?? 0) + 1;
      final hour = log.timestamp.hour.toString().padLeft(2, '0');
      byHour[hour] = (byHour[hour] ?? 0) + 1;
    }

    return CallStatistics(
      totalCalls: logs.length,
      incomingCalls: incoming,
      outgoingCalls: outgoing,
      missedCalls: missed,
      totalDuration: duration,
      callsByContact: byContact,
      callsByHour: byHour,
    );
  }
}
