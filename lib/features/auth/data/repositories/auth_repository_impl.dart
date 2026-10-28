Read file /Users/kunalgharate/ReadBuddy/read-buddy-app/lib/features/auth/data/repositories/auth_repository_impl.dart, lines 1-93
1: import 'package:flutter/foundation.dart';
2: import 'package:injectable/injectable.dart';
3: import '../../domain/repositories/auth_repository.dart';
4: import '../remotesource/auth_remote_data_source.dart';
5: import 'package:read_buddy_app/features/auth/domain/entities/app_user.dart';
6: 
7: @Injectable(as: AuthRepository)
8: class AuthRepositoryImpl implements AuthRepository {
9:   final AuthRemoteDataSource remoteDataSource;
10: 
11:   AuthRepositoryImpl(this.remoteDataSource);
12: 
13:   @override
14:   Future<AppUser> signIn({
15:     required String email,
16:     required String password,
17:   }) async {
18:     try {
19:       return await remoteDataSource.signIn(email: email, password: password);
20:     } catch (e) {
21:       rethrow;
22:     }
23:   }
24: 
25:   @override
26:   Future<AppUser> signInUsingGoogle({required String token}) {
27:     return remoteDataSource.signInWithGoogle(token: token);
28:   }
29: 
30:   @override
31:   Future<AppUser> registerUser(Map<String, dynamic> data) async {
32:     try {
33:       return await remoteDataSource.registerUser(data);
34:     } catch (e) {
35:       rethrow;
36:     }
37:   }
38: 
39:   @override
40:   Future<AppUser> verifyEmail(String email, String code) async {
41:     try {
42:       return await remoteDataSource.verifyEmail(email, code);
43:     } catch (e) {
44:       rethrow;
45:     }
46:   }
47: 
48:   @override
49:   Future<void> resendRegisterOtp(String email) async {
50:     if (kDebugMode) {
51:       print('📦 AuthRepository: Resending register OTP to $email');
52:     }
53:     try {
54:       await remoteDataSource.resendRegisterOtp(email);
55:     } catch (e) {
56:       rethrow;
57:     }
58:   }
59: 
60:   @override
61:   Future<void> sendOtp(String email) async {
62:     if (kDebugMode) print('📦 AuthRepository: Sending OTP to $email');
63:     try {
64:       await remoteDataSource.sendOtp(email);
65:     } catch (e) {
66:       rethrow;
67:     }
68:   }
69: 
70:   @override
71:   Future<void> verifyResetOtp(String email, String otp) async {
72:     if (kDebugMode) print('📦 AuthRepository: Verifying OTP for $email');
73:     try {
74:       await remoteDataSource.verifyResetOtp(email, otp);
75:     } catch (e) {
76:       rethrow;
77:     }
78:   }
79: 
80:   @override
81:   Future<void> changePassword(
82:     String email,
83:     String code,
84:     String newPassword,
85:   ) async {
86:     if (kDebugMode) print('📦 AuthRepository: Changing password for $email');
87:     try {
88:       await remoteDataSource.changePassword(email, code, newPassword);
89:     } catch (e) {
90:       rethrow;
91:     }
92:   }
93: }