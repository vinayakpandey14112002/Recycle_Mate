import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/database.dart';
import '../services/widget_support.dart';

class AdminRedeem extends StatefulWidget {
  const AdminRedeem({super.key});

  @override
  State<AdminRedeem> createState() => _AdminRedeemState();
}

class _AdminRedeemState extends State<AdminRedeem> {
  Stream? redeemStream;

  getontheload() async {
    redeemStream = await DatabaseMethods().getAdminRedeemApproval();
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    getontheload();
  }

  Widget allApprovals() {
    return StreamBuilder(
      stream: redeemStream,
      builder: (context, AsyncSnapshot snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.data.docs.isEmpty) {
          return const Center(child: Text("No redeem requests found"));
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemCount: snapshot.data.docs.length,
          itemBuilder: (BuildContext context, index) {
            DocumentSnapshot ds = snapshot.data.docs[index];

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row with Date
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ds["Date"],
                          style: AppWidget.whitetextstyle(16.0),
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.access_time, size: 20, color: Colors.grey[600]),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Name
                  Row(
                    children: [
                      const Icon(Icons.person, color: Colors.green, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ds["Name"],
                          style: AppWidget.normaltextstyle(18.0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Points
                  Row(
                    children: [
                      const Icon(Icons.point_of_sale, color: Colors.deepPurple, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Points Redeem: ${ds["Points"]}",
                          style: AppWidget.normaltextstyle(18.0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // UPI ID
                  Row(
                    children: [
                      const Icon(Icons.monetization_on, color: Colors.orange, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "UPI ID: ${ds["UPI"]}",
                          style: AppWidget.normaltextstyle(18.0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Approve Button
                  Center(
                    child: GestureDetector(
                      onTap: () async {
                        await DatabaseMethods().updateAdminRedeemRequest(ds.id);
                        await DatabaseMethods().updateUserRedeemRequest(ds["UserId"], ds.id);
                      },
                      child: Container(
                        height: 45,
                        width: 160,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.black, Colors.grey],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            "APPROVE",
                            style: AppWidget.whitetextstyle(18.0),
                          ),
                        ),
                      ),
                    ),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF3F6),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Material(
                      elevation: 3.0,
                      borderRadius: BorderRadius.circular(60),
                      child: Container(
                        padding: const EdgeInsets.all(8.0),
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(60),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 24.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      "Redeem Approval",
                      style: AppWidget.healingtextstyle(24.0),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            // Redeem List
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
                child: Container(
                  color: Colors.white,
                  child: allApprovals(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
