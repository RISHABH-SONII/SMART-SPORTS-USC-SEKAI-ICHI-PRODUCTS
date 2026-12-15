// app_strings.dart

class AppStrings {
  // Common / Global
  static const cancel = "Cancel";
  static const next = "Next";
  static const prev = "Prev";
  static const change = "Change";
  static const usd = "USD";
  static const at = "at";
  static const off = "Off";
  static const loadingLabel = "Loading...";
  static const pleaseFillAllFields = "Please fill in all date and time fields";
  static const english = "English";
  static const moreOptions = "More Options";

  // add_booking_screen
  static const addBooking = "Add Booking";
  static const addBookings = "Add Booking";
  static const selectClub = "Select Club";
  static const selectedClub = "Selected Club";
  static const sportsType = "Sports Type";
  static const noSportsAvailable = "No sports available";
  static const searchByCityAndArea = "Search by area and city";
  static const searchClubAvailability = "Club Availability";
  static const searchByDistanceRange = "Search By Distance Range ";
  static const filtersApplied = "Filters applied successfully!";
  static const interactiveMap = "Interactive Map";
  static const clubLocationAndAreas = "Club locations and areas";
  static const eliteSportsArena = "Elite Sports Arena";
  static const losAngelesCa = "Los Angeles, CA";
  static const discountPercent = "10% Off SPECIAL DISCOUNT";
  static const changeClubSelection =
      "You can change the club selection of your choice from Map.";
  static const clubs = "Clubs";
  static const favourite = "Favourite";
  static const availableSports = "AVAILABLE SPORTS";
  static const coach = "COACH";
  static const clubRating = "Club Rating";
  static const active = "Active";
  static const inActive = "Inactive";
  static const discount = "10% Off";
  static const specialDiscount = "SPECIAL DISCOUNT";
  static const branches = "BRANCHES";
  static const courts = "COURTS";
  static const share = "Share";
  static const shareFeatureComingSoon = "Share feature coming soon!";
  static const coachFeatureComingSoon = "Coach feature coming soon!";
  static const players = "Players";
  static const playersFeatureComingSoon = "Players feature coming soon!";
  static const reviewFeatureComingSoon = "Reviews feature coming soon!";
  static const sponsor = "Sponsor";
  static const reviews = "Reviews";
  static const selectAreaAndCity = "Select Area & City";
  static const fetchingBranches = "Fetching branches...";
  static const retrying = "Retrying...";
  static const pleaseSelectSportAndClub = "Please select sport and club";
  static const apply = "Apply";
  static const selectSport = "Select Sport";
  static const selectCity = "Select City";
  static const noClubsFound = "No clubs found in the defined range";
  static const findingLocation = "Finding your location...";
  static const searchingForClubs = "Searching for clubs...";
  static const retry = "Retry";
  static const fetchingCities = "Fetching cities...";
  static const noCitiesFound = "No cities found";
  static const pleaseCheckConnection =
      "Please check your internet connection or location permissions.";
  static String foundNearbyBranches(int count) => "Found $count nearby branches!";

  // my_booking_screen (Booking Management)
  static const myBookings = "My Bookings";
  static const upcomingBooking = "Upcoming Booking";
  static const archivedBooking = "Archived Booking";
  static const cancelBooking = "Cancel Booking";
  static const cancelBookingConfirmation =
      "Are you sure, You want to cancel the Court Booking ?";
  static const cancellationPolicy =
      "Cancellations made 4 hours or more before the booking time are eligible for a full refund. No refund will be issued for cancellations made within 4 hours of the booking.";
  static const bookingCancelledSuccessfully = "Booking cancelled successfully";
  static const refreshBookings = "Refresh Bookings";
  static const loadingBookings = "Loading your bookings...";
  static const tryAgain = "Try Again";
  static const noMatchesFound = "No matches found";
  static const noBookingsFound = "No bookings found";
  static const clearSearch = "Clear search";
  static const show = "Show";
  static const entries = "Entries";
  static const selectStatus = "Select status";
  static const selectEvent = "Select event";
  static const selectDays = "Select days";
  static const waiting = "Waiting";
  static const confirmed = "Confirmed";
  static const cancelled = "Cancelled";
  static const archived = "Archived";
  static const select = "Select";
  static String noBookingsMatch(String query) =>
      "We couldn't find any bookings matching '$query'";
  static const noUpcomingBookings = "You don't have any upcoming bookings yet.";
  static const noArchivedBookings = "You don't have any archived bookings yet.";
  static const viewBooking = "VIEW BOOKING";
  static const subscribed = "Subscribed";

