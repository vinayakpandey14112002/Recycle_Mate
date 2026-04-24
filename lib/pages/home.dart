import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_green/pages/uploading_items.dart';
import 'package:flutter_green/services/widget_support.dart';

import '../services/database.dart';
import '../services/shared_pref.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String? id;
  String? name;
  Stream? pendingStream;

  getthesharedpref() async {
    id = await SharedPreferenceHelper().getUserId();
    name = await SharedPreferenceHelper().getUserName();
    setState(() {});
  }

  ontheload() async {
    await getthesharedpref();
    pendingStream = await DatabaseMethods().getUserPendingRequests(id!);
    setState(() {});
  }

  @override
  void initState() {
    ontheload();
    super.initState();
  }

  Widget allPendingRequests() {
    return StreamBuilder(
      stream: pendingStream,
      builder: (context, AsyncSnapshot snapshot) {
        if (!snapshot.hasData || snapshot.data.docs.isEmpty) {
          return Center(child: Text("No pending requests."));
        }

        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
          physics: BouncingScrollPhysics(),
          shrinkWrap: true,
          itemCount: snapshot.data.docs.length,
          itemBuilder: (BuildContext context, index) {
            DocumentSnapshot ds = snapshot.data.docs[index];
            return Container(
              margin: EdgeInsets.only(bottom: 20.0),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black, width: 2.0),
                borderRadius: BorderRadius.circular(20.0),
              ),
              child: Column(
                children: [
                  SizedBox(height: 10.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_on, color: Colors.black, size: 40),
                      SizedBox(width: 10.0),
                      Center(child: Text(ds["Address"], style: AppWidget.normaltextstyle(20.0))),
                    ],
                  ),
                  Divider(),
                  Image.asset("images/chips.png", height: 120, width: 120, fit: BoxFit.cover),
                  SizedBox(height: 10.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.layers, color: Colors.green, size: 30.0),
                      SizedBox(width: 10.0),
                      Text(ds["Quantity"], style: AppWidget.normaltextstyle(24.0)),
                    ],
                  ),
                  SizedBox(height: 10.0),
                ],
              ),
            );
          },
        );
        Container();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Container(
          margin: EdgeInsets.only(top: 50.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(width: 5.0),
                  Image.asset("images/wave.png", height: 40, width: 40, fit: BoxFit.cover),
                  Padding(
                    padding: const EdgeInsets.only(left: 5.0),
                    child: Text("HELLO, ", style: AppWidget.healingtextstyle(16.0)),
                  ),
                  Text((name ?? "User").toUpperCase(), style: AppWidget.greentextstyle(20.0)),
                  //   Spacer(),
                  //  Padding(
                  //  padding: const EdgeInsets.only(right: 20.0),
                  //  child: ClipRRect(
                  //  borderRadius: BorderRadius.circular(10),
                  //     child: Image.asset("images/boy.jpg",
                  //        height: 60, width: 60, fit: BoxFit.cover),
                  //  ),
                  //     )
                ],
              ),
              SizedBox(height: 30.0),
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(left: 10.0),
                  child: Image.asset("images/home.png"),
                ),
              ),
              SizedBox(height: 30.0),
              Padding(
                padding: const EdgeInsets.only(left: 12.0),
                child: Text("CATEGORIES", style: AppWidget.healingtextstyle(25.0)),
              ),
              SizedBox(height: 25.0),
              Container(
                padding: EdgeInsets.only(left: 10.0),
                height: 160,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    /// PLASTIC
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UploadItem(category: "plastic", id: id!),
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.black, width: 2.0),
                            ),
                            child: Image.asset(
                              "images/plastic.png",
                              height: 70,
                              width: 70,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(height: 5.0),
                          Text("PLASTIC", style: AppWidget.normaltextstyle(20.0)),
                        ],
                      ),
                    ),

                    SizedBox(width: 20.0),

                    /// PAPER
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UploadItem(category: "paper", id: id!),
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.black, width: 2.0),
                            ),
                            child: Image.asset(
                              "images/paper.png",
                              height: 70,
                              width: 70,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(height: 5.0),
                          Text("PAPER", style: AppWidget.normaltextstyle(20.0)),
                        ],
                      ),
                    ),

                    SizedBox(width: 20.0),

                    /// BATTERY
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UploadItem(category: "battery", id: id!),
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.black, width: 2.0),
                            ),
                            child: Image.asset(
                              "images/battery.png",
                              height: 70,
                              width: 70,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(height: 5.0),
                          Text("BATTERY", style: AppWidget.normaltextstyle(20.0)),
                        ],
                      ),
                    ),

                    SizedBox(width: 20.0),

                    /// METAL
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UploadItem(category: "metal", id: id!),
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.black, width: 2.0),
                            ),
                            child: Image.asset(
                              "images/battery.png",
                              height: 70,
                              width: 70,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(height: 5.0),
                          Text("METAL", style: AppWidget.normaltextstyle(20.0)),
                        ],
                      ),
                    ),

                    SizedBox(width: 20.0),

                    /// GLASS
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UploadItem(category: "glass", id: id!),
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.black, width: 2.0),
                            ),
                            child: Image.asset(
                              "images/glass.png",
                              height: 70,
                              width: 70,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(height: 5.0),
                          Text("GLASS", style: AppWidget.normaltextstyle(20.0)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 25.0),
              Padding(
                padding: const EdgeInsets.only(left: 10.0),
                child: Text("PENDING REQUESTS", style: AppWidget.healingtextstyle(22.0)),
              ),
              SizedBox(height: 25.0),

              Container(
                height: MediaQuery.of(context).size.height / 1,
                child: allPendingRequests(),
              ),
              SizedBox(height: 40.0),
            ],
          ),
        ),
      ),
    );
  }
}
