import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:hive/hive.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'dart:io';
import '../models/item.dart';

class AddItemScreen extends StatefulWidget {
  final String? initialBarcode;
  const AddItemScreen({super.key, this.initialBarcode});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool isScanning = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialBarcode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _processBarcode(widget.initialBarcode!);
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (!isScanning) return;
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode != null) {
      _processBarcode(barcode);
    }
  }

  void _processBarcode(String barcode) async {
    setState(() => isScanning = false);
    await controller.stop();
    
    if (!mounted) return;

    final existingItem = Hive.box<BarcodeItem>('items').get(barcode);
    if (existingItem != null) {
      _showEditPromptDialog(barcode, existingItem);
    } else {
      _showAddDialog(barcode);
    }
  }

  Future<void> _restartScannerWithDelay() async {
    if (!mounted) return;
    // Add a small delay to prevent immediate re-scanning of the same item
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      await controller.start();
      setState(() => isScanning = true);
    }
  }

  void _showEditPromptDialog(String barcode, BarcodeItem item) {
    final isAr =
        Hive.box('settings').get('language', defaultValue: 'ar') == 'ar';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isAr ? 'السلعة موجودة' : 'Item Exists',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          isAr
              ? 'هذه السلعة موجودة بالفعل، هل ترغب في تعديلها؟'
              : 'This item already exists, want to edit it?',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: Text(isAr ? 'إلغاء' : 'Cancel', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
              _showEditDialog(item);
            },
            child: Text(
              isAr ? 'تعديل' : 'Edit',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ).then((didEdit) {
      if (didEdit != true) {
        _restartScannerWithDelay();
      }
    });
  }

  void _showEditDialog(BarcodeItem item) {
    final isAr =
        Hive.box('settings').get('language', defaultValue: 'ar') == 'ar';
    final nameController = TextEditingController(text: item.name);
    final priceController = TextEditingController(text: item.price.toString());
    final descriptionController = TextEditingController(
      text: item.description ?? '',
    );
    final quantityController = TextEditingController(
      text: item.quantity.toString(),
    );
    final categoryController = TextEditingController(text: item.category ?? '');
    XFile? pickedImage;
    String? currentImagePath = item.imagePath;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white24
                  : Colors.black,
              width: 2,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'تعديل السلعة' : 'Edit Item',
                  style: GoogleFonts.cairo(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                // Image Picker
                Center(
                  child: GestureDetector(
                    onTap: () => _showImageSourceActionSheet(context, (image) {
                      setModalState(() {
                        pickedImage = image;
                        currentImagePath = image.path;
                      });
                    }),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white10
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white24
                              : Colors.black,
                          width: 2,
                        ),
                      ),
                      child: currentImagePath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.file(
                                File(currentImagePath!),
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(Icons.add_a_photo_outlined, size: 40),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                TextField(
                  controller: nameController,
                  maxLength: 50,
                  decoration: InputDecoration(
                    labelText: isAr ? 'الاسم *' : 'Name *',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  decoration: InputDecoration(
                    labelText: isAr ? 'السعر *' : 'Price *',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    counterText: "",
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'الوصف (اختياري)'
                        : 'Description (Optional)',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isAr ? 'الكمية المتوفرة' : 'Quantity in Stock',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: categoryController,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'التصنيف (اختياري)'
                        : 'Category (Optional)',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final price =
                          double.tryParse(priceController.text.trim()) ?? 0.0;
                      final quantity =
                          int.tryParse(quantityController.text.trim()) ?? 0;
                      final categoryText = categoryController.text.trim();
                      final category = categoryText.isEmpty
                          ? null
                          : categoryText;
                      if (name.isNotEmpty && price > 0) {
                        String? finalImagePath = item.imagePath;
                        if (pickedImage != null) {
                          final directory =
                              await getApplicationDocumentsDirectory();
                          final fileName = path.basename(pickedImage!.path);
                          final savedImage = await File(
                            pickedImage!.path,
                          ).copy('${directory.path}/$fileName');
                          finalImagePath = savedImage.path;
                        }

                        final box = Hive.box<BarcodeItem>('items');
                        final updatedItem = BarcodeItem(
                          barcode: item.barcode,
                          name: name,
                          price: price,
                          description: descriptionController.text.trim(),
                          imagePath: finalImagePath,
                          quantity: quantity,
                          category: category,
                          dateAdded: item.dateAdded,
                        );
                        await box.put(item.barcode, updatedItem);

                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr ? 'تم حفظ التعديلات!' : 'Changes saved!',
                                style: GoogleFonts.cairo(),
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                    },
                    child: Text(
                      isAr ? 'حفظ التعديلات' : 'Save Changes',
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) => _restartScannerWithDelay());
  }

  void _showAddDialog(String barcode) {
    final lang = Hive.box('settings').get('language', defaultValue: 'ar');
    final isAr = lang == 'ar';
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final descriptionController = TextEditingController();
    final quantityController = TextEditingController();
    final categoryController = TextEditingController();
    XFile? pickedImage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white24
                  : Colors.black,
              width: 2,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'إضافة سلعة' : 'Add Item',
                  style: GoogleFonts.cairo(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${isAr ? 'الباركود' : 'Barcode'}: $barcode',
                  style: GoogleFonts.cairo(color: Colors.grey),
                ),
                const SizedBox(height: 24),

                // Image Picker
                Center(
                  child: GestureDetector(
                    onTap: () => _showImageSourceActionSheet(context, (image) {
                      setModalState(() => pickedImage = image);
                    }),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white10
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white24
                              : Colors.black,
                          width: 2,
                        ),
                      ),
                      child: pickedImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.file(
                                File(pickedImage!.path),
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(Icons.add_a_photo_outlined, size: 40),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                TextField(
                  controller: nameController,
                  maxLength: 50,
                  decoration: InputDecoration(
                    labelText: isAr ? 'اسم السلعة *' : 'Item Name *',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  decoration: InputDecoration(
                    labelText: isAr ? 'السعر *' : 'Price *',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    counterText: "", // Hide character counter for price
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'الوصف (اختياري)'
                        : 'Description (Optional)',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isAr ? 'الكمية المتوفرة' : 'Quantity in Stock',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: categoryController,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'التصنيف (اختياري)'
                        : 'Category (Optional)',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final price =
                          double.tryParse(priceController.text.trim()) ?? 0.0;
                      final quantity =
                          int.tryParse(quantityController.text.trim()) ?? 0;
                      final categoryText = categoryController.text.trim();
                      final category = categoryText.isEmpty
                          ? null
                          : categoryText;
                      if (name.isNotEmpty && price > 0) {
                        String? savedPath;
                        if (pickedImage != null) {
                          final directory =
                              await getApplicationDocumentsDirectory();
                          final fileName = path.basename(pickedImage!.path);
                          final savedImage = await File(
                            pickedImage!.path,
                          ).copy('${directory.path}/$fileName');
                          savedPath = savedImage.path;
                        }

                        final box = Hive.box<BarcodeItem>('items');
                        await box.put(
                          barcode,
                          BarcodeItem(
                            barcode: barcode,
                            name: name,
                            price: price,
                            description: descriptionController.text.trim(),
                            imagePath: savedPath,
                            quantity: quantity,
                            category: category,
                            dateAdded: DateTime.now(),
                          ),
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'تم إضافة السلعة!'
                                    : 'Item added successfully!',
                                style: GoogleFonts.cairo(),
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                    },
                    child: Text(
                      isAr ? 'حفظ السلعة' : 'Save Item',
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) => _restartScannerWithDelay());
  }

  @override
  Widget build(BuildContext context) {
    final lang = Hive.box('settings').get('language', defaultValue: 'ar');
    final isAr = lang == 'ar';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isAr ? 'امسح للإضافة' : 'Scan to Add'),
        foregroundColor: Colors.black,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white24
                : Colors.black,
            height: 1,
            thickness: 2,
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            MobileScanner(controller: controller, onDetect: _onDetect),
            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white24
                        : Colors.black,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: const _ScannerAnimation(),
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

  void _showImageSourceActionSheet(
    BuildContext context,
    Function(XFile) onImagePicked,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white24
                : Colors.black,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Hive.box('settings').get('language') == 'en'
                  ? 'Select Image Source'
                  : 'اختر مصدر الصورة',
              style: GoogleFonts.cairo(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(
                Hive.box('settings').get('language') == 'en'
                    ? 'Camera'
                    : 'الكاميرا',
                style: GoogleFonts.cairo(),
              ),
              onTap: () async {
                Navigator.pop(context);
                final image = await ImagePicker().pickImage(
                  source: ImageSource.camera,
                );
                if (image != null) onImagePicked(image);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(
                Hive.box('settings').get('language') == 'en'
                    ? 'Gallery'
                    : 'المعرض',
                style: GoogleFonts.cairo(),
              ),
              onTap: () async {
                Navigator.pop(context);
                final image = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                );
                if (image != null) onImagePicked(image);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerAnimation extends StatefulWidget {
  const _ScannerAnimation();

  @override
  State<_ScannerAnimation> createState() => _ScannerAnimationState();
}

class _ScannerAnimationState extends State<_ScannerAnimation>
    with SingleTickerProviderStateMixin {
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
              top: _controller.value * 250,
              left: 0,
              right: 0,
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0),
                      Theme.of(context).colorScheme.primary,
                      Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0),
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
