package domain

import (
	"errors"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"
)

const MaxListSearchLength = 100

const (
	listCursorSeparator = "_"
	maxListCursorTagLen = 16
)

var recordNumberPattern = regexp.MustCompile(`^(?:[A-Za-z]{1,8}-|#)?([0-9]{1,18})$`)

var (
	ErrInvalidListCursor = errors.New("invalid list cursor")
	ErrListSearchTooLong = errors.New("list search is too long")
)

type ListCursor struct {
	At  time.Time
	ID  int64
	Tag string
}

func (cursor ListCursor) String() string {
	parts := []string{
		strconv.FormatInt(cursor.At.UnixMicro(), 10),
		strconv.FormatInt(cursor.ID, 10),
	}
	if cursor.Tag != "" {
		parts = append(parts, cursor.Tag)
	}
	return strings.Join(parts, listCursorSeparator)
}

func newRankedCursor(rank int, at time.Time, id int64) ListCursor {
	return ListCursor{At: at, ID: id, Tag: string(rune('a' + rank))}
}

func (cursor ListCursor) Rank() int {
	if len(cursor.Tag) != 1 {
		return 0
	}
	return int(cursor.Tag[0] - 'a')
}

func ParseListCursor(raw string) (*ListCursor, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return nil, nil
	}
	parts := strings.Split(raw, listCursorSeparator)
	if len(parts) < 2 || len(parts) > 3 {
		return nil, ErrInvalidListCursor
	}
	micros, err := strconv.ParseInt(parts[0], 10, 64)
	if err != nil || micros <= 0 {
		return nil, ErrInvalidListCursor
	}
	id, err := strconv.ParseInt(parts[1], 10, 64)
	if err != nil || id <= 0 {
		return nil, ErrInvalidListCursor
	}
	cursor := &ListCursor{At: time.UnixMicro(micros).UTC(), ID: id}
	if len(parts) == 3 {
		if !validCursorTag(parts[2]) {
			return nil, ErrInvalidListCursor
		}
		cursor.Tag = parts[2]
	}
	return cursor, nil
}

func validCursorTag(tag string) bool {
	if tag == "" || len(tag) > maxListCursorTagLen {
		return false
	}
	for _, character := range tag {
		if character < 'a' || character > 'z' {
			return false
		}
	}
	return true
}

type ListQuery struct {
	After  *ListCursor
	Search string
}

func NewListQuery(rawCursor, rawSearch string) (ListQuery, error) {
	cursor, err := ParseListCursor(rawCursor)
	if err != nil {
		return ListQuery{}, err
	}
	search := strings.Join(strings.Fields(rawSearch), " ")
	if utf8.RuneCountInString(search) > MaxListSearchLength {
		return ListQuery{}, ErrListSearchTooLong
	}
	return ListQuery{After: cursor, Search: search}, nil
}

func (query ListQuery) SearchPattern() string {
	if query.Search == "" {
		return ""
	}
	escaped := strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(query.Search)
	return "%" + escaped + "%"
}

func (query ListQuery) SearchRecordID() int64 {
	match := recordNumberPattern.FindStringSubmatch(query.Search)
	if match == nil {
		return 0
	}
	id, err := strconv.ParseInt(match[1], 10, 64)
	if err != nil {
		return 0
	}
	return id
}

type ListPage[T any] struct {
	Items      []T
	NextCursor string
}

func (page ListPage[T]) HasMore() bool {
	return page.NextCursor != ""
}

func NewListPage[T any](rows []T, pageSize int, cursorOf func(T) ListCursor) ListPage[T] {
	if pageSize <= 0 || len(rows) <= pageSize {
		return ListPage[T]{Items: rows}
	}
	items := rows[:pageSize]
	return ListPage[T]{Items: items, NextCursor: cursorOf(items[len(items)-1]).String()}
}
