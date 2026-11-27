
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Registrasi siswa
  Future<UserCredential> registerStudent({
    required String name,
    required String email,
    required String password,
    required String studentClass,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    try {
      await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'uid': credential.user!.uid,
        'name': name.trim(),
        'email': email.trim(),
        'role': 'siswa',
        'studentClass': studentClass.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      return credential;
    } catch (e) {
      await credential.user?.delete();
      rethrow;
    }
  }

  // Login
  Future<UserCredential> login({
    required String email,
    required String password,
    required String selectedRole,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    try {
      final document = await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      if (!document.exists) {
        throw Exception('Data pengguna tidak ditemukan.');
      }

      final data = document.data()!;

      if (data['role'] != selectedRole.toLowerCase()) {
        throw Exception('Jenis akun tidak sesuai.');
      }

      return credential;
    } catch (e) {
      await _auth.signOut();
      rethrow;
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Mendapatkan pengguna aktif
  User? get currentUser => _auth.currentUser;
}
