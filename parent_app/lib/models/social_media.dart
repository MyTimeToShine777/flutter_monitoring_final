/*
 * Social Media Message Model
 * ==========================
 * Stores messages from social media apps
 */

import 'package:cloud_firestore/cloud_firestore.dart';

class SocialMediaMessage {
  final String id;
  final String platform; // whatsapp, facebook, instagram, snapchat, etc.
  final String senderId;
  final String? senderName;
  final String? senderPhoto;
  final String conversationId;
  final String content;
  final List<MessageAttachment>? attachments;
  final DateTime timestamp;
  final bool isOutgoing;
  final bool isDeleted;
  final MessageType type;

  SocialMediaMessage({
    required this.id,
    required this.platform,
    required this.senderId,
    this.senderName,
    this.senderPhoto,
    required this.conversationId,
    required this.content,
    this.attachments,
    required this.timestamp,
    required this.isOutgoing,
    this.isDeleted = false,
    this.type = MessageType.text,
  });

  factory SocialMediaMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return SocialMediaMessage(
      id: doc.id,
      platform: data['platform'] ?? 'unknown',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'],
      senderPhoto: data['senderPhoto'],
      conversationId: data['conversationId'] ?? '',
      content: data['content'] ?? '',
      attachments: data['attachments'] != null
          ? (data['attachments'] as List)
              .map((e) => MessageAttachment.fromMap(e))
              .toList()
          : null,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isOutgoing: data['isOutgoing'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
      type: MessageType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => MessageType.text,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'platform': platform,
      'senderId': senderId,
      'senderName': senderName,
      'senderPhoto': senderPhoto,
      'conversationId': conversationId,
      'content': content,
      'attachments': attachments?.map((e) => e.toMap()).toList(),
      'timestamp': Timestamp.fromDate(timestamp),
      'isOutgoing': isOutgoing,
      'isDeleted': isDeleted,
      'type': type.name,
    };
  }

  String get platformDisplayName {
    switch (platform.toLowerCase()) {
      case 'whatsapp':
        return 'WhatsApp';
      case 'facebook':
      case 'messenger':
        return 'Facebook Messenger';
      case 'instagram':
        return 'Instagram';
      case 'snapchat':
        return 'Snapchat';
      case 'telegram':
        return 'Telegram';
      case 'tiktok':
        return 'TikTok';
      case 'discord':
        return 'Discord';
      case 'viber':
        return 'Viber';
      case 'line':
        return 'LINE';
      case 'kik':
        return 'Kik';
      case 'tinder':
        return 'Tinder';
      case 'chatgpt':
        return 'ChatGPT';
      case 'gemini':
        return 'Gemini';
      default:
        return platform;
    }
  }

  String get displaySender => senderName ?? senderId;
}

enum MessageType {
  text,
  image,
  video,
  audio,
  document,
  location,
  contact,
  sticker
}

class MessageAttachment {
  final String fileName;
  final String fileUrl;
  final String mimeType;
  final int fileSize;

  MessageAttachment({
    required this.fileName,
    required this.fileUrl,
    required this.mimeType,
    required this.fileSize,
  });

  factory MessageAttachment.fromMap(Map<String, dynamic> map) {
    return MessageAttachment(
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
}

/*
 * Social Media Conversation Model
 */
class SocialMediaConversation {
  final String id;
  final String platform;
  final String participantId;
  final String? participantName;
  final String? participantPhoto;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final int totalMessages;

  SocialMediaConversation({
    required this.id,
    required this.platform,
    required this.participantId,
    this.participantName,
    this.participantPhoto,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.unreadCount,
    required this.totalMessages,
  });

  factory SocialMediaConversation.fromMap(Map<String, dynamic> map) {
    return SocialMediaConversation(
      id: map['id'] ?? '',
      platform: map['platform'] ?? 'unknown',
      participantId: map['participantId'] ?? '',
      participantName: map['participantName'],
      participantPhoto: map['participantPhoto'],
      lastMessage: map['lastMessage'] ?? '',
      lastMessageTime:
          (map['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      unreadCount: map['unreadCount'] ?? 0,
      totalMessages: map['totalMessages'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'platform': platform,
      'participantId': participantId,
      'participantName': participantName,
      'participantPhoto': participantPhoto,
      'lastMessage': lastMessage,
      'lastMessageTime': Timestamp.fromDate(lastMessageTime),
      'unreadCount': unreadCount,
      'totalMessages': totalMessages,
    };
  }

  String get displayName => participantName ?? participantId;

  String get platformDisplayName {
    switch (platform.toLowerCase()) {
      case 'whatsapp':
        return 'WhatsApp';
      case 'facebook':
      case 'messenger':
        return 'Facebook Messenger';
      case 'instagram':
        return 'Instagram';
      case 'snapchat':
        return 'Snapchat';
      case 'telegram':
        return 'Telegram';
      case 'tiktok':
        return 'TikTok';
      case 'discord':
        return 'Discord';
      case 'viber':
        return 'Viber';
      case 'line':
        return 'LINE';
      case 'tinder':
        return 'Tinder';
      default:
        return platform;
    }
  }
}
