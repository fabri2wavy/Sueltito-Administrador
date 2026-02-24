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
            fontSize: 22,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: Image.asset(
                'assets/images/logo_bus.png',
                package: 'sueltito_shared',
                height: 24,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- SECCIÓN 1: TARJETAS NFC ---
            const _SectionHeader(
              title: 'Tarjetas Contacto',
              icon: Icons.nfc_rounded,
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2, // 2 columnas
              crossAxisSpacing: 16, // Espacio horizontal
              mainAxisSpacing: 16, // Espacio vertical
              childAspectRatio:
                  1.1, // Proporción de las tarjetas (casi cuadradas)
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _ModernCard(
                  icon: Icons.add_circle_outline_rounded,
                  label: 'Registrar\nNFC',
                  onTap: () => context.push('/nfc/register'),
                ),
                _ModernCard(
                  icon: Icons.edit_note_rounded,
                  label: 'Modificar\nNFC',
                  onTap: () {},
                ),
                _ModernCard(
                  icon: Icons.list_alt_rounded,
                  label: 'Listar\nTags',
                  onTap: () => context.push('/nfc/list'),
                ),
                _ModernCard(
                  icon: Icons.delete_outline_rounded,
                  label: 'Dar baja\nNFC',
                  iconColor: Colors
                      .redAccent, // Toque UX: Color rojo para acciones destructivas
                  onTap: () {},
                ),
              ],
            ),

            const SizedBox(height: 32),

            // --- SECCIÓN 2: NEGOCIO ---
            const _SectionHeader(
              title: 'Negocio',
              icon: Icons.storefront_rounded,
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _ModernCard(
                  icon: Icons.add_business_rounded,
                  label: 'Registrar\nNegocio',
                  onTap: () => context.push('/negocio/check-tag'),
                ),
                _ModernCard(
                  icon: Icons.edit_location_alt_rounded,
                  label: 'Modificar\nNegocio',
                  onTap: () {},
                ),
                _ModernCard(
                  icon: Icons.domain_disabled_rounded,
                  label: 'Baja\nNegocio',
                  iconColor: Colors.redAccent,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
      bottomNavigationBar: _BottomNav(),
    );
  }
}

// --- WIDGETS DE UI/UX ---

// 1. Título de sección limpio y moderno
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: SueltitoColors.primaryGreen, size: 24),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: SueltitoColors.textBlack,
            letterSpacing: 0.2, // UX: Mejora la legibilidad de títulos
          ),
        ),
      ],
    );
  }
}

// 2. La nueva tarjeta de Dashboard (Estilo HomeKit)
class _ModernCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  const _ModernCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? SueltitoColors.primaryGreen;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20), // Bordes bien redondeados
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04), // Sombra ultra suave
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          splashColor: effectiveIconColor.withOpacity(0.1),
          highlightColor: effectiveIconColor.withOpacity(0.05),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Icono arriba a la izquierda
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: effectiveIconColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: effectiveIconColor, size: 26),
                ),
                // Texto abajo a la izquierda
                Text(
                  label,
                  style: const TextStyle(
                    color: SueltitoColors.textBlack,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    height: 1.2, // Interlineado para las dos líneas
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 3. BottomNav (Sin cambios funcionales, solo limpieza)
class _BottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: 0,
        elevation: 0,
        backgroundColor: Colors.white,
        selectedItemColor: SueltitoColors.primaryGreen,
        unselectedItemColor: Colors.black45,
        type: BottomNavigationBarType.fixed, // UX: Evita que los iconos salten
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 11,
        ),
        onTap: (_) {},
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'Movimientos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.handyman_rounded),
            label: 'Servicios',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.menu_rounded), label: 'Más'),
        ],
      ),
    );
  }
}
