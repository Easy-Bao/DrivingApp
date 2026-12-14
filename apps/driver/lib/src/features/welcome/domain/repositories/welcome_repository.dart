abstract interface class WelcomeRepository {
  bool get hasSeenWelcome;

  Future<void> markWelcomeSeen();
}
