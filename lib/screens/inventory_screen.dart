import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'dart:io';
import '../models/item.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String searchQuery = '';
  String? selectedCategory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: Hive.box('settings').listenable(),
          builder: (context, Box settingsBox, _) {
            final lang = settingsBox.get('language', defaultValue: 'ar');
            final currency = settingsBox.get('currency', defaultValue: 'SAR');
            final isAr = lang == 'ar';

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        isAr ? 'المخزون' : 'Inventory',
                        style: GoogleFonts.cairo(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      ValueListenableBuilder(
                        valueListenable: Hive.box<BarcodeItem>('items').listenable(),
                        builder: (context, Box<BarcodeItem> box, _) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              box.length.toString(),
                              style: GoogleFonts.cairo(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    onChanged: (value) => setState(() => searchQuery = value.toLowerCase()),
                    decoration: InputDecoration(
                      hintText: isAr ? 'البحث عن السلع...' : 'Search items...',
                      hintStyle: GoogleFonts.cairo(),
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.grey.withValues(alpha: 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                          width: 2
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                          width: 2
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.primary, 
                          width: 2.5
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: Hive.box<BarcodeItem>('items').listenable(),
                    builder: (context, Box<BarcodeItem> itemBox, _) {
                      final allItems = itemBox.values.toList();
                      final categories = allItems
                          .map((e) => e.category)
                          .where((c) => c != null && c.isNotEmpty)
                          .toSet()
                          .cast<String>()
                          .toList();

                      final items = itemBox.values.where((item) {
                        final matchesSearch = item.name.toLowerCase().contains(searchQuery) ||
                            item.barcode.contains(searchQuery);
                        final matchesCategory = selectedCategory == null || item.category == selectedCategory;
                        return matchesSearch && matchesCategory;
                      }).toList();

                      return Column(
                        children: [
                          if (categories.isNotEmpty)
                            SizedBox(
                              height: 50,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(right: isAr ? 0 : 8.0, left: isAr ? 8.0 : 0),
                                    child: ChoiceChip(
                                      label: Text(isAr ? 'الكل' : 'All', style: GoogleFonts.cairo()),
                                      selected: selectedCategory == null,
                                      onSelected: (selected) {
                                        if (selected) setState(() => selectedCategory = null);
                                      },
                                    ),
                                  ),
                                  ...categories.map((category) => Padding(
                                    padding: EdgeInsets.only(right: isAr ? 0 : 8.0, left: isAr ? 8.0 : 0),
                                    child: ChoiceChip(
                                      label: Text(category, style: GoogleFonts.cairo()),
                                      selected: selectedCategory == category,
                                      onSelected: (selected) {
                                        setState(() => selectedCategory = selected ? category : null);
                                      },
                                    ),
                                  )),
                                ],
                              ),
                            ),
                          Expanded(
                            child: items.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.5)),
                                        const SizedBox(height: 16),
                                        Text(
                                          searchQuery.isEmpty && selectedCategory == null
                                              ? (isAr ? 'لا توجد سلع بعد' : 'No items yet')
                                              : (isAr ? 'لم يتم العثور على نتائج' : 'No results found'),
                                          style: GoogleFonts.cairo(color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.all(16),
                                    itemCount: items.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final item = items[index];
                                      return _InventoryItemCard(
                                        item: item, 
                                        currency: currency,
                                        isAr: isAr,
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  ),

                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InventoryItemCard extends StatelessWidget {
  final BarcodeItem item;
  final String currency;
  final bool isAr;

  const _InventoryItemCard({
    required this.item,
    required this.currency,
    required this.isAr,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(item.barcode),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Edit (Swipe Right)
          _showEditDialog(context, item);
          return false;
        } else {
          // Delete (Swipe Left)
          return await _confirmDelete(context, item, isAr);
        }
      },
      background: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.blue.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.edit_outlined, color: Colors.blue),
      ),
      secondaryBackground: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.red),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
            width: 2
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 60, height: 60,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black12),
              ),
              child: item.imagePath != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(File(item.imagePath!), fit: BoxFit.cover),
                    )
                  : Icon(Icons.qr_code_2_rounded, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    item.barcode,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5),
                    ),
                  ),
                    if (item.description != null && item.description!.isNotEmpty)
                      Text(
                        item.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.6),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: item.quantity <= 5 ? Colors.red.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: item.quantity <= 5 ? Colors.red.withValues(alpha: 0.3) : Colors.green.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            '${isAr ? 'الكمية:' : 'Qty:'} ${item.quantity}',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: item.quantity <= 5 ? Colors.red : Colors.green,
                            ),
                          ),
                        ),
                        if (item.category != null && item.category!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              item.category!,
                              style: GoogleFonts.cairo(
                                fontSize: 10,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            Text(
              '${item.price.toStringAsFixed(2)} $currency',
              style: GoogleFonts.cairo(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context, BarcodeItem item) {
    final nameController = TextEditingController(text: item.name);
    final priceController = TextEditingController(text: item.price.toString());
    final descriptionController = TextEditingController(text: item.description ?? '');
    final quantityController = TextEditingController(text: item.quantity.toString());
    final categoryController = TextEditingController(text: item.category ?? '');
    String? currentImagePath = item.imagePath;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 20),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
              width: 2
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'تعديل السلعة' : 'Edit Item', style: GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                
                // Image Picker
                Center(
                  child: GestureDetector(
                    onTap: () => _showImageSourceActionSheet(context, (image) {
                      setModalState(() => currentImagePath = image.path);
                    }),
                    child: Container(
                      width: 120, height: 120,
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
                          width: 2
                        ),
                      ),
                      child: currentImagePath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.file(File(currentImagePath!), fit: BoxFit.cover),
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
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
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
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    counterText: "",
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: isAr ? 'الوصف (اختياري)' : 'Description (Optional)',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isAr ? 'الكمية المتوفرة' : 'Quantity in Stock',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: categoryController,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: isAr ? 'التصنيف (اختياري)' : 'Category (Optional)',
                    labelStyle: GoogleFonts.cairo(),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final price = double.tryParse(priceController.text.trim()) ?? 0.0;
                      final quantity = int.tryParse(quantityController.text.trim()) ?? 0;
                      final categoryText = categoryController.text.trim();
                      final category = categoryText.isEmpty ? null : categoryText;
                      if (name.isNotEmpty && price > 0) {
                        String? finalImagePath = currentImagePath;
                        // If image changed, copy to app docs
                        if (currentImagePath != null && currentImagePath != item.imagePath) {
                          final directory = await getApplicationDocumentsDirectory();
                          final fileName = path.basename(currentImagePath!);
                          final savedImage = await File(currentImagePath!).copy('${directory.path}/$fileName');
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
                        
                        if (context.mounted) Navigator.pop(context);
                      }
                    },
                    child: Text(isAr ? 'حفظ التعديلات' : 'Save Changes', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showImageSourceActionSheet(BuildContext context, Function(XFile) onImagePicked) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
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
            Text('اختر مصدر الصورة', style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text('الكاميرا', style: GoogleFonts.cairo()),
              onTap: () async {
                Navigator.pop(context);
                final image = await ImagePicker().pickImage(source: ImageSource.camera);
                if (image != null) onImagePicked(image);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text('المعرض', style: GoogleFonts.cairo()),
              onTap: () async {
                Navigator.pop(context);
                final image = await ImagePicker().pickImage(source: ImageSource.gallery);
                if (image != null) onImagePicked(image);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, BarcodeItem item, bool isAr) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isAr ? 'حذف السلعة؟' : 'Delete Item?', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          isAr ? 'هل أنت متأكد من حذف "${item.name}"؟' : 'Are you sure you want to delete "${item.name}"?',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel', style: GoogleFonts.cairo()),
          ),
          TextButton(
            onPressed: () async {
              await item.delete();
              if (context.mounted) Navigator.pop(context, true);
            },
            child: Text(isAr ? 'حذف' : 'Delete', style: GoogleFonts.cairo(color: Colors.red)),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
