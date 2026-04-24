import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_green/services/widget_support.dart';
import 'package:image_picker/image_picker.dart';
import 'package:random_string/random_string.dart';
import 'package:flutter/foundation.dart'; // for kIsWeb


import '../services/database.dart';
import '../services/shared_pref.dart';

class UploadItem extends StatefulWidget {
  String category, id;

  UploadItem({
    required this.category,
    required this.id
  });

  @override
  State<UploadItem> createState() => _UploadItemState();
}

class _UploadItemState extends State<UploadItem> {

  TextEditingController addresscontroller = new TextEditingController();
  TextEditingController quantitycontroller = new TextEditingController();

  final ImagePicker _picker = ImagePicker();

  XFile? selectedImage;

  String? id, name, email;

  getthesharedpref() async {
    id = await SharedPreferenceHelper().getUserId();
    name = await SharedPreferenceHelper().getUserName();
    setState(() {

    });
  }

  @override
  void initState() {
    getthesharedpref();
    super.initState();
  }


  Future getImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        selectedImage = image;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        margin: EdgeInsets.only(top: 50.0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 25.0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Material(
                      elevation: 3.0,
                      borderRadius: BorderRadius.circular(60),
                      child: Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.black,
                          borderRadius: BorderRadius.circular(60),
                        ),
                        child: Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white, size: 30.0,),
                      ),
                    ),
                  ),

                  SizedBox(width: MediaQuery
                      .of(context)
                      .size
                      .width / 10,),
                  Text("UPLOAD ITEMS",
                    style: AppWidget.healingtextstyle(25.0),),
                ],
              ),
            ),
            SizedBox(height: 25.0,),
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  width: MediaQuery
                      .of(context)
                      .size
                      .width,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(35),
                        topRight: Radius.circular(35)),),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 20.0,),
                      selectedImage != null ? Center(
                        child: Container(
                          height: 180,
                          width: 180,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: kIsWeb
                                ? Image.network(selectedImage!.path, fit: BoxFit.cover)
                                : Image.file(File(selectedImage!.path), fit: BoxFit.cover),
                          ),
                        ),
                      ) :
                      GestureDetector(
                        onTap: () {
                          getImage();
                        },
                        child: Center(
                          child: Container(
                            height: 180,
                            width: 180,
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              border: Border.all(color: Colors.black, width: 2.0,),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.camera_alt_outlined, size: 30,),
                          ),
                        ),
                      ),


                      SizedBox(height: 50.0,),
                      Padding(
                        padding: const EdgeInsets.only(left: 20.0, right: 20.0),
                        child: Text("ENTER THE ADDRESS YOU WANT ITEM TO BE PICKED"
                          , style: AppWidget.normaltextstyle(20.0),),
                      ),
                      SizedBox(height: 25.0,),
                      Container(
                        margin: EdgeInsets.only(left: 20.0, right: 20.0),
                        child: Material(

                          elevation: 3.0,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(

                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: TextField(
                              controller: addresscontroller,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                prefixIcon: Icon(Icons.location_on_outlined,
                                  color: Colors.green,),
                                hintText: "Enter Address",
                                hintStyle: AppWidget.normaltextstyle(20.0),
                              ),
                            ),
                          ),
                        ),
                      ),


                      SizedBox(height: 50.0,),
                      Padding(
                        padding: const EdgeInsets.only(left: 20.0, right: 20.0),
                        child: Text("ENTER THE QUANTITY OF ITEMS TO BE PICKED"
                          , style: AppWidget.normaltextstyle(20.0),),
                      ),
                      SizedBox(height: 25.0,),
                      Container(
                        margin: EdgeInsets.only(left: 20.0, right: 20.0),
                        child: Material(

                          elevation: 3.0,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(

                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: TextField(
                              controller: quantitycontroller,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                prefixIcon: Icon(Icons.inventory,
                                  color: Colors.green,),
                                hintText: "Enter Quantity",
                                hintStyle: AppWidget.normaltextstyle(20.0),
                              ),
                            ),
                          ),
                        ),
                      ),


                      SizedBox(height: 40,),
                      GestureDetector(
                        onTap: () async {
                          if ( //selectedImage!=null &&
                          addresscontroller.text.isNotEmpty &&
                              quantitycontroller.text.isNotEmpty) {
                            String itemid = randomAlpha(10);


                            // TO USE WITH FIREBASE FOLLOW THIS

                            // Reference firebaseStorageRef = FirebaseStorage.instance.ref().
                            // child("blogImage").child(itemid);
                            // final UploadTask task = firebaseStorageRef.putFile(selectedImage!);
                            //  var downloadUrl = await(await task).ref.getDownloadURL();


                            Map<String, dynamic> userItem = {
                              "Image": "",
                              "Address": addresscontroller.text,
                              "Quantity": quantitycontroller.text,
                              "UserId": id,
                              "Name": name,
                              "Status": "Pending",
                              "Category": widget.category,
                              "ItemId": itemid,
                            };

                            await DatabaseMethods().addUserUploadItem(userItem, id!, itemid);
                            await DatabaseMethods().addAdminItem(userItem, itemid);

                            ScaffoldMessenger.of(context).showSnackBar(

                              SnackBar(
                                backgroundColor: Colors.green,
                                content:
                                Text("THANKYOU!!! THE ITEM HAS BEEN UPLOADED SUCCESFULLY",
                                  style: AppWidget.whitetextstyle(20.0),
                                ),
                              ),
                            );
                            setState(() {
                              addresscontroller.clear();
                              quantitycontroller.clear();
                              selectedImage = null;
                            });
                          }
                        },

                        child: Center(
                          child: Material(
                            elevation: 3.0,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              margin: EdgeInsets.all(1),
                              height: 60,
                              width: MediaQuery
                                  .of(context)
                                  .size
                                  .width / 1.8,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(20),
                              ),

                              child: Center(
                                  child: Text(
                                    "UPLOAD ORDER", style: AppWidget.whitetextstyle(20.0),)),
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            )

          ],
        ),
      ),
    );
  }
}
