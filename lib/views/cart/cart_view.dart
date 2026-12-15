import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/primary_button.dart';
import '../rental/checkout_view.dart';

class CartView extends StatefulWidget {
  const CartView({super.key});

  @override
  State<CartView> createState() => _CartViewState();
}

class _CartViewState extends State<CartView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<AuthViewModel>().currentUser?.id;
      if (id != null) context.read<CartViewModel>().loadCart(id);
    });
  }

  Future<void> _action(Future<bool> action) async {
    final cart = context.read<CartViewModel>();
    final success = await action;
    if (!mounted) return;
    if (!success || cart.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(cart.errorMessage ?? 'Operasi gagal.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang saya')),
      body: cart.isLoading && cart.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cart.items.isEmpty
          ? Center(child: Text(cart.errorMessage ?? 'Keranjang masih kosong. Yuk pilih perlengkapan!'))
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(18),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0xFFE8E2D2),
                              child: Icon(Icons.backpack_outlined, color: Color(0xFF244536)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.productName ?? 'Produk', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text('Rp ${item.pricePerDay ?? 0} / hari'),
                                  Row(
                                    children: [
                                      IconButton(
                                        onPressed: cart.isLoading || item.id == null ? null : () => _action(cart.updateQuantity(
                                          item.id!,
                                          item.quantity - 1,
                                        )),
                                        icon: const Icon(Icons.remove_circle_outline),
                                      ),
                                      Text('${item.quantity}'),
                                      IconButton(
                                        onPressed: cart.isLoading || item.id == null ? null : () => _action(cart.updateQuantity(
                                          item.id!,
                                          item.quantity + 1,
                                        )),
                                        icon: const Icon(Icons.add_circle_outline),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: cart.isLoading || item.id == null ? null : () => _action(cart.removeFromCart(item.id!)),
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  color: Colors.white,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Jumlah item'),
                          Text('${cart.totalItems}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total harga per hari', style: TextStyle(fontWeight: FontWeight.w700)),
                          Text('Rp ${cart.totalPrice}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        label: 'Lanjutkan penyewaan',
                        onPressed: cart.isLoading ? null : () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CheckoutView()),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
