/*
 * Browser History Model
 * =====================
 * Stores web browsing history from monitored device
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class BrowserHistoryEntry {
  final String id;
  final String url;
  final String title;
  final DateTime visitTime;
  final int visitCount;
  final bool isDeleted;
  final String browser; // chrome, firefox, samsung, etc.
  final String? faviconUrl;

  BrowserHistoryEntry({
    required this.id,
    required this.url,
    required this.title,
    required this.visitTime,
    required this.visitCount,
    this.isDeleted = false,
    required this.browser,
    this.faviconUrl,
  });

  factory BrowserHistoryEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return BrowserHistoryEntry(
      id: doc.id,
      url: data['url'] ?? '',
      title: data['title'] ?? '',
      visitTime: (data['visitTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      visitCount: data['visitCount'] ?? 1,
      isDeleted: data['isDeleted'] ?? false,
      browser: data['browser'] ?? 'Unknown',
      faviconUrl: data['faviconUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'title': title,
      'visitTime': Timestamp.fromDate(visitTime),
      'visitCount': visitCount,
      'isDeleted': isDeleted,
      'browser': browser,
      'faviconUrl': faviconUrl,
    };
  }

  String get domain {
    try {
      final uri = Uri.parse(url);
      return uri.host;
    } catch (e) {
      return url;
    }
  }

  String get shortUrl {
    if (url.length > 60) {
      return '${url.substring(0, 57)}...';
    }
    return url;
  }
}

/*
 * Bookmark Model
 */
class Bookmark {
  final String id;
  final String url;
  final String title;
  final DateTime createdAt;
  final String? folder;
  final String browser;

  Bookmark({
    required this.id,
    required this.url,
    required this.title,
    required this.createdAt,
    this.folder,
    required this.browser,
  });

  factory Bookmark.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Bookmark(
      id: doc.id,
      url: data['url'] ?? '',
      title: data['title'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      folder: data['folder'],
      browser: data['browser'] ?? 'Unknown',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'title': title,
      'createdAt': Timestamp.fromDate(createdAt),
      'folder': folder,
      'browser': browser,
    };
  }
}

/*
 * Blocked Website Model
 */
class BlockedWebsite {
  final String id;
  final String url;
  final String? category;
  final DateTime blockedAt;
  final bool isActive;

  BlockedWebsite({
    required this.id,
    required this.url,
    this.category,
    required this.blockedAt,
    required this.isActive,
  });

  factory BlockedWebsite.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return BlockedWebsite(
      id: doc.id,
      url: data['url'] ?? '',
      category: data['category'],
      blockedAt: (data['blockedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'category': category,
      'blockedAt': Timestamp.fromDate(blockedAt),
      'isActive': isActive,
    };
  }
}
