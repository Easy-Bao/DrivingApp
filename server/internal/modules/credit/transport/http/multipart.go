package http

import (
	"errors"
	"io"
	"math"
	"mime/multipart"
	"net/http"
)

const (
	_maxTextFieldBytes = 512
	_maxMultipartParts = 8
)

var (
	errImageTooLarge     = errors.New("image is too large")
	errInvalidMultipart  = errors.New("invalid multipart form")
	errDuplicateFormPart = errors.New("duplicate multipart field")
)

type uploadedForm struct {
	fields      map[string]string
	file        []byte
	filePresent bool
	contentType string
}

func readUploadForm(
	request *http.Request,
	fileField string,
	textFields []string,
	maxFileBytes int64,
) (uploadedForm, error) {
	reader, err := request.MultipartReader()
	if err != nil {
		return uploadedForm{}, errInvalidMultipart
	}
	allowed := make(map[string]bool, len(textFields))
	for _, name := range textFields {
		allowed[name] = true
	}
	form := uploadedForm{fields: make(map[string]string, len(textFields))}
	fileSeen := false
	for range _maxMultipartParts {
		part, err := reader.NextPart()
		if errors.Is(err, io.EOF) {
			return form, nil
		}
		if err != nil {
			return uploadedForm{}, multipartError(err)
		}
		err = readPart(part, fileField, allowed, maxFileBytes, &form, &fileSeen)
		_ = part.Close()
		if err != nil {
			return uploadedForm{}, err
		}
	}
	return uploadedForm{}, errInvalidMultipart
}

func readPart(
	part *multipart.Part,
	fileField string,
	allowed map[string]bool,
	maxFileBytes int64,
	form *uploadedForm,
	fileSeen *bool,
) error {
	name := part.FormName()
	if name == fileField {
		if *fileSeen || part.FileName() == "" {
			return errDuplicateFormPart
		}
		*fileSeen = true
		content, err := io.ReadAll(io.LimitReader(part, withLookahead(maxFileBytes)))
		if err != nil {
			return multipartError(err)
		}
		if int64(len(content)) > maxFileBytes {
			return errImageTooLarge
		}
		form.file = content
		form.filePresent = true
		form.contentType = part.Header.Get("Content-Type")
		return nil
	}
	if !allowed[name] || part.FileName() != "" {
		return errInvalidMultipart
	}
	if _, exists := form.fields[name]; exists {
		return errDuplicateFormPart
	}
	value, err := io.ReadAll(io.LimitReader(part, _maxTextFieldBytes+1))
	if err != nil {
		return multipartError(err)
	}
	if len(value) > _maxTextFieldBytes {
		return errInvalidMultipart
	}
	form.fields[name] = string(value)
	return nil
}

func multipartError(err error) error {
	if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
		return errImageTooLarge
	}
	return errInvalidMultipart
}

func withLookahead(limit int64) int64 {
	if limit == math.MaxInt64 {
		return limit
	}
	return limit + 1
}
