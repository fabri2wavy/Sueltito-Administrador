import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sueltito_shared/sueltito_shared.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SueltitoColors.backgroundGreen,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          '¡Hola, Mauricio! 👋',
          style: TextStyle(
            color: SueltitoColors.primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Image.asset(
              'assets/images/logo_bus.png',
              package: 'sueltito_shared',
              height: 28,
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          children: [
            _SectionCard(
              title: 'Tarjetas Contacto',
              children: [
                _ActionTile(
                  icon: Icons.nfc_rounded,
                  label: 'Registrar NFC',
                  onTap: () => context.push('/nfc/register'),
                ),
                _ActionTile(
                  icon: Icons.edit_note_rounded,
                  label: 'Modificar NFC',
                  onTap: () {},
                ),
                _ActionTile(
                  icon: Icons.delete_outline_rounded,
                  label: 'Dar baja NFC',
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Negocio',
              children: [
                _ActionTile(
                  icon: Icons.storefront_outlined,
                  label: 'Registrar Negocio',
                  onTap: () => context.push('/negocio/check-tag'),
                ),
                _ActionTile(
                  icon: Icons.edit_rounded,
                  label: 'Modificar Negocio',
                  onTap: () {},
                ),
                _ActionTile(
                  icon: Icons.remove_circle_outline,
                  label: 'Baja Negocio',
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: _BottomNav(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: SueltitoColors.textBlack,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: children
                .map((w) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: w)))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: SueltitoColors.primaryGreen.withOpacity(0.25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: SueltitoColors.textBlack),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
              decoration: BoxDecoration(
                color: SueltitoColors.primaryGreen,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: SueltitoColors.textWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 0,
      selectedItemColor: SueltitoColors.primaryGreen,
      unselectedItemColor: Colors.black54,
      onTap: (_) {},
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Inicio'),
        BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Movimientos'),
        BottomNavigationBarItem(icon: Icon(Icons.handyman_outlined), label: 'Servicios'),
        BottomNavigationBarItem(icon: Icon(Icons.menu_rounded), label: 'Más'),
      ],
    );
  }
}
