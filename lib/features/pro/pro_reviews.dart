import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';

/// Whether the paywall may render the invented sample reviews and rating.
///
/// Defaults to [kShowSampleProReviews] (debug builds only), so a release build
/// shows no social proof at all. A provider so a widget test can prove both the
/// hidden and the visible mode without changing a compile-time constant.
///
/// **TODO(release):** replace the sample list with real Play Store data, or keep
/// this false forever. The caption stays visible whenever the sample is shown.
final Provider<bool> showSampleProReviewsProvider = Provider<bool>(
  (Ref ref) => kShowSampleProReviews,
);
