/// Shared category definitions used across the app
class CategoryConstants {
  static const List<String> categories = [
    'Unassigned',
    'Food',
    'Food & Dining',
    'Entertainment',
    'Transport',
    'Shopping',
    'Bills & Utilities',
    'Rent / Housing',
    'Healthcare',
    'Education',
    'Income',
    'Cashback',
    'Others',
  ];

  /// Normalize category names (handles old/new format mismatches)
  static String normalize(String? category) {
    if (category == null || category.isEmpty) return 'Unassigned';
    
    final normalized = category.trim();
    
    // Map old names to new standardized names
    const Map<String, String> categoryMap = {
      'food': 'Food',
      'dining': 'Food & Dining',
      'transport': 'Transport',
      'shopping': 'Shopping',
      'bills': 'Bills & Utilities',
      'utilities': 'Bills & Utilities',
      'rent': 'Rent / Housing',
      'housing': 'Rent / Housing',
      'health': 'Healthcare',
      'healthcare': 'Healthcare',
      'education': 'Education',
      'income': 'Income',
      'cashback': 'Cashback',
      'others': 'Others',
      'unassigned': 'Unassigned',
    };
    
    final found = categoryMap[normalized.toLowerCase()];
    if (found != null) return found;
    
    // If not in map, use as-is if it's in our categories list
    if (categories.contains(normalized)) return normalized;
    
    // Otherwise default to Others
    return 'Others';
  }
}
