import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        elevation: 0,
        title: Text("Leaderboard 🏆", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("users")
            .orderBy("Points", descending: true) // 🔥 Order by points
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: Colors.cyanAccent));
          }

          var users = snapshot.data!.docs;

          if (users.isEmpty) {
            return Center(
              child: Text(
                "No users yet!",
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              var user = users[index].data() as Map<String, dynamic>;
              String username = user[""] ?? "Unknown";
              int points = int.tryParse(user["Points"] ?? "0") ?? 0;

              // 🎨 Highlight top 3 users
              Color rankColor;
              if (index == 0) {
                rankColor = Colors.amber; // Gold
              } else if (index == 1) {
                rankColor = Colors.grey; // Silver
              } else if (index == 2) {
                rankColor = Colors.brown; // Bronze
              } else {
                rankColor = Colors.white;
              }

              return Card(
                color: Colors.grey.shade900,
                margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: rankColor,
                    child: Text(
                      "${index + 1}", // Rank number
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                  ),
                  title: Text(
                    username,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: Text(
                    "$points pts",
                    style: GoogleFonts.poppins(
                      color: Colors.cyanAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
