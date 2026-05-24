import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:hive/hive.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import '../models/item.dart';

class SellingScreen extends StatefulWidget {
  const SellingScreen({super.key});

  @override
  State<SellingScreen> createState() => _SellingScreenState();
}

class _SellingScreenState extends State<SellingScreen> {
  final MobileScannerController controller = MobileScannerController();
  final List<CartItem> _cart = [];
  final TextEditingController _paidController = TextEditingController();
  double _change = 0.0;
  bool _isScannerOpen = false;

  void _onDetect(BarcodeCapture capture) {
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode != null) {
      _addItemToCart(barcode);
      // Brief delay to prevent multiple scans of same item in one go if user holds it
      // Though for POS, sometimes you want it fast. Let's just debounce slightly.
    }
  }

  void _addItemToCart(String barcode) {
    final box = Hive.box<BarcodeItem>('items');
    final item = box.get(barcode);

    if (item != null) {
      setState(() {
        final index = _cart.indexWhere((element) => element.item.barcode == barcode);
        if (index != -1) {
          _cart[index].quantity++;
        } else {
          _cart.add(CartItem(item: item, quantity: 1));
        }
      });
      // Optionally provide haptic feedback or a sound
    } else {
      // Item not found, maybe show a small toast
    }
  }

  double get _total => _cart.fold(0, (sum, element) => sum + (element.item.price * element.quantity));

  void _calculateChange(String value) {
    final paid = double.tryParse(value) ?? 0.0;
    setState(() {
      _change = paid > 0 ? paid - _total : 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = Hive.box('settings').get('language', defaultValue: 'ar');
    final currency = Hive.box('settings').get('currency', defaultValue: 'SAR');
    final isAr = lang == 'ar';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isAr ? 'عملية بيع' : 'Selling Process'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
            height: 1, 
            thickness: 2
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_isScannerOpen)
              SizedBox(
                height: 200,
                child: Stack(
                  children: [
                    MobileScanner(controller: controller, onDetect: _onDetect),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                          width: 2
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10, right: 10,
                      child: IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => setState(() => _isScannerOpen = false),
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: InkWell(
                  onTap: () => setState(() => _isScannerOpen = true),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                        width: 2
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.qr_code_scanner),
                        const SizedBox(width: 12),
                        Text(
                          isAr ? 'فتح الماسح' : 'Open Scanner',
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _cart.isEmpty
                  ? Center(child: Text(isAr ? 'السلة فارغة' : 'Cart is empty', style: GoogleFonts.cairo(color: Colors.grey)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _cart.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final cartItem = _cart[index];
                        return _CartItemTile(
                          cartItem: cartItem,
                          currency: currency,
                          isAr: isAr,
                          onIncrement: () => setState(() => cartItem.quantity++),
                          onDecrement: () => setState(() {
                            if (cartItem.quantity > 1) {
                              cartItem.quantity--;
                            } else {
                              _cart.removeAt(index);
                            }
                          }),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                    width: 2
                  )
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(isAr ? 'الإجمالي:' : 'Total:', style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text('${_total.toStringAsFixed(2)} $currency', style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _paidController,
                          keyboardType: TextInputType.number,
                          onChanged: _calculateChange,
                          decoration: InputDecoration(
                            labelText: isAr ? 'المبلغ المدفوع' : 'Amount Paid',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            prefixText: '$currency ',
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(isAr ? 'الباقي:' : 'Change:', style: GoogleFonts.cairo(color: Colors.grey)),
                          Text('${_change.toStringAsFixed(2)} $currency', 
                            style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      if (_cart.isEmpty) return;

                      // Deduct quantities
                      final box = Hive.box<BarcodeItem>('items');
                      for (var cartItem in _cart) {
                        final item = cartItem.item;
                        item.quantity = (item.quantity - cartItem.quantity).clamp(0, 999999);
                        box.put(item.barcode, item); // Save to Hive
                      }

                      setState(() {
                        _cart.clear();
                        _paidController.clear();
                        _change = 0.0;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr ? 'تمت عملية البيع بنجاح (تم تحديث المخزون)' : 'Sale completed (Stock updated)',
                            style: GoogleFonts.cairo(),
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
                      foregroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Text(isAr ? 'إنهاء عملية البيع' : 'Complete Sale', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    _paidController.dispose();
    super.dispose();
  }
}

class CartItem {
  final BarcodeItem item;
  int quantity;
  CartItem({required this.item, required this.quantity});
}

class _CartItemTile extends StatelessWidget {
  final CartItem cartItem;
  final String currency;
  final bool isAr;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _CartItemTile({
    required this.cartItem,
    required this.currency,
    required this.isAr,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
          width: 2
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: cartItem.item.imagePath != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(File(cartItem.item.imagePath!), fit: BoxFit.cover),
                  )
                : const Icon(Icons.inventory_2_outlined),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cartItem.item.name, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                Text('${cartItem.item.price.toStringAsFixed(2)} $currency', style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                onPressed: onDecrement,
              ),
              Text('${cartItem.quantity}', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                onPressed: onIncrement,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
