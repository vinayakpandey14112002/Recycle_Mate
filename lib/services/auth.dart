import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_green/pages/bottomnav.dart';
import 'package:flutter_green/services/shared_pref.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../pages/home.dart';
import 'database.dart';

class AuthMethods {
  signInWithGoogle(BuildContext context) async {
    try {
      final FirebaseAuth firebaseAuth = FirebaseAuth.instance;

      // ✅ Set up GoogleSignIn with Web clientId if on web
      final GoogleSignIn googleSignIn = GoogleSignIn(
        clientId: kIsWeb
            ? "556017815286-btafa3uickda1pi4556ibbbtgb6m3294.apps.googleusercontent.com"
            : null,
        scopes: ['email', 'profile'],
      );

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      // ❌ If user canceled the sign-in
      if (googleUser == null) return;

      final GoogleSignInAuthentication googleSignInAuthentication =
      await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleSignInAuthentication.idToken,
        accessToken: googleSignInAuthentication.accessToken,
      );

      UserCredential userCredential =
      await firebaseAuth.signInWithCredential(credential);
      User? userDetail = userCredential.user;


      await SharedPreferenceHelper().saveUserEmail(userDetail!.email!);
      await SharedPreferenceHelper().saveUserId(userDetail.uid);
      await SharedPreferenceHelper().saveUserImage(userDetail.photoURL!);
      await SharedPreferenceHelper().saveUserName(userDetail.displayName!);


      if (userDetail != null) {
        Map<String, dynamic> userInfoMap = {
          "email": userDetail.email,
          "name": userDetail.displayName,
          "imageUrl": userDetail.photoURL,
          "Id": userDetail.uid,
          "Points": "0",
        };

        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userDetail.uid)
            .get();

        if (!userDoc.exists) {
          await DatabaseMethods().addUserInfo(userInfoMap, userDetail.uid);
        }

        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (context) => const Bottomnav()));
      }
    } catch (e) {
      // 🧯 Basic error handling
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Google sign-in failed: $e"),
        ),
      );
    }
  }
}
