class ApiRoutes {
  static const String login = '/login';
  static String profile = '/Profile';
  static String profileUpdate = '/Profile/update';
  static String profilePictureUpload = '/Profile/update/image';

  static String collegeList = '/Institution/college/list';
  static String schoolList = '/Institution/school/list';

  static String registeredEvents = '/registration';
  static String registrationTeam = '/registration/team';
  static String teams = '/Team';
  static String teamById(int id) => '/Team/$id';
  static String resultsByEvent(int eventId) => '/Result/event/$eventId';
  static String resultsOut = '/events/results_out';
  static String resultsOutUser = '/events/results_out/user';
}
