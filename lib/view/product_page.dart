import 'dart:convert';
import 'dart:io';

import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_services.dart';

class ProductPage extends StatefulWidget {
  final Map<String, dynamic>? product;
  const ProductPage({super.key, this.product});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController desController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  final ImagePicker _picker = ImagePicker();

  List<File> selectedImages = [];

  bool get isEdit => widget.product != null;
  // List<Map<String, dynamic>> products = [];

  @override
  void initState() {
    super.initState();

    /// EDIT MODE
    if (isEdit) {
      nameController.text = widget.product!["name"] ?? "";
      desController.text = widget.product!["description"] ?? "";
      priceController.text = widget.product!["price"].toString();

      List imgList = widget.product!["images"] ?? [];
    }
  }

  /// 📸 PICK IMAGE WITH FORMAT VALIDATION
  Future<void> pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      String path = image.path.toLowerCase();

      // Allow only JPG / PNG
      if (!(path.endsWith('.jpg') ||
          path.endsWith('.jpeg') ||
          path.endsWith('.png'))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Only JPG, JPEG, PNG allowed"),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        selectedImages.add(File(image.path));
      });
    }
  }

  /// REMOVE IMAGE
  void removeImage(int index) {
    setState(() {
      selectedImages.removeAt(index);
    });
  }

  /// ADD PRODUCT
  void addProduct() async {
    if (_formKey.currentState!.validate() && selectedImages.isNotEmpty) {

      final prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString("token");

      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Login again")),
        );
        return;
      }

      try {
        var request = http.MultipartRequest(
          'POST',
          Uri.parse("http://192.168.1.113:3000/api/products"),
        );

        request.headers['Authorization'] = "Bearer $token";

        request.fields['name'] = nameController.text;
        request.fields['description'] = desController.text;
        request.fields['price'] = priceController.text;

        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            selectedImages.first.path,
          ),
        );

        var response = await request.send();
        var responseData = await http.Response.fromStream(response);

        print("STATUS: ${response.statusCode}");
        print("BODY: ${responseData.body}");

        // 🔥 SAFE JSON PARSE
        Map<String, dynamic>? data;
        try {
          if (responseData.body.isNotEmpty) {
            data = jsonDecode(responseData.body);
          }
        } catch (e) {
          print("JSON ERROR: $e");
        }

        // ✅ SUCCESS CASE
        if (response.statusCode == 201) {

          List<String> storedProducts =
              prefs.getStringList("products") ?? [];

          String productId = data?["data"]?["_id"] ?? DateTime.now().toString();

          Map<String, dynamic> newProduct = {
            "id": productId,
            "name": nameController.text,
            "description": desController.text,
            "price": priceController.text,
            "images": selectedImages.map((e) => e.path).toList(),
          };

          storedProducts.add(jsonEncode(newProduct));
          await prefs.setStringList("products", storedProducts);

          Navigator.pop(context, true); // 🔥 FIXED

        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("API Error: ${responseData.body}")),
          );
        }

      } catch (e) {
        print("MAIN ERROR: $e");

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Something went wrong")),
        );
      }

    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fill all fields & add image")),
      );
    }
  }

  /// SAVE (CREATE + UPDATE)
  // Future saveProduct() async {
  //   if (widget.product == null) {
  //     /// CREATE
  //     await ApiServicce().addProduct(
  //       name: nameController.text,
  //       description: desController.text,
  //       price: priceController.text,
  //       images: selectedImages,
  //     );
  //   } else {
  //     /// UPDATE
  //     await ApiServicce().updateProduct(
  //       productId: widget.product!["id"],
  //       name: nameController.text,
  //       description: desController.text,
  //       price: priceController.text,
  //       images: selectedImages,
  //     );
  //   }
  //
  //   Navigator.pop(context, true);
  // }

  Future<void> saveProduct() async {
    if (_formKey.currentState!.validate()) {

      if (isEdit) {
        /// ✅ UPDATE (OLD PRODUCT)
        await ApiServicce().updateProduct(
          productId: widget.product!["id"],
          name: nameController.text,
          description: desController.text,
          price: priceController.text,
          images: selectedImages,
        );
      } else {
        /// ✅ ADD (NEW PRODUCT)
        await ApiServicce().addProduct(
          name: nameController.text,
          description: desController.text,
          price: priceController.text,
          images: selectedImages,
        );
      }

      Navigator.pop(context, true); // 🔥 refresh home
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 100),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: InputDecoration(
                        hintText: "Product Name",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey, width: 2),
                        ),
                      ),
                      validator: (value) =>
                          value!.isEmpty ? "Enter product name" : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: desController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: "Description",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: priceController,
                      decoration: InputDecoration(
                        hintText: "Price",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey, width: 2),
                        ),
                      ),
                      validator: (value) =>
                          value!.isEmpty ? "Enter price" : null,
                    ),
                    const SizedBox(height: 30),

                    /// 🔥 IMPROVED DOTTED BORDER
                    GestureDetector(
                      onTap: pickImage,
                      child: DottedBorder(
                        child: Container(
                          height: 150,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.cloud_upload,
                                size: 40,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                "Upload Image",
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                "JPG / PNG only",
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    /// IMAGE PREVIEW ROW
                    SizedBox(
                      height: 100,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: selectedImages.length,
                        itemBuilder: (context, index) {
                          return Stack(
                            children: [
                              Container(
                                margin: const EdgeInsets.only(right: 10),
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.file(
                                    selectedImages[index],
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),

                              Positioned(
                                top: -5,
                                right: -5,
                                child: GestureDetector(
                                  onTap: () => removeImage(index),
                                  child: Container(
                                    height: 26,
                                    width: 26,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 3,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        height: 100,
        width: double.infinity,
        padding: EdgeInsets.all(25),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 15,
              spreadRadius: 2,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SizedBox(
          height: 40,
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            onPressed: saveProduct,
            child: Text(
              isEdit ? "Update" : "Add",
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
