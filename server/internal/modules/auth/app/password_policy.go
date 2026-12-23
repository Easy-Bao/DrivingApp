package app

import (
	"slices"
	"strings"
	"unicode"
	"unicode/utf8"
)

const (
	_minPasswordCharacters = 8
	_maxPasswordBytes      = 72
	_minPersonalLength     = 4
	_keyboardRuns          = "01234567890|09876543210|abcdefghijklmnopqrstuvwxyz|qwertyuiop|asdfghjkl|zxcvbnm|1q2w3e4r5t6y7u8i9o0p"
)

var _commonPasswordWords = map[string]struct{}{
	"password": {}, "passw0rd": {}, "p@ssword": {}, "p@ssw0rd": {}, "pass": {}, "mypassword": {},
	"admin": {}, "administrator": {}, "welcome": {}, "letmein": {}, "login": {}, "changeme": {},
	"iloveyou": {}, "ilove": {}, "loveyou": {}, "mahalkita": {}, "mahalko": {}, "princess": {}, "sunshine": {},
	"football": {}, "baseball": {}, "basketball": {}, "superman": {}, "batman": {}, "pokemon": {},
	"dragon": {}, "monkey": {}, "master": {}, "shadow": {}, "michael": {}, "jordan": {}, "charlie": {},
	"computer": {}, "internet": {}, "samsung": {}, "google": {}, "facebook": {}, "trustno": {},
	"philippines": {}, "pilipinas": {}, "pinoy": {}, "qwerty": {}, "qwertyuiop": {}, "qwe": {}, "abc": {},
	"asd": {}, "zxc": {}, "easyride": {}, "rideco": {}, "driver": {}, "passenger": {}, "tricycle": {}, "baobao": {},
}

func validNewPassword(password string) bool {
	return len(password) >= _minPasswordCharacters && len(password) <= _maxPasswordBytes
}

func isGuessablePassword(password string, personal ...string) bool {
	normalized := strings.ToLower(strings.TrimSpace(password))
	if isRepeated(normalized) || isKeyboardRun(normalized) {
		return true
	}
	word := strings.TrimFunc(normalized, func(character rune) bool { return !unicode.IsLetter(character) })
	if _, common := _commonPasswordWords[word]; common {
		return true
	}
	if _, common := _commonPasswordWords[strings.TrimRightFunc(normalized, isNotLetterOrAt)]; common {
		return true
	}
	compact := compactText(normalized)
	for _, value := range personal {
		for _, part := range personalParts(value) {
			if compact == part || compactText(word) == part {
				return true
			}
		}
	}
	return false
}

func isNotLetterOrAt(character rune) bool {
	return !unicode.IsLetter(character) && character != '@'
}

func isRepeated(value string) bool {
	for size := 1; size <= 3 && size < len(value); size++ {
		if strings.Repeat(value[:size], len(value)/size+1)[:len(value)] == value {
			return true
		}
	}
	return false
}

func isKeyboardRun(value string) bool {
	return strings.Contains(_keyboardRuns, value) && !strings.Contains(value, "|")
}

func personalParts(value string) []string {
	normalized := strings.ToLower(strings.TrimSpace(value))
	words := strings.Fields(normalized)
	withoutInitials := slices.DeleteFunc(slices.Clone(words), func(word string) bool {
		return utf8.RuneCountInString(compactText(word)) <= 1
	})
	candidates := append(words, normalized, strings.Join(withoutInitials, ""))
	if localPart, _, isEmail := strings.Cut(normalized, "@"); isEmail {
		candidates = append(candidates, localPart)
	}
	if national, isLocal := strings.CutPrefix(normalized, "+63"); isLocal {
		candidates = append(candidates, national, "0"+national)
	}
	parts := make([]string, 0, len(candidates))
	for _, candidate := range candidates {
		if compact := compactText(candidate); len(compact) >= _minPersonalLength {
			parts = append(parts, compact)
		}
	}
	return parts
}

func compactText(value string) string {
	return strings.Map(func(character rune) rune {
		if unicode.IsLetter(character) || unicode.IsDigit(character) {
			return character
		}
		return -1
	}, value)
}
