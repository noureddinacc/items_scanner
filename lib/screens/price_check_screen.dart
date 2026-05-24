import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:hive/hive.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import '../models/item.dart';
import 'add_item_screen.dart';

class PriceCheckScreen extends StatefulWidget {
  const PriceCheckScreen({super.key});

  @override
  State<PriceCheckScreen> createState() => _PriceCheckScreenState();
}

class _PriceCheckScreenState extends State<PriceCheckScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool isScanning = true;

  void _onDetect(BarcodeCapture capture) {
    if (!isScanning) return;
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode != null) {
      setState(() => isScanning = false);
      _showPrice(barcode);
    }
  }

  void _showPrice(String barcode) async {
    // Wait a bit to ensure stop is called after setState has taken effect
    await controller.stop();
    
    if (!mounted) return;

    final box = Hive.box<BarcodeItem>('items');
    final item = box.get(barcode);
    final settingsBox = Hive.box('settings');
    final lang = settingsBox.get('language', defaultValue: 'ar');
    final currency = settingsBox.get('currency', defaultValue: 'SAR');
    final isAr = lang == 'ar';

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32.0),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
            width: 2
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item != null) ...[
              if (item.imagePath != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  width: 200, height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                      width: 2
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(File(item.imagePath!), fit: BoxFit.cover),
                  ),
                )
              else
                const Icon(Icons.check_circle_outline, color: Colors.green, size: 64),
              const SizedBox(height: 16),
              Text(item.name, style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.bold)),
              Text('${item.price.toStringAsFixed(2)} $currency', 
                style: GoogleFonts.cairo(fontSize: 36, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary)),
              if (item.description != null && item.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  item.description!, 
                  textAlign: TextAlign.center, 
                  style: GoogleFonts.cairo(
                    color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6)
                  )
                ),
              ],
            ] else ...[
              const Icon(Icons.error_outline, color: Colors.red, size: 64),
              const SizedBox(height: 16),
              Text(isAr ? 'غير موجود' : 'Not Found', style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(isAr ? 'هذه السلعة غير مسجلة بعد.' : 'This item is not registered yet.', style: GoogleFonts.cairo(color: Colors.grey)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AddItemScreen(initialBarcode: barcode)));
                },
                child: Text(isAr ? 'هل تريد إضافتها للمخزون؟' : 'Want to add this to your inventory?', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(context), child: Text(isAr ? 'إغلاق' : 'Close', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)))),
          ],
        ),
      ),
    ).then((_) async {
      if (mounted) {
        // Add a small delay to prevent immediate re-scanning of the same item
        await Future.delayed(const Duration(milliseconds: 1500));
        if (mounted) {
          await controller.start();
          setState(() => isScanning = true);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = Hive.box('settings').get('language', defaultValue: 'ar');
    final isAr = lang == 'ar';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isAr ? 'فحص السعر' : 'Price Check'),
        foregroundColor: Colors.black,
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
        child: Stack(
          children: [
            MobileScanner(controller: controller, onDetect: _onDetect),
            Center(
              child: Container(
                width: 280, height: 200,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                    width: 2
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: const _ScannerAnimation(height: 200),
                ),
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
    super.dispose();
  }
}

class _ScannerAnimation extends StatefulWidget {
  final double height;
  const _ScannerAnimation({required this.height});

  @override
  State<_ScannerAnimation> createState() => _ScannerAnimationState();
}

class _ScannerAnimationState extends State<_ScannerAnimation> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: _controller.value * widget.height,
              left: 0,
              right: 0,
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0),
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
