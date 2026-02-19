/*
 * Contact Model
 * =============
 * Stores contact information from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class Contact {
  final String id;
  final String displayName;
  final List<PhoneNumber> phones;
  final List<EmailAddress> emails;
  final String? photoUrl;
  final String? company;
  final String? jobTitle;
  final String? note;
  final DateTime? birthday;
  final DateTime lastUpdated;
  final bool isDeleted;

  Contact({
    required this.id,
    required this.displayName,
    required this.phones,
    required this.emails,
    this.photoUrl,
    this.company,
    this.jobTitle,
    this.note,
    this.birthday,
    required this.lastUpdated,
    this.isDeleted = false,
  });

  factory Contact.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Handle both nested list format and flat string format from child app
    List<PhoneNumber> phones = [];
    if (data['phones'] != null && data['phones'] is List) {
      phones = (data['phones'] as List)
          .map((e) => PhoneNumber.fromMap(e))
          .toList();
    } else if (data['phoneNumber'] != null && (data['phoneNumber'] as String).isNotEmpty) {
      phones = [PhoneNumber(number: data['phoneNumber'])];
    }

    List<EmailAddress> emails = [];
    if (data['emails'] != null && data['emails'] is List) {
      emails = (data['emails'] as List)
          .map((e) => EmailAddress.fromMap(e))
          .toList();
    } else if (data['email'] != null && (data['email'] as String).isNotEmpty) {
      emails = [EmailAddress(address: data['email'])];
    }

    return Contact(
      id: doc.id,
      displayName: data['displayName'] ?? data['name'] ?? '',
      phones: phones,
      emails: emails,
      photoUrl: data['photoUrl'],
      company: data['company'],
      jobTitle: data['jobTitle'],
      note: data['note'],
      birthday: data['birthday'] != null
          ? DateTime.tryParse(data['birthday'])
          : null,
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'phones': phones.map((e) => e.toMap()).toList(),
      'emails': emails.map((e) => e.toMap()).toList(),
      'photoUrl': photoUrl,
      'company': company,
      'jobTitle': jobTitle,
      'note': note,
      'birthday': birthday?.toIso8601String(),
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'isDeleted': isDeleted,
    };
  }

  String get primaryPhone => phones.isNotEmpty ? phones.first.number : '';
  String get primaryEmail => emails.isNotEmpty ? emails.first.address : '';
}

class PhoneNumber {
  final String number;
  final String? label; // mobile, home, work, etc.

  PhoneNumber({
    required this.number,
    this.label,
  });

  factory PhoneNumber.fromMap(Map<String, dynamic> map) {
    return PhoneNumber(
      number: map['number'] ?? '',
      label: map['label'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'number': number,
      'label': label,
    };
  }
}

class EmailAddress {
  final String address;
  final String? label; // home, work, etc.

  EmailAddress({
    required this.address,
    this.label,
  });

  factory EmailAddress.fromMap(Map<String, dynamic> map) {
    return EmailAddress(
      address: map['address'] ?? '',
      label: map['label'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'address': address,
      'label': label,
    };
  }
}
