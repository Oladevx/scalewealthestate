import 'package:scalewealthestate/models/company.dart';

class SubscriptionGuard {
  /// Checks whether a company can create a new lead
  static bool canCreateLead(Company company, int currentLeadCount) {
    if (company.isSuspended) return false;
    final limit = company.effectiveLeadLimit;
    if (limit == -1 || limit >= 999999) return true; // unlimited
    return currentLeadCount < limit;
  }

  /// Checks whether a company can invite/add more staff or partners
  static bool canInviteStaff(Company company, int currentStaffCount) {
    if (company.isSuspended) return false;
    final limit = company.plan.maxPartners;
    if (limit == -1 || limit >= 999999) return true;
    return currentStaffCount < limit;
  }

  /// Checks whether a company can add more property listings
  static bool canCreateListing(Company company, int currentListingCount) {
    if (company.isSuspended) return false;
    final limit = company.plan.maxListings;
    if (limit == -1 || limit >= 999999) return true;
    return currentListingCount < limit;
  }

  /// Checks whether a company has access to a specific premium feature
  static bool canAccessFeature(Company company, String featureName) {
    if (company.isSuspended) return false;
    final premiumFeatures = ['bulk_messaging', 'academy', 'analytics', 'campaigns'];
    if (premiumFeatures.contains(featureName.toLowerCase())) {
      final tier = company.subscriptionTier.toLowerCase();
      return tier == 'growth' || tier == 'enterprise';
    }
    return true;
  }
}
