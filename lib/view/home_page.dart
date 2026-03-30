import 'dart:io';

import 'package:demo_project/view/login_page.dart';
import 'package:demo_project/view/product_page.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:demo_project/services/api_services.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> products = [];

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  /// LOAD PRODUCTS
  // Future<void> loadProducts() async {
  //   final prefs = await SharedPreferences.getInstance();
  //
  //   List<String> storedProducts =
  //       prefs.getStringList("products") ?? [];
  //
  //   setState(() {
  //     products = storedProducts.map((e) {
  //       return Map<String, dynamic>.from(jsonDecode(e));
  //     }).toList();
  //   });
  // }
  Future<void> loadProducts() async {
    try {
      final apiProducts = await ApiServicce().getProducts();

      setState(() {
        products = List<Map<String, dynamic>>.from(apiProducts);
      });
    } catch (e) {
      print("Error loading products: $e");
    }
  }

  /// DELETE PRODUCT
  void deleteProductById(String productId, int index) async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString("token");

    print("DELETE ID: $productId");

    if (productId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Product ID missing")));
      return;
    }

    try {
      var response = await http.delete(
        Uri.parse("http://192.168.1.113:3000/api/products/$productId"),
        headers: {"Authorization": "Bearer $token"},
      );

      print("STATUS: ${response.statusCode}");
      print("BODY: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 204) {

        await loadProducts();

      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Delete failed")));
      }
    } catch (e) {
      print("ERROR: $e");
    }
  }

  /// LOGOUT
  void logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => LoginPage()),
      (route) => false,
    );
  }

  /// PRODUCT CARD UI
  Widget buildCard(Map<String, dynamic> product, int index) {
    List images = product["images"] ?? [];
    return InkWell(
      onLongPress: () {
        showModalBottomSheet(
          context: context,
          builder: (context) {
            return Container(
              padding: const EdgeInsets.all(20),
              height: 170,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.delete, color: Colors.red),
                    title: const Text("Delete Product"),
                    onTap: () {
                      Navigator.pop(context);

                      String productId = product["id"] ?? "";

                      deleteProductById(productId, index);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.edit, color: Colors.blue),
                    title: const Text("Edit"),
                    onTap: () async {
                      Navigator.pop(context);

                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductPage(product: product),
                        ),
                      );
                      if(result == true){
                        loadProducts();
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              /// IMAGE
              SizedBox(
                height: 80,
                width: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  itemBuilder: (context, imgIndex) {
                    return Container(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(images[imgIndex]),
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),

              /// DETAILS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product["name"],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),

                    Text(
                      product["description"] ?? "",
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 5),

                    Text(
                      "₹ ${product["price"]}",
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,

      /// APPBAR
      appBar: AppBar(
        backgroundColor: Colors.blueAccent,
        title: const Text("Core Tech", style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout, color: Colors.white),
          ),
        ],
      ),

      /// BODY
      body: SafeArea(
        child: Container(
          height: screenHeight,
          padding: const EdgeInsets.all(20),
          child: products.isEmpty
              ? const Center(child: Text("No Products Added"))
              : ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];

                    return Dismissible(
                      key: UniqueKey(),
                      direction: DismissDirection.horizontal,

                      onDismissed: (direction) {
                        String productId = product["id"] ?? "";
                        deleteProductById(productId, index);
                      },

                      /// LEFT SWIPE
                      background: Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20),
                        color: Colors.white,
                        child: const Icon(Icons.delete, color: Colors.red),
                      ),

                      /// RIGHT SWIPE
                      secondaryBackground: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: Colors.white,
                        child: const Icon(Icons.delete, color: Colors.red),
                      ),

                      child: buildCard(product, index),
                    );
                  },
                ),
        ),
      ),

      /// ADD BUTTON
      bottomNavigationBar: Container(
        height: 100,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey,
              blurRadius: 15,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SizedBox(
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),

            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProductPage()),
              );

              if (result == true) {
                loadProducts();
              }
            },

            child: const Text(
              "Add Products",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
