import 'package:flutter/material.dart';
import 'package:flutter_green/services/widget_support.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        child: Column(
          children: [
            SizedBox(height: 50.0),
            Image.asset("images/onboard.png"),
            SizedBox(height: 50.0),
            Padding(
              padding: const EdgeInsets.only(left: 20.0, right: 28.0),
              child: Text("RECYCLE YOUR WASTE PRODUCTS", style: AppWidget.healingtextstyle(35.0)),
            ),
            SizedBox(height: 30.0),
            Padding(
              padding: const EdgeInsets.only(left: 28.0, right: 28.0),
              child: Text(
                "EASILY COLLECT HOUSEHOLD WASTE AND GENERATE LESS WASTE",
                style: AppWidget.normaltextstyle(20.0),
              ),
            ),
            SizedBox(height: 90.0),
            Material(
              elevation: 5.0,
              borderRadius: BorderRadius.circular(10.0),
              child: Container(
                height: 70,
                width: MediaQuery.of(context).size.width / 1.7,
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(15.0),
                ),
                child: Center(child: Text("GET STARTED", style: AppWidget.whitetextstyle(27.0))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
