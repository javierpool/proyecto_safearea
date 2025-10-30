import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class ChatService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<QuerySnapshot> messagesStream() {
    return _firestore
        .collection('chats')
        .doc('global')
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }

  Future<String?> sendMessage({
    required String userId,
    required String userName,
    required String text,
  }) async {
    try {
      if (text.trim().isEmpty) return null;
      final doc = _firestore
          .collection('chats')
          .doc('global')
          .collection('messages')
          .doc();
      await doc.set({
        'id': doc.id,
        'userId': userId,
        'userName': userName,
        'text': text.trim(),
        'createdAt': DateTime.now().toIso8601String(),
      });
      return null;
    } catch (e) {
      return 'Error al enviar mensaje: $e';
    }
  }

  Future<String?> reportMessage({required String messageId}) async {
    try {
      await _firestore
          .collection('chats')
          .doc('global')
          .collection('messages')
          .doc(messageId)
          .set({'reported': true}, SetOptions(merge: true));
      return null;
    } catch (e) {
      return 'Error al reportar mensaje: $e';
    }
  }
}


