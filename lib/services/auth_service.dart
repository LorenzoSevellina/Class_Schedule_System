import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../database/database_helper.dart';
import '../models/user_model.dart';

class AuthService {
  static final AuthService instance = AuthService._init();
  AuthService._init();

  UserModel? currentUser;

  String hashpassword(String plainPassword) {
    final bytes = utf8.encode(plainPassword);
    return sha256.convert(bytes).toString();
  }

  Future<UserModel?> login(String username, String plainPassword) async {
    final db = await DatabaseHelper.instance.database;
    final hashed = hashpassword(plainPassword);
  
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username.trim(), hashed],
    );

    if (result.isNotEmpty) {
      currentUser = UserModel.fromMap(result.first);
      return currentUser;
    }
    return null;
  }

  Future<bool> changePassword({
    required int userId,
    required String currentPlainPassword,
    required String newPlainPassword,
  }) async{
    final db = await DatabaseHelper.instance.database;
    final currentHash = hashpassword(currentPlainPassword);

    final check = await db.query(
      'users',
      where: 'user_id = ? AND password = ?',
      whereArgs: [userId, currentHash],
    );
    
    if (check.isEmpty) return false;

    final newHash = hashpassword(newPlainPassword);
    await db.update(
      'users',
      {'password': newHash},
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    if (currentUser != null && currentUser!.userId == userId){
      currentUser = currentUser!.copyWith(password: newHash);
    }
    return true;
  }

  void logout(){
    currentUser = null;
  }
}