  // selected_club_booking_screen
  static const bookingDetails = "Booking Details";
  static const clubName = "Club Name";
  static const date = "Date";
  static const selectSlot = "Select Slot";
  static const available = "Available";
  static const rushing = "Rushing";
  static const booked = "Booked";
  static const notAvailable = "Not Available";
  static const slotsAvailable = "Slots Available";
  static const slotsRushing = "Slots Rushing";
  static const slotsNotAvailable = "Slots Not Available";
  static const customizeSlots = "Customize Slots";
  static const bookSingleSlot = "Book Single Slot";
  static const bookMultipleRepeatedSlot = "Book Multiple Repeated Slot";
  static const selectDateForBooking = "Select Date For Booking";
  static const fullSlots = "Full Slots";
  static const wholeMonth = "Whole Month";
  static const fullWeek = "Full Week";
  static const fullDay = "Full Day";
  static const repetitionFrequency = "Repetition Frequency";
  static const everyDay = "Every Day";
  static const everyWeek = "Every Week";
  static const everyMonth = "Every Month";
  static const startDate = "Start Date";
  static const endDate = "End Date";
  static const startTime = "Start Time";
  static const endTime = "End Time";
  static const privilegeSlots = "Privilege Slots";
  static const noPrivilegeSlotsAvailable = "No privilege slots available";
  static const generalSlots = "General Slots";
  static const noGeneralSlotsAvailable = "No general slots available";
  static const selectedSlot = "Selected Slot";
  static const details = "Details";
  static const courtAndTime = "Court & Time";
  static const clearSelection = "Clear Selection";
  static const availableSlots = "AVAILABLE SLOTS";
  static const waitingSlots = "WAITING SLOTS";
  static const notChargedUntilConfirmed = "(Not Charged Until Confirmed)";
  static const slots = "Slots";
  static const proceedingToBookingReview = "Proceeding to booking review...";
  static const proceedingToTimeSlots = "Proceeding to time slots...";
  static const selectedDateFeedback = "Selected: ";
  static const courtLabel = "Court";
  static const slotsSuffix = "Slots";
  static const generalSlot = "General Slot";
  static const privilegeSlot = "Privilege Slot";
  static const fullSlot = "Full Slot";
  static const twentyPercentOff = "20% Off";
  static const privilegeBundleLabel = "Privilege Bundle: ";
  static const privilegeSlotLabel = "Privilege Slot: ";
  static const generalSlotLabel = "General Slot: ";
  static const generalBundleLabel = "General Bundle: ";
  static const privilegeBundle = "Privilege Bundle";
  static const usdPerSlot = "USD/Slot";
  static const selectDate = "Select Date";
  static const errorSelectingDate = "Error selecting date: ";
  static const errorSelectingTime = "Error selecting time: ";
  static const noSchedulesAvailable = "No schedules available for this date.";
  static const selectMonthFromCalendar = "Select Month From Calendar";
  static const selectWeeksFromCalendar = "Select Weeks From Calendar";
  static const selectDatesFromCalendar = "Select Dates From Calendar";

  // booking_review_screen
  static const bookingReview = "Booking Review";
  static const sendRequest = "Send Request";
  static const selectedSlots = "Selected Slots";
  static const proceedToPay = "Proceed To Pay";
  static const totalAmount = "TOTAL AMOUNT";
  static const bookingIdLabel = "Booking ID";
  static const reservedBy = "Reserved By ";
  static const bookingSchedule = "Booking Schedule";
  static const noScheduleInfo = "No schedule info";
  static const bookingAs = "Booking As";
  static const sportType = "Sport Type";
  static const requestStatus = "Request Status";
  static const paymentStatus = "Payment Status";
  static const paid = "Paid";
  static const invoice = "Invoice";
  static const receipt = "Receipt";
  static const pending = "Pending";
  static const accepted = "Accepted";
  static const rejected = "Rejected";

  // coach_request_screen
  static const coachRequest = "Coach Request";
  static const selectCoach = "Select Coach";
  static const allowLocalCoachesLabel =
      "Allow Local Coaches To Apply For The Coaching Role For This Booking.";
  static const noOfCoachRequired = "No Of Coach Required";
  static const noOfCoachRequested = "No Of Coach Requested";
  static const action = "Action";
  static const rating = "Rating";
  static const genderPreference = "Gender Preference";
  static const specialisation = "Specialisation";
  static const coachingExperience = "Coaching Experience";
  static const certification = "Certification";
  static const languageSpoken = "Language Spoken";
  static const availability = "Availability";
  static const distance = "Distance";
  static const hourlySessionRate = "Hourly/Session Rate";
  static const pleaseSelectOneCoach = "Please select at least one coach";
  static const coachSelectionCompleted =
      "Coach selection completed! Proceeding to team definition...";
  static const noCoach = "No Coach";

  // merchandiser_products_screen
  static const purchase = "Purchase";
  static const merchandiser = "Merchandiser";
  static const selectType = "Select Type";
  static const products = "Products";
  static const subtotalUsd = "SUBTOTAL USD ";
  static const productName = "Product Name";
  static const image = "Image";
  static const cost = "Cost";
  static const qty = "Qty";
  static const summary = "Summary";
  static const total = "Total";
  static const productImage = "Product Image";
  static const quantity = "Quantity";

  // repair_services_screen
  static const repairServices = "Repair Services";
  static const repairingCenter = "REPAIRING CENTER";
  static const repairingServices = "REPAIRING SERVICES";
  static const subtotal = "SUBTOTAL";
  static const serviceName = "Service Name";
  static const proceedingToPaymentRepair = "Proceeding to payment for repair services...";
  static const repair = "Repair";

