import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_green/services/shared_pref.dart';
import 'package:flutter_green/services/widget_support.dart';
import 'package:intl/intl.dart';
import 'package:random_string/random_string.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animated_background/animated_background.dart';
import '../services/database.dart';

class Points extends StatefulWidget {
  const Points({super.key});

  @override
  State<Points> createState() => _PointsState();
}

class _PointsState extends State<Points> with TickerProviderStateMixin {
  String? id, mypoints, name;
  Stream? pointsStream;

  // ✅ ADD THIS FUNCTION HERE
  int getPointsByCategory(String category) {
    Map<String, int> categoryPoints = {
      "plastic": 100,
      "metal": 300,
      "glass": 150,
      "electronics": 200,
      "paper": 300,
      "other": 20,
    };

    return categoryPoints[category] ?? 10; // default 10 if not found
  }

  getthesharedpref() async {
    id = await SharedPreferenceHelper().getUserId();
    name = await SharedPreferenceHelper().getUserName();
    setState(() {});
  }

  Future<void> addPointsFieldToAllUsers() async {
    final firestore = FirebaseFirestore.instance;
    QuerySnapshot usersSnapshot = await firestore.collection('users').get();

    final batch = firestore.batch();
    for (var doc in usersSnapshot.docs) {
      Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
      if (data != null && !data.containsKey('Points')) {
        batch.update(doc.reference, {'Points': '0'});
      }
    }
    await batch.commit();
  }

  ontheload() async {
    await getthesharedpref();
    await addPointsFieldToAllUsers();

    mypoints = await getUserPoints(id!);
    pointsStream = await DatabaseMethods().getUserTransactions(id!);
    setState(() {});
  }

  @override
  void initState() {
    ontheload();
    super.initState();
  }

  TextEditingController pointscontroller = TextEditingController();
  TextEditingController upicontroller = TextEditingController();

  Future<String> getUserPoints(String docid) async {
    try {
      DocumentSnapshot docSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(docid)
          .get();
      if (docSnapshot.exists) {
        final data = docSnapshot.data() as Map<String, dynamic>?;
        if (data != null && data.containsKey('Points')) {
          var userPoints = data['Points'];
          return userPoints.toString();
        }
      }
      return "0";
    } catch (e) {
      return "0";
    }
  }

  Widget allApprovals() {
    return StreamBuilder(
      stream: pointsStream,
      builder: (context, AsyncSnapshot snapshot) {
        if (!snapshot.hasData) return CircularProgressIndicator();

        return ListView.builder(
          itemCount: snapshot.data.docs.length,
          itemBuilder: (context, index) {
            DocumentSnapshot ds = snapshot.data.docs[index];
            return Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.green.shade200,
                  child: Text(
                    ds["Date"],
                    style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                  ),
                ),
                title: Text(
                  ds.data().toString().contains("Type")
                      ? (ds["Type"] == "Earned" ? "Earned Points" : "Redeem Points")
                      : "Redeem Points", // default
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                ),

                subtitle: Text("Points: ${ds["Points"]}", style: GoogleFonts.poppins()),
                trailing: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: ds["Status"] == "Approved" ? Colors.green : Colors.redAccent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    ds["Status"],
                    style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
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
      body: AnimatedBackground(
        behaviour: RandomParticleBehaviour(),
        vsync: this,
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(height: 10),
              Text(
                "Points",
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 20),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                  ),
                  child: Column(
                    children: [
                      SizedBox(height: 20),
                      Card(
                        elevation: 6,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        margin: EdgeInsets.symmetric(horizontal: 24),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Image.asset("images/coin.png", height: 60, width: 60),
                              SizedBox(width: 20),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Points Earned",
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                  Text(
                                    mypoints ?? "0",
                                    style: GoogleFonts.poppins(
                                      fontSize: 28,
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                          elevation: 4,
                        ),
                        onPressed: () => openBox(),
                        child: Text(
                          "Redeem Points",
                          style: GoogleFonts.poppins(fontSize: 18, color: Colors.white),
                        ),
                      ),
                      SizedBox(height: 30),
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Last Transactions",
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 10),
                              Expanded(child: allApprovals()),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future openBox() => showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      title: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(Icons.close, color: Colors.red),
          ),
          SizedBox(width: 16),
          Text("Redeem Points", style: GoogleFonts.poppins(fontSize: 20)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          children: [
            Text("Enter Points", style: GoogleFonts.poppins()),
            SizedBox(height: 10),
            TextField(
              controller: pointscontroller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                hintText: "Points",
              ),
            ),
            SizedBox(height: 20),
            Text("Enter UPI ID", style: GoogleFonts.poppins()),
            SizedBox(height: 10),
            TextField(
              controller: upicontroller,
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                hintText: "UPI ID",
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                int currentPoints = int.tryParse(mypoints ?? "0") ?? 0;
                int redeemPoints = int.tryParse(pointscontroller.text.trim()) ?? 0;
                String upi = upicontroller.text.trim();

                if (redeemPoints > 0 && upi.isNotEmpty && currentPoints >= redeemPoints) {
                  int updatedPoints = currentPoints - redeemPoints;
                  String formattedDate = DateFormat('d\nMMM').format(DateTime.now());

                  // ✅ 1. Update user points in Firestore
                  await DatabaseMethods().updateUserPoints(id!, updatedPoints.toString());

                  // ✅ 2. Prepare redeem data
                  Map<String, dynamic> redeemMap = {
                    "Name": name,
                    "Points": redeemPoints.toString(),
                    "UPI": upi,
                    "Status": "Pending",
                    "Date": formattedDate,
                    "UserId": id,
                    "Type": "Redeem",
                  };

                  String redeemId = randomAlphaNumeric(10);

                  // ✅ 3. Add redeem to user and admin records
                  await DatabaseMethods().addUserRedeemPoints(redeemMap, id!, redeemId);
                  await DatabaseMethods().addAdminRedeemRequests(redeemMap, redeemId);

                  // ✅ 4. Re-fetch latest points from Firestore
                  String newPoints = await getUserPoints(id!);
                  pointscontroller.clear();
                  upicontroller.clear();

                  // ✅ 5. Update UI
                  setState(() {
                    mypoints = newPoints;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text("Points redeemed successfully")));
                  });

                  // ✅ 6. Close popup only AFTER updating points
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text("❌ Invalid input or insufficient points")));
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text("Submit", style: GoogleFonts.poppins(fontSize: 16, color: Colors.white)),
            ),
          ],
        ),
      ),
    ),
  );
}
