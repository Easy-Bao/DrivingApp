package app

import "testing"

func TestGuessablePasswords(t *testing.T) {
	t.Parallel()

	personal := []string{"juan.cruz@example.test", "Juan Dela Cruz", "+639171234567"}
	for _, password := range []string{
		"password", "Password123", "P@ssw0rd!", "12345678", "87654321", "aaaaaaaa", "abababab", "qwertyuiop",
		"qwerty123", "iloveyou2026", "mahalkita1", "1q2w3e4r", "abcdefgh", "easyride1", "rideco2026", "123driver123",
		"juan.cruz", "JuanCruz1", "juandelacruz", "09171234567", "9171234567", "+639171234567",
	} {
		if !isGuessablePassword(password, personal...) {
			t.Errorf("%q was accepted, want it refused", password)
		}
	}
	for _, password := range []string{
		"correct-horse", "secret-8", "Tubig&Apoy47", "juan-loves-mangga", "blue river stone", "kX9!vq2L",
	} {
		if isGuessablePassword(password, personal...) {
			t.Errorf("%q was refused, want it accepted", password)
		}
	}
}

func TestGuessablePasswordsIgnoreAMiddleInitial(t *testing.T) {
	t.Parallel()

	if !isGuessablePassword("juancruz1", "Juan D. Cruz") {
		t.Error("a name without its middle initial was accepted as a password")
	}
}
