package legalname

import (
	"regexp"
	"strings"
	"unicode"
	"unicode/utf8"
)

const (
	FormatMessage = "Use your first name, middle initial and last name, like Juan D. Cruz."

	_maxLength = 100
)

// Accepts one or more first names, a single middle initial with a period, and one or more last names.
var _pattern = regexp.MustCompile(
	`^(?:\p{L}[\p{L}\p{M}'’-]+\.? )+\p{L}\p{M}*\.(?: \p{L}[\p{L}\p{M}'’-]+\.?)+$`,
)

func Normalize(raw string) (string, bool) {
	words := strings.Fields(raw)
	for index, word := range words {
		first, size := utf8.DecodeRuneInString(word)
		words[index] = string(unicode.ToUpper(first)) + word[size:]
	}
	name := strings.Join(words, " ")
	if utf8.RuneCountInString(name) > _maxLength || !_pattern.MatchString(name) {
		return "", false
	}
	return name, true
}
