/*
 * Calendar Event Model
 * ====================
 * Stores calendar events from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class CalendarEvent {
  final String id;
  final String title;
  final String? description;
  final DateTime startTime;
  final DateTime endTime;
  final String? location;
  final bool isAllDay;
  final List<EventAttendee>? attendees;
  final String? calendarName;
  final DateTime createdAt;
  final DateTime? modifiedAt;
  final bool isDeleted;

  CalendarEvent({
    required this.id,
    required this.title,
    this.description,
    required this.startTime,
    required this.endTime,
    this.location,
    required this.isAllDay,
    this.attendees,
    this.calendarName,
    required this.createdAt,
    this.modifiedAt,
    this.isDeleted = false,
  });

  factory CalendarEvent.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return CalendarEvent(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'],
      startTime: (data['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (data['endTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      location: data['location'],
      isAllDay: data['isAllDay'] ?? false,
      attendees: data['attendees'] != null
          ? (data['attendees'] as List)
              .map((e) => EventAttendee.fromMap(e))
              .toList()
          : null,
      calendarName: data['calendarName'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      modifiedAt: (data['modifiedAt'] as Timestamp?)?.toDate(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'location': location,
      'isAllDay': isAllDay,
      'attendees': attendees?.map((e) => e.toMap()).toList(),
      'calendarName': calendarName,
      'createdAt': Timestamp.fromDate(createdAt),
      'modifiedAt': modifiedAt != null ? Timestamp.fromDate(modifiedAt!) : null,
      'isDeleted': isDeleted,
    };
  }

  String get durationText {
    if (isAllDay) return 'All day';
    
    final duration = endTime.difference(startTime);
    if (duration.inHours >= 24) {
      return '${duration.inDays} days';
    }
    if (duration.inHours > 0) {
      final hours = duration.inHours;
      final mins = duration.inMinutes % 60;
      return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    }
    return '${duration.inMinutes}m';
  }

  bool get isPast => endTime.isBefore(DateTime.now());
  bool get isCurrent => 
    startTime.isBefore(DateTime.now()) && endTime.isAfter(DateTime.now());
  bool get isUpcoming => startTime.isAfter(DateTime.now());
}

class EventAttendee {
  final String name;
  final String? email;
  final AttendeeStatus status;

  EventAttendee({
    required this.name,
    this.email,
    required this.status,
  });

  factory EventAttendee.fromMap(Map<String, dynamic> map) {
    return EventAttendee(
      name: map['name'] ?? '',
      email: map['email'],
      status: AttendeeStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => AttendeeStatus.unknown,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'status': status.name,
    };
  }
}

enum AttendeeStatus { accepted, declined, tentative, unknown }
