package http

import (
	"errors"
	"net/http"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

func listQueryFromRequest(w http.ResponseWriter, r *http.Request) (domain.ListQuery, bool) {
	values := r.URL.Query()
	query, err := domain.NewListQuery(values.Get("cursor"), values.Get("q"))
	switch {
	case err == nil:
		return query, true
	case errors.Is(err, domain.ErrListSearchTooLong):
		response.Error(w, http.StatusBadRequest, "Search is too long. Use 100 characters or fewer.")
	default:
		response.Error(w, http.StatusBadRequest, "This list link is no longer valid. Reload the page.")
	}
	return domain.ListQuery{}, false
}

func listPageBody[T, R any](page domain.ListPage[T], toResponse func(T) R) map[string]any {
	items := make([]R, 0, len(page.Items))
	for _, item := range page.Items {
		items = append(items, toResponse(item))
	}
	return map[string]any{
		"items":       items,
		"has_more":    page.HasMore(),
		"next_cursor": page.NextCursor,
	}
}

func writeListPage[T, R any](w http.ResponseWriter, page domain.ListPage[T], toResponse func(T) R) {
	response.JSON(w, http.StatusOK, listPageBody(page, toResponse))
}
