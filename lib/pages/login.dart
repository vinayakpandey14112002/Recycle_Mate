import 'package:flutter/material.dart';
import 'package:flutter_green/services/widget_support.dart';
import '../services/auth.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            width: MediaQuery.of(context).size.width,
            child: Column(
              children: [
                Center(
                  child: Image.asset(
                    "images/onboard.png",
                    height: 300,
                    width: 350,
                    fit: BoxFit.cover,
                  ),
                ),

                // const SizedBox(height: 20),
                // Image.asset(
                // "images/recycle1.png",
                //height: 150,
                //width: 150,
                // fit: BoxFit.cover,
                // ),
                const SizedBox(height: 30),
                Text("REDUCE, REUSE, RECYCLE", style: AppWidget.healingtextstyle(19.0)),
                Text("REPEAT", style: AppWidget.greentextstyle(20.0)),

                const SizedBox(height: 20),
                Text(
                  "EVERY ITEM YOU RECYCLE MAKES A DIFFERENCE!",
                  textAlign: TextAlign.center,
                  style: AppWidget.normaltextstyle(14.0),
                ),

                const SizedBox(height: 30),
                Text("GET STARTED", style: AppWidget.greentextstyle(25.0)),

                const SizedBox(height: 40.0), // Reduced spacing for better web layout
                GestureDetector(
                  onTap: () {
                    AuthMethods().signInWithGoogle(context);
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 25),
                    child: Material(
                      elevation: 5.0,
                      borderRadius: BorderRadius.circular(25),
                      child: Container(
                        padding: const EdgeInsets.only(left: 20.0),
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(60),
                              ),
                              child: Image.asset(
                                "images/google.png",
                                height: 50,
                                width: 50,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 17.0),
                            Text("Sign In With Google", style: AppWidget.whitetextstyle(18.0)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40.0), // Add bottom padding
              ],
            ),
          ),
        ),
      ),
    );
  }
}