  // collaboration_request_screen
  static const collaborationRequest = "Collaboration Request";
  static const collaborate = "Collaborate";

  // player_stats_screen
  static const age = "Age: ";
  static const primarySport = "Primary Sport";
  static const clubAffiliation = "Club Affiliation";
  static const skillLevel = "Skill Level";
  static const playerStats = "Player Stats";
  static const locationAndDistance = "Location & Distance";
  static const unlockPlayersByUpgrading = "Unlock Players By Upgrading Now.";

  // teams_screen
  static const teams = "Teams";
  static const maxTeamsAllowedLabel = "Max Teams Allowed ";
  static const maxPlayersLabel = "Max Players ";
  static const playersSuffix = " Players";
  static const guestSeatingAvailable = "Guest Seating Available";
  static const maxGuestCapacityLabel = "Max Guest Capacity ";
  static const noOfGuestsInvited = "No Of Guests Invited";

  // sponsorship_screen
  static const sponsorshipsAvailable = "Sponsorship's Available For This Club";
  static const unlockSponsorshipsByUpgrading = "Unlock Sponsorships By Upgrading Now";
  static const request = "Request";
  static const requested = "Requested";
  static const approved = "Approved";

  // other_features
  static const gameEquipments = "Game Equipments";
  static const comingSoonSuffix = "coming soon!";
  static const filter = "Filter";
  static const dateRange = "Date Range";
  static const time = "Time";
  static const days = "Days";
  static const status = "Status";
  static const searchFilters = "Search Filters";
  static const eventName = "Event Name";
  static const timeRange = "Time Range";
  static const applyFilters = "Apply Filters";
  static const pleaseSelectAtLeastOneDay = "Please select at least one day";
  static const slotCustomizationCompleted = "Slot customization completed!";
  static const searchHere = "Search Here";
  static const milesFromVenue = "Miles From Event Venue";

  // calendar_date_components
  static const january = "January";
  static const february = "February";
  static const march = "March";
  static const april = "April";
  static const mayLong = "May";
  static const june = "June";
  static const july = "July";
  static const august = "August";
  static const september = "September";
  static const october = "October";
  static const november = "November";
  static const december = "December";

  static const jan = "Jan";
  static const feb = "Feb";
  static const mar = "Mar";
  static const apr = "Apr";
  static const may = "May";
  static const jun = "Jun";
  static const jul = "Jul";
  static const aug = "Aug";
  static const sep = "Sep";
  static const oct = "Oct";
  static const nov = "Nov";
  static const dec = "Dec";

  static const monday = "Monday";
  static const tuesday = "Tuesday";
  static const wednesday = "Wednesday";
  static const thursday = "Thursday";
  static const friday = "Friday";
  static const saturday = "Saturday";
  static const sunday = "Sunday";

  static const sun = "Sun";
  static const mon = "Mon";
  static const tue = "Tue";
  static const wed = "Wed";
  static const thu = "Thu";
  static const fri = "Fri";
  static const sat = "Sat";

  static const su = "Su";
  static const mo = "Mo";
  static const tu = "Tu";
  static const we = "We";
  static const th = "Th";
  static const fr = "Fr";
  static const sa = "Sa";

  // Clubs and Courts Modules
  static const addNewClub = "Add New Club";
  static const confirmAddClub = "Are you sure you want to add a new club?";
  static const add = "Add";
  static const all = "All";
  static const allClubs = "All Clubs";
  static const myClubs = "My Clubs";
  static const addClub = "Add Club";
  static const clubAddedSuccessfully = "Club added successfully!";
  static const clubDetails = "Club Details";
  static const bookNow = "Book Now";
  static const bookCourt = "Book Court";
  static const favouriteAddedSuccessfully = "Favourite added successfully";
  static const favouriteRemovedSuccessfully = "Favourite removed successfully";
  static const court = "COURT";
  static const addEditCourt = "Add/Edit Court";
  static const clubRatingAndReviews = "Club Rating & Reviews";
  static const export = "Export";
  static const import = "Import";
  static const myCourts = "My Courts";
  static String availableCourtsSport(String sport) => "Available Courts - $sport";
  static String bookTitle(String name) => "Book $name";
  static const noClubsFoundSimple = "No clubs found";
  static const tryChangingSearchOrFilter = "Try changing your search or filter options.";
  static const location = "Location";
  static const chooseSlotToBookCourt = "Choose your preferred time slot to book this court.";
  static const bookingInfo = "Booking Info";
  static const billingMeter = "Billing Meter";
  static const charges = "Charges";
  static const type = "Type";
  static const meter = "Meter";
  static const offer = "Offer";
  static const nearbyClubs = "Nearby Clubs";
  static const ok = "OK";
  static String bookingRequestSent(String name) => "Booking request sent for $name!";
  static String courtBookedUntil(String date) => "This court has bookings until $date.\nYou can book a slot after this date.";
  static const noCourtsAvailableFilters = "No courts available for selected filters";
  static const save = "Save";
}
