// 📂 lib/pages/admin_assign.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminAssign extends StatefulWidget {
  const AdminAssign({super.key});

  @override
  State<AdminAssign> createState() => _AdminAssignState();
}

// ✅ Model to hold collector info
class Collector {
  final String id; // collector UID
  final String name;
  final String phone;

  Collector({required this.id, required this.name, required this.phone});

  @override
  String toString() => '$name - $phone';
}

class _AdminAssignState extends State<AdminAssign> {
  Stream? assignStream;
  List<Collector> collectors = [];
  Collector? selectedCollector;

  getAssignRequests() async {
    assignStream = FirebaseFirestore.instance
        .collection("collectorRequests")
        .where("status", isEqualTo: "Pending")
        .snapshots();
    setState(() {});
  }

  // ✅ Get collectors from Firestore (with UID)
  Future<void> getCollectors() async {
    final snapshot = await FirebaseFirestore.instance.collection('collectors').get();
    collectors = snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Collector(
        id: doc.id, // store UID
        name: data['name'] ?? '',
        phone: data['phone'] ?? '',
      );
    }).toList();
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    getAssignRequests();
    getCollectors();
  }

  Widget assignList() {
    return StreamBuilder(
      stream: assignStream,
      builder: (context, AsyncSnapshot snapshot) {
        if (!snapshot.hasData || snapshot.data.docs.isEmpty) {
          return const Center(child: Text("No requests to assign."));
        }

        return ListView.builder(
          itemCount: snapshot.data.docs.length,
          itemBuilder: (context, index) {
            DocumentSnapshot ds = snapshot.data.docs[index];
            final data = ds.data() as Map<String, dynamic>;

            return Card(
              margin: const EdgeInsets.all(10),
              child: ListTile(
                title: Text("${data["userName"]} - ${data["category"]}"),
                subtitle: Text("Qty: ${data["quantity"]}\nAddress: ${data["address"]}"),
                trailing: DropdownButton<Collector>(
                  hint: const Text("Assign Collector"),
                  value: selectedCollector,
                  items: collectors.map((collector) {
                    return DropdownMenuItem<Collector>(
                      value: collector,
                      child: Text(collector.toString()),
                    );
                  }).toList(),
                  onChanged: (value) async {
                    setState(() {
                      selectedCollector = value;
                    });

                    if (value == null) return;

                    // ✅ Update request status in collectorRequests
                    await FirebaseFirestore.instance
                        .collection("collectorRequests")
                        .doc(data["assignId"])
                        .update({
                      "status": "Assigned",
                      "collectorName": value.name,
                      "collectorPhone": value.phone,
                      "collectorId": value.id,
                      "assignedAt": DateTime.now(),
                      "userName": data["userName"], // ✅ add this
                      "userId": data["userId"], // optional, if exists
                    });

                    // ✅ Add entry in collectorAssignments for dashboard
                    await FirebaseFirestore.instance
                        .collection("collectorAssignments")
                        .doc(data["assignId"]) // same ID as request
                        .set({
                      "requestId": data["assignId"],
                      "name": data["userName"],
                      "address": data["address"],
                      "category": data["category"],
                      "quantity": data["quantity"],
                      "status": "Pending", // default for collector
                      "collectorId": value.id,
                      "collectorName": value.name,
                      "collectorPhone": value.phone,
                      "assignedAt": DateTime.now(),
                      "userId": data["userId"], // ← Make sure this is included
                    });
                  },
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
      appBar: AppBar(title: const Text("Assign Collector")),
      body: assignList(),
    );
  }
}
