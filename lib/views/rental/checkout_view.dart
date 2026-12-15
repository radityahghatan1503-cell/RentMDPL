import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../viewmodels/rental_viewmodel.dart';
import '../../widgets/primary_button.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({super.key});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  DateTime? _startDate;
  DateTime? _endDate;

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? now : (_startDate ?? now).add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && !_endDate!.isAfter(picked)) _endDate = null;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _checkout() async {
    if (_startDate == null || _endDate == null || !_endDate!.isAfter(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tanggal sewa yang benar.')),
      );
      return;
    }

    final user = context.read<AuthViewModel>().currentUser;
    if (user?.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login kembali.')),
      );
      return;
    }

    final cart = context.read<CartViewModel>();
    final rentalVm = context.read<RentalViewModel>();

    final rentalId = await rentalVm.checkout(
      userId: user!.id!,
      startDate: _startDate!,
      endDate: _endDate!,
      items: cart.items,
    );

    if (!mounted) return;
    if (rentalId != null) {
      Navigator.pushNamed(context, '/payment', arguments: rentalId);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(rentalVm.errorMessage ?? 'Checkout gagal.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartViewModel>();
    final rentalVm = context.watch<RentalViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout penyewaan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Jadwal penyewaan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.calendar_today),
            title: const Text('Tanggal mulai'),
            subtitle: Text(_startDate == null ? 'Pilih tanggal' : _startDate!.toLocal().toString().split(' ')[0]),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.event_available),
            title: const Text('Tanggal selesai'),
            subtitle: Text(_endDate == null ? 'Pilih tanggal' : _endDate!.toLocal().toString().split(' ')[0]),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pickDate(false),
          ),
          const SizedBox(height: 24),
          const Text('Ringkasan keranjang', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ...cart.items.map((item) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.product.name),
                subtitle: Text('${item.quantity} item × Rp ${item.product.pricePerDay}/hari'),
              )),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total harga per hari'),
              Text('Rp ${cart.totalPrice}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Total akhir dihitung berdasarkan durasi sewa dan ketersediaan stok saat checkout.',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Buat pesanan',
            loading: rentalVm.isLoading,
            onPressed: cart.items.isEmpty ? null : _checkout,
          ),
        ],
      ),
    );
  }
}
