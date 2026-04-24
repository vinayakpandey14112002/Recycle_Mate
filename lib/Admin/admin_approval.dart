// 📂 lib/pages/admin_approval.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:random_string/random_string.dart';

import '../services/database.dart';
import '../services/widget_support.dart';

class AdminApproval extends StatefulWidget {
  const AdminApproval({super.key});

  @override
  State<AdminApproval> createState() => _AdminApprovalState();
}

class _AdminApprovalState extends State<AdminApproval> with SingleTickerProviderStateMixin {
  Stream? approvalStream;
  late AnimationController _controller;
  late Animation<Color?> _colorAnimation;

  getontheload() async {
    approvalStream = await DatabaseMethods().getAdminApproval();
    setState(() {});
  }

  @override
  void initState() {
    getontheload();
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: 6),
    )
      ..repeat(reverse: true);

    _colorAnimation = ColorTween(
      begin: Colors.deepPurpleAccent,
      end: Colors.blueAccent,
    ).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String getField(Map<String, dynamic> data, String key, [String fallback = "N/A"]) {
    return data.containsKey(key) ? data[key].toString() : fallback;
  }

  Widget allApprovals() {
    return StreamBuilder(
      stream: approvalStream,
      builder: (context, AsyncSnapshot snapshot) {
        if (!snapshot.hasData || snapshot.data.docs.isEmpty) {
          return Center(
              child: Text("No approval requests found.", style: AppWidget.normaltextstyle(18)));
        }

        return ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: snapshot.data.docs.length,
          itemBuilder: (BuildContext context, index) {
            DocumentSnapshot ds = snapshot.data.docs[index];
            final data = ds.data() as Map<String, dynamic>;

            return Container(
              margin: EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [Colors.black, Colors.grey.shade900],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(10.0),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 2.0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Image.asset(
                        "images/coca.png",
                        height: 100,
                        width: 100,
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(width: 20.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoRow(
                              Icons.person, Colors.cyanAccent, getField(data, "Name", "No Name")),
                          _infoRow(Icons.location_on, Colors.orangeAccent,
                              getField(data, "Address", "No Address")),
                          _infoRow(Icons.inventory, Colors.greenAccent,
                              getField(data, "Quantity", "N/A")),
                          SizedBox(height: 10.0),
                          GestureDetector(
                            // In admin_approval.dart - Update the onTap method in the approval button
                            onTap: () async {
                              // ✅ 1. Update request status in admin + user collections
                              await DatabaseMethods().updateAdminRequest(ds.id);
                              await DatabaseMethods().updateUserRequest(data["UserId"], ds.id);

                              // ✅ 2. Add this request into collectorRequests for assignment
                              String assignId = randomAlphaNumeric(10);
                              Map<String, dynamic> assignMap = {
                                "assignId": assignId,
                                "requestId": ds.id,
                                "userId": data["UserId"], // ← CRITICAL: Add user ID here
                                "userName": data["Name"],
                                "address": data["Address"],
                                "category": data["Category"],
                                "quantity": data["Quantity"],
                                "status": "Pending",
                                "createdAt": DateTime.now(),
                              };

                              await FirebaseFirestore.instance
                                  .collection("collectorRequests")
                                  .doc(assignId)
                                  .set(assignMap);




                              // ✅ 3. Also add to collectorAssignments for collector dashboard
                              Map<String, dynamic> assignmentMap = {
                                "assignId": assignId,
                                "requestId": ds.id,
                                "userId": data["UserId"], // ← CRITICAL: Add user ID here too
                                "userName": data["Name"],
                                "address": data["Address"],
                              "category": data["Category"],
                                "quantity": data["Quantity"],
                            "status": "Pending",
                                "collectorId": "", // Will be filled when admin assigns collector
                              "createdAt": DateTime.now(),
                              };



                              await FirebaseFirestore.instance
                                  .collection("collectorAssignments")
                                  .doc(assignId)
                                 .set(assignmentMap);



                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('✅ Request approved and assigned to collectors!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            },
                            child: _approveButton(),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _approveButton() {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      height: 45,
      width: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          colors: [Colors.cyanAccent, Colors.lightBlueAccent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          "APPROVE",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, Color iconColor, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 24.0),
          SizedBox(width: 10.0),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.white, fontSize: 16),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: _colorAnimation.value,
          body: SafeArea(
            child: Column(
              children: [
                SizedBox(height: 20.0),
                Text("ADMIN APPROVAL",
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                SizedBox(height: 20.0),
                Expanded(child: allApprovals()),
              ],
            ),
          ),
        );
      },
    );
  }
}