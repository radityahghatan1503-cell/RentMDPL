import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/product_viewmodel.dart';
import '../../widgets/product_card.dart';

class ProductListView extends StatefulWidget {
  final int? categoryId;
  const ProductListView({super.key, this.categoryId});

  @override
  State<ProductListView> createState() => _ProductListViewState();
}

class _ProductListViewState extends State<ProductListView> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<ProductViewModel>();
      if (widget.categoryId != null) {
        vm.loadProductsByCategory(widget.categoryId!);
      } else {
        vm.loadProducts();
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProductViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Katalog peralatan')),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            TextField(
              controller: _search,
              onChanged: (value) => context.read<ProductViewModel>().searchProducts(value),
              decoration: const InputDecoration(
                hintText: 'Cari tenda, carrier, sleeping bag...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: vm.isLoading && vm.products.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : vm.products.isEmpty
                      ? const Center(child: Text('Produk belum tersedia.'))
                      : GridView.builder(
                          itemCount: vm.products.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: .76,
                          ),
                          itemBuilder: (context, index) {
                            final product = vm.products[index];
                            return ProductCard(
                              product: product,
                              onTap: () => Navigator.pushNamed(
                                context,
                                '/product-detail',
                                arguments: product,
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
