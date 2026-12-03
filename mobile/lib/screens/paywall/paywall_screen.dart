import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme.dart';
import '../../services/subscription_service.dart';


class PaywallScreen extends StatefulWidget {
  final bool fromOnboarding;
  const PaywallScreen({super.key, this.fromOnboarding = false});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  Offerings? _offerings;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _fetchOfferings();
  }

  @override
  void dispose() {

    super.dispose();
  }

  Future<void> _fetchOfferings() async {
    final offerings = await SubscriptionService.getOfferings();
    if (mounted) {
      setState(() {
        _offerings = offerings;
        _isLoading = false;
      });
    }
  }

  Future<void> _purchasePackage(Package package) async {
    setState(() => _isLoading = true);
    final success = await SubscriptionService.purchasePackage(package);
    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        if (widget.fromOnboarding) {
          final loggedIn = Supabase.instance.client.auth.currentSession != null;
          context.go(loggedIn ? '/home' : '/signup');
        } else {
          Navigator.of(context).pop(); // Go back after successful purchase
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Welcome to FitForge PRO!'), backgroundColor: AppColors.primary),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Purchase failed or cancelled.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _restorePurchases() async {
    setState(() => _isLoading = true);
    final success = await SubscriptionService.restorePurchases();
    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        if (widget.fromOnboarding) {
          final loggedIn = Supabase.instance.client.auth.currentSession != null;
          context.go(loggedIn ? '/home' : '/signup');
        } else {
          Navigator.of(context).pop();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Purchases restored successfully! Welcome back to PRO.'), backgroundColor: AppColors.primary),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No active subscriptions found to restore.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: widget.fromOnboarding
            ? null
            : IconButton(
                icon: const Icon(Icons.close, color: AppColors.textHeader),
                onPressed: () => Navigator.of(context).pop(),
              ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
        : SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.bolt, size: 80, color: AppColors.primary),
            const SizedBox(height: 16),
            const Text(
              'Unlock Your Full Potential with FitForge PRO',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textHeader, fontSize: 28, fontWeight: FontWeight.bold, height: 1.2),
            ),
            const SizedBox(height: 40),
            _buildFeatureRow(Icons.fitness_center, 'Unlimited AI Workout Generations'),
            const SizedBox(height: 20),
            _buildFeatureRow(Icons.restaurant, 'Unlimited AI Meal Plans'),
            const SizedBox(height: 20),
            _buildFeatureRow(Icons.chat_bubble, '24/7 Access to AI Fitness Coach'),
            const SizedBox(height: 20),
            _buildFeatureRow(Icons.block, 'Completely Ad-Free Experience'),
            const SizedBox(height: 48),
            if (_offerings != null && _offerings!.current != null)
              ..._offerings!.current!.availablePackages.map((package) {
                final isMonthly = package.packageType == PackageType.monthly;
                final introPrice = package.storeProduct.introductoryPrice?.priceString ?? '₹5';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPriceButton(
                        context: context,
                        title: isMonthly ? 'Start 3-Day Trial' : 'Yearly Plan',
                        price: isMonthly ? introPrice : '${package.storeProduct.priceString}/year',
                        isPopular: package.packageType == PackageType.annual,
                        onTap: () => _purchasePackage(package),
                      ),
                      if (isMonthly)
                        Padding(
                          padding: const EdgeInsets.only(top: 6.0),
                          child: Text(
                            'Then ${package.storeProduct.priceString}/month',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList()
            else
              const Text('No subscription packages available right now.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textHeader)),
              
            const SizedBox(height: 24),
            TextButton(
              onPressed: _restorePurchases,
              child: const Text(
                'Restore Purchases',
                style: TextStyle(color: AppColors.textSecondary, decoration: TextDecoration.underline),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.textHeader, fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceButton({
    required BuildContext context,
    required String title,
    required String price,
    required bool isPopular,
    required VoidCallback onTap,
  }) {
    // Google Play appends the app name in parentheses, e.g., "Monthly (FitForge: AI Fitness & Diet)"
    // Let's strip out anything inside parentheses for a cleaner UI.
    String cleanTitle = title.replaceAll(RegExp(r'\s*\(.*?\)'), '');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isPopular ? AppColors.primary.withOpacity(0.1) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPopular ? AppColors.primary : AppColors.border,
            width: isPopular ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cleanTitle,
                    style: TextStyle(
                      color: isPopular ? AppColors.primary : AppColors.textHeader, 
                      fontSize: 18, 
                      fontWeight: FontWeight.bold
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (isPopular)
                    const Padding(
                      padding: EdgeInsets.only(top: 4.0),
                      child: Text('BEST VALUE', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Text(price, style: const TextStyle(color: AppColors.textHeader, fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
