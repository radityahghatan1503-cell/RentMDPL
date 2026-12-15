import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/rental_viewmodel.dart';
import '../../core/database/database_constants.dart';

class RentalHistoryView extends StatefulWidget {
  const RentalHistoryView({super.key});

  @override
  State<RentalHistoryView> createState() => _RentalHistoryViewState();
}

class _RentalHistoryViewState extends State<RentalHistoryView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthViewModel>().currentUser?.id;
      if (userId != null) {
        context.read<RentalViewModel>().loadRentalHistory(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RentalViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat penyewaan')),
      body: vm.isLoading && vm.rentals.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : vm.rentals.isEmpty
              ? const Center(child: Text('Belum ada riwayat penyewaan.'))
              : RefreshIndicator(
                  onRefresh: () async {
                    final id = context.read<AuthViewModel>().currentUser?.id;
                    if (id != null) await context.read<RentalViewModel>().loadRentalHistory(id);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(18),
                    itemCount: vm.rentals.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final rental = vm.rentals[index];
                      return Card(
                        color: Colors.white,
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE8E2D2),
                            child: Icon(Icons.receipt_long, color: Color(0xFF244536)),
                          ),
                          title: Text(rental.rentalCode,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(
                            '${rental.startDate} – ${rental.endDate}\nRp ${rental.grandTotal}',
                          ),
                          isThreeLine: true,
                          trailing: _statusChip(rental.status),
                          onTap: rental.status == RentalStatus.pending && rental.id != null
                              ? () => Navigator.pushNamed(context, '/payment', arguments: rental.id!)
                              : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _statusChip(String status) {
    return Chip(
      label: Text(status.replaceAll('_', ' '), style: const TextStyle(fontSize: 10)),
      backgroundColor: const Color(0xFFE8E2D2),
      side: BorderSide.none,
    );
  }
}
