class ApiEndpoints {
  static const String login = '/api/Auth/Login';
  static const String getAllDoctors = '/api/Admin/GetAllDoctor';
  static const String getAllPatients = '/api/Admin/GetAllPatients';
  static const String getNotifications = '/api/Admin/GetAdminNotification';
  static const String getDoctorById = '/api/Admin/GetDoctorById';
  static const String getPatientById = '/api/Admin/GetPatientById';
  static const String approveOrDisapprove = '/api/Admin/ApproveOrDisApprove';
    static const String reviewWalletRequest = '/api/Admin/ReviewWalletRequest';
  static const String getAllDoctorsWalletRequests =
      '/api/Admin/GetAllDoctorsWalletRequests';
  static String doctorTransactions(int doctorId) =>
      '/api/Admin/$doctorId/transactions';
  static const String addBalanceToDoctor = '/api/Admin/AddBalanceToDoctor';
  static const String fcmSend = 'https://fcm.googleapis.com/fcm/send';

  // Regions
  static const String getAllRegions = '/BaseLookup/GetAllRegions';
  static const String getRegionPrices = '/api/Admin/GetRegionPrices';
  static const String updateRegionPrices = '/api/Admin/UpdateRegionPrices';
  static const String addRegionPrices = '/api/Admin/AddRegionPrices';
  static const String deleteRegionPrice = '/api/Admin/DeleteRegionPrice';
  static const String sendNotificationAsync = '/api/Auth/SendNotificationAsync';
  static const String markNotificationAsWatched = '/api/Admin/MarkAdminNotificationAsWatched';
}
