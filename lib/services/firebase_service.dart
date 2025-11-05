import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference
  CollectionReference get _usersCollection => _firestore.collection('users');

  // Add user
  Future<String> addUser(UserModel user) async {
    try {
      DocumentReference docRef = await _usersCollection.add(user.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Error adding user: $e');
    }
  }

  // Get all users
  Stream<List<UserModel>> getUsers() {
    return _usersCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return UserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  // Get user by ID
  Future<UserModel?> getUserById(String id) async {
    try {
      DocumentSnapshot doc = await _usersCollection.doc(id).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting user: $e');
    }
  }

  // Update user
  Future<void> updateUser(String id, UserModel user) async {
    try {
      await _usersCollection.doc(id).update(user.toMap());
    } catch (e) {
      throw Exception('Error updating user: $e');
    }
  }

  // Delete user
  Future<void> deleteUser(String id) async {
    try {
      await _usersCollection.doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting user: $e');
    }
  }
}
