import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../models/models.dart';
import '../constants.dart';
import '../theme.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.empresa,
    this.compact = false,
    this.hero = false,
  });

  final EmpresaConfig empresa;
  final bool compact;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final logoH = hero ? 72.0 : (compact ? 40.0 : 56.0);
    final logoW = logoH * 1.75;
    final nameStyle = hero
        ? Theme.of(context).textTheme.headlineLarge
        : (compact
            ? Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                )
            : Theme.of(context).textTheme.headlineSmall);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LogoMark(url: empresa.logoUrl, width: logoW, height: logoH),
        SizedBox(width: compact ? 10 : 14),
        Flexible(
          child: Text(
            empresa.nome,
            style: nameStyle?.copyWith(color: AppColors.ink),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class BrandHero extends StatelessWidget {
  const BrandHero({super.key, required this.empresa});

  final EmpresaConfig empresa;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LogoMark(
          url: empresa.logoUrl,
          width: 300,
          height: 170,
          radius: 18,
        ),
        const SizedBox(height: 18),
        Text(
          empresa.nome,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.ink,
                height: 1.1,
                letterSpacing: 1.2,
              ),
        ),
      ],
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark({
    required this.url,
    required this.width,
    required this.height,
    this.radius = 12,
  });

  final String? url;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final hasRemote = url != null &&
        url!.isNotEmpty &&
        !url!.startsWith('demo-logo:') &&
        !url!.startsWith('demo-foto:') &&
        (url!.startsWith('http://') || url!.startsWith('https://'));

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: Colors.black,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: hasRemote
          ? Image.network(url!, fit: BoxFit.cover)
          : Image.asset(
              AppConstants.brandLogoAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(
                Icons.directions_car_filled_rounded,
                size: height * 0.48,
                color: AppColors.primary,
              ),
            ),
    );
  }
}

class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    if (!store.isDemo) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: AppColors.primaryDark,
      child: const Text(
        'Modo demo — configure SUPABASE_URL e SUPABASE_ANON_KEY para nuvem',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }
}
