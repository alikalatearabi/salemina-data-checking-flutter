import 'package:flutter/material.dart';
import 'package:barcode_scan2/barcode_scan2.dart';
import 'package:salemina_data/classes/product.dart';
import 'package:salemina_data/screens/product/exist_product_page.dart';
import 'package:salemina_data/screens/product/product_page.dart';
import 'dart:convert';
import 'dart:io';
import 'package:salemina_data/services/curved_top_clipper.dart';
import 'package:salemina_data/constants.dart';

class ScannerSection extends StatefulWidget {
  final TextEditingController barcodeController;
  final String username;

  const ScannerSection({
    super.key,
    required this.barcodeController,
    required this.username,
  });

  @override
  ScannerSectionState createState() => ScannerSectionState();
}

class ScannerSectionState extends State<ScannerSection> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        children: [
          ClipPath(
            clipper: CurvedTopClipper(),
            child: Container(
              padding: const EdgeInsets.only(bottom: 50),
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height * 0.4,
              color: Colors.white,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildScannerInstructions(),
                  _buildScanButton(),
                  _buildManualBarcodeEntry(),
                ],
              ),
            ),
          ),
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.5),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> scanBarcode() async {
    try {
      final scanResult = await BarcodeScanner.scan();
      final scannedBarcode = scanResult.rawContent;

      if (scannedBarcode.isNotEmpty && int.tryParse(scannedBarcode) != null) {
        setState(() {
          _isLoading = true;
        });

        final product = await fetchProductData(scannedBarcode);

        setState(() {
          _isLoading = false;
        });

        if (product == 'new') {
          navigateToProductPage(scannedBarcode, product);
        }
      } else {
        showInvalidBarcodeMessage();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('Failed to get barcode: $e');
    }
  }

  Future<dynamic> fetchProductData(String barcode) async {
    final url = '$baseUrl/api/product/$barcode';
    final httpClient = HttpClient();

    try {
      final request = await httpClient.getUrl(Uri.parse(url));
      final response = await request.close();

      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        if (responseBody.isEmpty) {
          return 'new';
        } else {
          final product = Product.fromJson(jsonDecode(responseBody));
          navigateToExistedProductPage(barcode, product);
          return 'review';
        }
      } else if (response.statusCode == 400) {
        showProductAlreadyRegisteredMessage();
        return 'error400';
      } else {
        print('Failed to load product data: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error fetching product data: $e');
      return null;
    } finally {
      httpClient.close();
    }
  }

  void navigateToProductPage(String barcode, dynamic product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => NewProductPage(
          barcode: barcode,
        ),
      ),
    );
  }

  void navigateToExistedProductPage(String barcode, Product product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ExistProductPage(
          barcode: barcode,
          product: product,
        ),
      ),
    );
  }

  void showInvalidBarcodeMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            'بارکد صحیح نیست',
            style: TextStyle(fontSize: 18),
          ),
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  void showProductAlreadyRegisteredMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 2),
        content: Directionality(
          textDirection: TextDirection.rtl,
          child: Text(
            'این محصول از قبل بررسی و ثبت شده است.',
            style: TextStyle(fontSize: 18),
          ),
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  bool barcodeValidator(String barcode) {
    return barcode.length == 13 && int.tryParse(barcode) != null;
  }

  Widget _buildScannerInstructions() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: const Text(
        'برای اسکن محصولات بعد از کلیک بر روی گزینه اسکن بارکد محصول،‌بارکد آن را  در مقابل دوربین قرار دهید. همچنین می‌توانید بارکد را به صورت دستی وارد نمایید.',
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildScanButton() {
    return InkWell(
      onTap: scanBarcode,
      child: Container(
        margin: const EdgeInsets.only(top: 25),
        width: MediaQuery.of(context).size.width * 0.9,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.black,
        ),
        child: const Center(
          child: Text(
            'اسکن بارکد محصول',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildManualBarcodeEntry() {
    return Container(
      width: MediaQuery.of(context).size.width * 0.9,
      height: 50,
      margin: const EdgeInsets.only(top: 40),
      child: Row(
        children: [
          _buildSearchButton(),
          _buildBarcodeTextField(),
        ],
      ),
    );
  }

  Widget _buildSearchButton() {
    return InkWell(
      onTap: () async {
     if (barcodeValidator(widget.barcodeController.text)) {
       final product = await fetchProductData(widget.barcodeController.text);
       if (product == 'new') {
         navigateToProductPage(widget.barcodeController.text, product);
       }
       widget.barcodeController.clear();
     } else {
       showInvalidBarcodeMessage();
     }
   },
   child: Container(
        width: MediaQuery.of(context).size.width * 0.14,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
        ),
        margin:
            EdgeInsets.only(right: MediaQuery.of(context).size.width * 0.02),
        child: const Icon(
          Icons.search,
          size: 25,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildBarcodeTextField() {
    return Expanded(
      child: Container(
        margin: EdgeInsets.only(left: MediaQuery.of(context).size.width * 0.02),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: TextField(
            controller: widget.barcodeController,
            textDirection: TextDirection.rtl,
            decoration: const InputDecoration(
              labelText: "بارکد محصول را وارد کنید",
              labelStyle: TextStyle(
                  color: Color.fromARGB(255, 40, 40, 40),
                  fontSize: 13,
                  fontWeight: FontWeight.w400),
              contentPadding:
                  EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.grey, width: 0.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.grey, width: 0.0),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
