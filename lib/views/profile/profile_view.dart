import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_viewmodel.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../viewmodels/rental_viewmodel.dart';
import '../../viewmodels/payment_viewmodel.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<AuthViewModel>().currentUser?.id;
      if (id != null) context.read<ProfileViewModel>().loadProfile(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileViewModel>();
    final user = profile.user ?? context.watch<AuthViewModel>().currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil saya')),
      body: profile.isLoading && user == null
          ? const Center(child: CircularProgressIndicator())
          : user == null
              ? const Center(child: Text('Data pengguna tidak tersedia.'))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const CircleAvatar(
                      radius: 42,
                      backgroundColor: Color(0xFFE8E2D2),
                      child: Icon(Icons.person, size: 48, color: Color(0xFF244536)),
                    ),
                    const SizedBox(height: 14),
                    Text(user.fullName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                    Text(user.email, textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54)),
                    const SizedBox(height: 24),
                    _profileTile(Icons.phone_outlined, 'Nomor telepon', user.phone),
                    _profileTile(Icons.location_on_outlined, 'Alamat', user.address ?? '-'),
                    const SizedBox(height: 22),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final auth = context.read<AuthViewModel>();
                        final cart = context.read<CartViewModel>();
                        final rental = context.read<RentalViewModel>();
                        final payment = context.read<PaymentViewModel>();
                        if (auth.isLoading || cart.isLoading || rental.isLoading || payment.isLoading || profile.isLoading) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tunggu proses selesai.')));
                          return;
                        }
                        cart.resetCartState();
                        rental.resetRentalState();
                        payment.resetPayment();
                        profile.clearProfile();
                        await auth.logout();
                        if (!context.mounted) return;
                        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Keluar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _profileTile(IconData icon, String title, String value) {
    return Card(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF244536)),
        title: Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
