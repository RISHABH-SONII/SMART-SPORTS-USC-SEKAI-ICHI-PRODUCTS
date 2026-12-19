// app_error_strings.dart

class AppErrorStrings {
  // Common Errors
  static const String somethingWentWrong = "Something went wrong";

  // add_booking_screen
  static const String failedToLoadSports = "Failed to load sports";
  static const String failedToLoadClubs = "Failed to load clubs";
  static const String failedToLoadBranches = "Failed to load branches";
  static const String nearbySearchMaintenance = "The nearby search API is currently under maintenance. We are updating our systems to serve you better. Please try again later.";
  static const String clubSearchUnavailable = "Club search unavailable. Try again later.";
  static const String couldNotGetLocation = "Could not get your location. Showing default area.";
  static const String locationNotSelected = "Please select a location/city to continue";
  static const String locationNotFound = "Location not found";
  static const String failedToLoadCities = "Failed to load cities";
  static const String failedToGetLocation = "Failed to get location. Please enable location services.";

  // my_booking_screen
  static const String failedToLoadBookings = "Failed to load bookings. Please check your connection.";
  static String errorLoadingBookings(String error) => "Error loading bookings: $error";

  // selected_club_booking_screen
  static const String failedToLoadSlots = "Failed to load slots";
  static const String selectSlotToContinue = "Please select a slot from Full Slots, Privilege Slots, or General Slots to continue";
}
