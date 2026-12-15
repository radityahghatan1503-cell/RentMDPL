import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/product_model.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../widgets/primary_button.dart';

class ProductDetailView extends StatefulWidget {
  final int productId;
  const ProductDetailView({super.key, required this.productId});

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductViewModel>().loadProductDetail(widget.productId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProductViewModel>();
    final product = vm.selectedProduct;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail peralatan')),
      body: vm.isLoading && product == null
          ? const Center(child: CircularProgressIndicator())
          : product == null
              ? Center(child: Text(vm.errorMessage ?? 'Produk tidak ditemukan.'))
              : _buildContent(context, product),
    );
  }

  Widget _buildContent(BuildContext context, ProductModel product) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                height: 240,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8E2D2),
                  borderRadius: BorderRadius.circular(22),
                ),
                clipBehavior: Clip.antiAlias,
                child: product.imagePath.isNotEmpty
                    ? Image.file(
                        File(product.imagePath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.backpack, size: 90),
                      )
                    : const Icon(Icons.backpack, size: 90, color: Color(0xFF244536)),
              ),
              const SizedBox(height: 20),
              Text(product.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Rp ${product.pricePerDay} / hari',
                  style: const TextStyle(fontSize: 19, color: Color(0xFF244536), fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text('Stok tersedia: ${product.stock}'),
              const SizedBox(height: 20),
              const Text('Deskripsi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              Text(product.description),
              const SizedBox(height: 14),
              Text('Kondisi: ${product.condition}'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: PrimaryButton(
            label: 'Tambah ke keranjang',
            icon: Icons.add_shopping_cart,
            onPressed: product.stock <= 0
                ? null
                : () {
                    context.read<CartViewModel>().addToCart(product);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Produk ditambahkan ke keranjang.')),
                    );
                  },
          ),
        ),
      ],
    );
  }
}
