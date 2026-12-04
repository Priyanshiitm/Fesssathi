// ===== Seller settings: fill these in before publishing =====

/// Your WhatsApp number (with 91), shown on the "Buy Pro" screen. Leave '' to hide the button.
const String kSellerWhatsApp = '';

/// Your UPI ID where shop owners pay for Pro. Leave '' to hide it.
const String kSellerUpi = '';

/// Public URL of your privacy policy (Play Store requires one).
/// After enabling GitHub Pages on the repo, it is https://<username>.github.io/<repo>/privacy.html
const String kPrivacyUrl = '';

/// Prices shown in the app.
const String kPriceMonthly = '₹199 / month';
const String kPriceYearly = '₹1,499 / year';

/// Members allowed on the free plan.
const int kFreeLimit = 25;

/// Secret used to sign Pro activation codes. Must match tools/keygen.py.
/// Keep the repository PRIVATE. Change both values together before your first sale.
const String kProSecret = '28edab2a0186603c571e6dfba036055b';
