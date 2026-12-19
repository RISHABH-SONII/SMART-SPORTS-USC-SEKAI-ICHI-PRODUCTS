class CourtFormModel {
  String courtNumber;
  bool isIndoor;
  String status;
  int discount;
  bool breakAfterEachBooking;
  int breakMinutes;
  int maxPlayers;
  int maxTeams;

  CourtFormModel({
    this.courtNumber = '',
    this.isIndoor = true,
    this.status = 'active',
    this.discount = 0,
    this.breakAfterEachBooking = false,
    this.breakMinutes = 0,
    this.maxPlayers = 0,
    this.maxTeams = 0,
  });
}
