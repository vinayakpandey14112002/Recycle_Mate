import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'collector_auth.dart';
import '../services/database.dart';

class CollectorDashboard extends StatefulWidget {
  const CollectorDashboard({super.key, required this.collectorId});

  final String collectorId;

  @override
  State<CollectorDashboard> createState() => _CollectorDashboardState();
}

class _CollectorDashboardState extends State<CollectorDashboard> {
  final User? collector = FirebaseAuth.instance.currentUser;
  final DatabaseMethods _databaseMethods = DatabaseMethods();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Refresh function
  Future<void> _refreshAssignments() async {
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Refreshing assignments...'), duration: Duration(seconds: 1)),
    );
  }

  // ✅ FIXED: Complete transaction when marking as Completed with better user ID handling
  Future<void> updateRequestStatus(String? assignmentId, String? newStatus) async {
    if (collector == null || assignmentId == null || assignmentId.isEmpty || newStatus == null) {
      print('❌ Invalid parameters');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid request parameters'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      print('🔄 Updating assignment $assignmentId to status: $newStatus');

      // First update the status in collectorAssignments
      await _firestore
          .collection("collectorAssignments")
          .doc(assignmentId)
          .update({"status": newStatus});

      // If status is "Completed", create the transaction
      if (newStatus == "Completed") {
        // Get the assignment data with proper error handling
        DocumentSnapshot assignmentDoc = await _firestore
            .collection("collectorAssignments")
            .doc(assignmentId)
            .get();

        if (assignmentDoc.exists) {
          Map<String, dynamic> data = assignmentDoc.data() as Map<String, dynamic>;

          // Debug print to check ALL data fields
          print('📊 Full Assignment data for $assignmentId:');
          data.forEach((key, value) {
            print('   $key: $value');
          });

          // ✅ FIX: Try multiple field names for user ID and fallback methods
          String userId = data['userId'] ??
              data['UserId'] ??
              data['user_id'] ??
              data['userID'] ??
              '';

          // ✅ If user ID is still missing, try to get it from the original request
          if (userId.isEmpty) {
            print('⚠️ User ID not found in assignment. Trying to find in original request...');

            String requestId = data['requestId'] ?? assignmentId;
            try {
              // Try to get from collectorRequests first
              DocumentSnapshot collectorRequestDoc = await _firestore
                  .collection("collectorRequests")
                  .doc(requestId)
                  .get();

              if (collectorRequestDoc.exists) {
                Map<String, dynamic> requestData = collectorRequestDoc.data() as Map<String,
                    dynamic>;
                userId = requestData['userId'] ?? requestData['UserId'] ?? '';
                print('✅ Found User ID in collectorRequests: $userId');
              }

              // If still not found, try the original Request collection
              if (userId.isEmpty) {
                DocumentSnapshot originalRequestDoc = await _firestore
                    .collection("Request")
                    .doc(requestId)
                    .get();

                if (originalRequestDoc.exists) {
                  Map<String, dynamic> originalData = originalRequestDoc.data() as Map<
                      String,
                      dynamic>;
                  userId = originalData['UserId'] ?? originalData['userId'] ?? '';
                  print('✅ Found User ID in original Request: $userId');
                }
              }
            } catch (e) {
              print('⚠️ Error fetching original request: $e');
            }
          }

          // ✅ If still no user ID, we cannot proceed
          if (userId.isEmpty) {
            throw Exception('User ID is missing. Please contact admin to fix this assignment.');
          }

          String userName = data['userName'] ?? data['name'] ?? data['Name'] ?? 'Unknown User';
          String category = data['category'] ?? data['Category'] ?? 'other';

          // Handle quantity conversion safely
          double quantity;
          try {
            quantity = double.tryParse(data['quantity']?.toString() ??
                data['Quantity']?.toString() ?? '1') ?? 1.0;
          } catch (e) {
            quantity = 1.0;
            print('⚠️ Quantity conversion failed, using default: 1.0');
          }

          String requestId = data['requestId'] ?? assignmentId;

          print(
              '✅ Final data - UserId: $userId, UserName: $userName, Category: $category, Quantity: $quantity');

          // Create the transaction with validated data
          await _databaseMethods.createCompleteTransaction(
            userId: userId,
            userName: userName,
            category: category,
            quantity: quantity,
            collectorId: widget.collectorId,
            collectorName: collector?.displayName ?? collector?.email ?? 'Collector',
            requestId: requestId,
          );

          // Also update the collectorRequests collection if it exists
          try {
            DocumentSnapshot requestDoc = await _firestore
                .collection("collectorRequests")
                .doc(requestId)
                .get();

            if (requestDoc.exists) {
              await _firestore
                  .collection("collectorRequests")
                  .doc(requestId)
                  .update({
                "status": "Completed",
                "completedAt": FieldValue.serverTimestamp(),
              });
              print('✅ Updated collectorRequests collection');
            }
          } catch (e) {
            print('⚠️ collectorRequests update failed: $e');
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Pickup completed! Points given to user.'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          throw Exception('Assignment document not found. It may have been deleted.');
        }
      } else {
        // For other status updates, show simple confirmation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to $newStatus'),
            backgroundColor: Colors.blue,
          ),
        );
      }
    } catch (e) {
      print('❌ Error in updateRequestStatus: $e');

      String errorMessage = 'Failed to update status: ${e.toString()}';
      if (e.toString().contains('User ID is missing')) {
        errorMessage = 'Cannot complete: User data is missing. Please contact admin.';
      } else if (e.toString().contains('not found')) {
        errorMessage = 'Assignment data not found. Please refresh the list.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ $errorMessage'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  // ✅ FIXED: Enhanced dialog validation
  void _showCompletionDialog(String assignmentId, Map<String, dynamic> data) {
    // Debug: Print all available fields
    print('🔍 Data available in assignment $assignmentId:');
    data.forEach((key, value) {
      print('   $key: $value');
    });

    // Check if we can find user ID using multiple methods
    bool canProceed = _checkIfCanProceed(assignmentId, data);

    if (!canProceed) {
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Confirm Completion"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Are you sure you want to mark this pickup as completed?"),
              SizedBox(height: 10),
              Text("User: ${data['userName'] ?? data['name'] ?? data['Name'] ?? 'Unknown'}"),
              Text("Category: ${data['category'] ?? data['Category'] ?? 'Unknown'}"),
              Text("Quantity: ${data['quantity'] ?? data['Quantity'] ?? 'Unknown'} kg"),
              SizedBox(height: 10),
              Text("This will award points to the user.",
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                updateRequestStatus(assignmentId, "Completed");
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: Text("Confirm Complete"),
            ),
          ],
        );
      },
    );
  }

  // ✅ Helper method to check if we can proceed with completion
  bool _checkIfCanProceed(String assignmentId, Map<String, dynamic> data) {
    // Check for user ID in multiple possible locations
    String userId = data['userId'] ??
        data['UserId'] ??
        data['user_id'] ??
        data['userID'] ?? '';

    if (userId.isNotEmpty) {
      return true;
    }

    // If user ID is missing, show specific error
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            '❌ Cannot complete: User ID is missing in this assignment. Please contact admin.'),
        backgroundColor: Colors.red,
      ),
    );

    // Also try to suggest solutions
    print(
        '💡 Suggestion: The admin approval process needs to include userId when creating collector assignments.');
    print('💡 Check if collectorAssignments documents have userId field.');

    return false;
  }

  // ✅ Fixed: Fetch assigned requests with proper error handling
  Stream<QuerySnapshot> getAssignedRequests() {
    return _firestore
        .collection("collectorAssignments")
        .where("collectorId", isEqualTo: widget.collectorId)
        .where("status", whereIn: ["Pending", "Accepted", "Picked Up"])
        .snapshots(includeMetadataChanges: true);
  }

  // ✅ Dynamic color for status
  Color getStatusColor(String status) {
    switch (status) {
      case "Pending":
        return Colors.amber;
      case "Accepted":
        return Colors.green;
      case "Picked Up":
        return Colors.orange;
      case "Completed":
        return Colors.blue;
      case "Rejected":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.green.shade700,
        title: const Text("Collector Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const CollectorAuthPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _refreshAssignments,
          ),
          // Temporary debug button
          IconButton(
            icon: const Icon(Icons.bug_report, color: Colors.white),
            onPressed: _debugAssignments,
          ),
        ],
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: getAssignedRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.green));
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red),
                  SizedBox(height: 16),
                  Text(
                    "Error loading requests",
                    style: TextStyle(color: Colors.red, fontSize: 18),
                  ),
                  Text(
                    "${snapshot.error}",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _refreshAssignments,
                    child: Text("Try Again"),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assignment_turned_in, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    "No assigned requests",
                    style: TextStyle(color: Colors.black54, fontSize: 18),
                  ),
                  Text(
                    "You'll see pickup requests here when assigned by admin",
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>? ?? {};

              String name = data['userName'] ?? data['name'] ?? data['Name'] ?? 'N/A';
              String address = data['address'] ?? 'N/A';
              String category = data['category'] ?? data['Category'] ?? 'N/A';
              String quantity = data['quantity']?.toString() ?? data['Quantity']?.toString() ??
                  'N/A';
              String status = data['status'] ?? 'Pending';

              return Card(
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                margin: const EdgeInsets.symmetric(vertical: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(name,
                                style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87),
                                overflow: TextOverflow.ellipsis),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: getStatusColor(status).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              status,
                              style: TextStyle(
                                  color: getStatusColor(status),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      Text("📦 Category: $category",
                          style: const TextStyle(color: Colors.black87, fontSize: 14)),
                      Text("📏 Quantity: ${quantity}kg",
                          style: const TextStyle(color: Colors.black87, fontSize: 14)),
                      Text("📍 Address: $address",
                          style: const TextStyle(color: Colors.black87, fontSize: 14),
                          overflow: TextOverflow.ellipsis),

                      // Debug info - show if user ID is missing
                      if ((data['userId'] == null || data['userId']
                          .toString()
                          .isEmpty) &&
                          (data['UserId'] == null || data['UserId']
                              .toString()
                              .isEmpty))
                        Text("⚠️ User ID missing - contact admin",
                            style: const TextStyle(color: Colors.red, fontSize: 12)),

                      const SizedBox(height: 12),

                      // Buttons
                      if (status == "Pending") ...[
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () => updateRequestStatus(doc.id, "Accepted"),
                                icon: const Icon(Icons.check, color: Colors.white),
                                label: const Text("Accept"),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () => updateRequestStatus(doc.id, "Rejected"),
                                icon: const Icon(Icons.close, color: Colors.white),
                                label: const Text("Reject"),
                              ),
                            ),
                          ],
                        ),
                      ] else
                        if (status == "Accepted") ...[
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: () => updateRequestStatus(doc.id, "Picked Up"),
                                  icon: const Icon(Icons.local_shipping, color: Colors.white),
                                  label: const Text("Picked Up"),
                                ),
                              ),
                            ],
                          ),
                        ] else
                          if (status == "Picked Up") ...[
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: () => _showCompletionDialog(doc.id, data),
                                    icon: const Icon(Icons.check_circle, color: Colors.white),
                                    label: const Text("Mark Complete"),
                                  ),
                                ),
                              ],
                            ),
                          ]
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ✅ Debug function to check assignment data
  Future<void> _debugAssignments() async {
    try {
      var snapshot = await _firestore
          .collection("collectorAssignments")
          .where("collectorId", isEqualTo: widget.collectorId)
          .get();

      print('=== DEBUG: ALL ASSIGNMENTS DATA ===');
      for (var doc in snapshot.docs) {
        print('Document ID: ${doc.id}');
        doc.data().forEach((key, value) {
          print('   $key: $value');
        });
        print('---');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Check console for debug data')),
      );
    } catch (e) {
      print('Debug error: $e');
    }
  }
}