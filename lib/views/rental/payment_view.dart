import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/payment_viewmodel.dart';
import '../../widgets/primary_button.dart';

class PaymentView extends StatefulWidget {
  final int rentalId;
  const PaymentView({super.key, required this.rentalId});

  @override
  State<PaymentView> createState() => _PaymentViewState();
}

class _PaymentViewState extends State<PaymentView> {
  String _method = 'transfer_bank';

  Future<void> _pay() async {
    final vm = context.read<PaymentViewModel>();
    final created = await vm.createPayment(
      rentalId: widget.rentalId,
      paymentMethod: _method,
    );

    if (!mounted) return;
    if (!created || vm.payment?.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.errorMessage ?? 'Gagal membuat pembayaran.')),
      );
      return;
    }

    final confirmed = await vm.confirmPayment(vm.payment!.id!);
    if (!mounted) return;

    if (confirmed) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran simulasi berhasil dikonfirmasi.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.errorMessage ?? 'Konfirmasi pembayaran gagal.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PaymentViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Pesanan #${widget.rentalId}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          const Text('Pilih metode pembayaran'),
          const SizedBox(height: 10),
          _methodTile('transfer_bank', 'Transfer bank', Icons.account_balance),
          _methodTile('e_wallet', 'E-wallet', Icons.account_balance_wallet_outlined),
          _methodTile('cash', 'Bayar tunai saat pengambilan', Icons.payments_outlined),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8E2D2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Mode demonstrasi: konfirmasi di halaman ini hanya mengubah status pembayaran lokal, bukan memproses transfer uang sungguhan.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Konfirmasi pembayaran',
            loading: vm.isLoading,
            onPressed: _pay,
          ),
        ],
      ),
    );
  }

  Widget _methodTile(String value, String title, IconData icon) {
    return Card(
      color: Colors.white,
      child: RadioListTile<String>(
        value: value,
        groupValue: _method,
        onChanged: (v) => setState(() => _method = v!),
        secondary: Icon(icon, color: const Color(0xFF244536)),
        title: Text(title),
      ),
    );
  }
}
