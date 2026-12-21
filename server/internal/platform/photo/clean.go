package photo

import (
	"bytes"
	"encoding/binary"
	"errors"
	"hash/crc32"
	"image"
	_ "image/jpeg"
	_ "image/png"
)

const (
	MinShortSide = 480
	MaxLongSide  = 8000

	_exifHeader       = "Exif\x00\x00"
	_iccHeader        = "ICC_PROFILE\x00"
	_orientationTag   = 0x0112
	_uprightPhoto     = 1
	_pngSignature     = "\x89PNG\r\n\x1a\n"
	_pngChunkOverhead = 12
)

var (
	ErrUnreadable = errors.New("photo is damaged or incomplete")
	ErrTooSmall   = errors.New("photo is too small to read")
	ErrTooLarge   = errors.New("photo dimensions are too large")
)

var _keptPNGChunks = map[string]struct{}{
	"IHDR": {}, "PLTE": {}, "IDAT": {}, "IEND": {}, "tRNS": {}, "gAMA": {}, "cHRM": {}, "sRGB": {}, "iCCP": {}, "sBIT": {}, "pHYs": {},
}

func Clean(content []byte, contentType string) ([]byte, error) {
	config, format, err := image.DecodeConfig(bytes.NewReader(content))
	if err != nil || "image/"+format != contentType {
		return nil, ErrUnreadable
	}
	if max(config.Width, config.Height) > MaxLongSide {
		return nil, ErrTooLarge
	}
	if min(config.Width, config.Height) < MinShortSide {
		return nil, ErrTooSmall
	}
	if format == "png" {
		return cleanPNG(content)
	}
	return cleanJPEG(content)
}

func cleanJPEG(content []byte) ([]byte, error) {
	if len(content) < 4 || content[0] != 0xff || content[1] != 0xd8 {
		return nil, ErrUnreadable
	}
	cleaned := make([]byte, 0, len(content))
	cleaned = append(cleaned, content[:2]...)
	scanned := false
	for offset := 2; offset+1 < len(content); {
		if content[offset] != 0xff {
			return nil, ErrUnreadable
		}
		marker := content[offset+1]
		switch {
		case marker == 0xff:
			offset++
			continue
		case marker == 0xd9:
			if !scanned {
				return nil, ErrUnreadable
			}
			return append(cleaned, 0xff, 0xd9), nil
		case marker == 0x00, marker == 0x01, marker >= 0xd0 && marker <= 0xd8:
			return nil, ErrUnreadable
		}
		if offset+4 > len(content) {
			return nil, ErrUnreadable
		}
		length := int(binary.BigEndian.Uint16(content[offset+2:]))
		end := offset + 2 + length
		if length < 2 || end > len(content) {
			return nil, ErrUnreadable
		}
		segment, payload := content[offset:end], content[offset+4:end]
		if marker == 0xda {
			scanned = true
			end = scanEnd(content, end)
			segment = content[offset:end]
		}
		cleaned = append(cleaned, keptJPEGSegment(marker, segment, payload)...)
		offset = end
	}
	return nil, ErrUnreadable
}

func scanEnd(content []byte, offset int) int {
	for ; offset+1 < len(content); offset++ {
		if content[offset] != 0xff {
			continue
		}
		next := content[offset+1]
		if next == 0x00 || next == 0xff || next >= 0xd0 && next <= 0xd7 {
			continue
		}
		return offset
	}
	return len(content)
}

func keptJPEGSegment(marker byte, segment, payload []byte) []byte {
	switch {
	case marker == 0xe1:
		return orientationSegment(payload)
	case marker == 0xe2 && bytes.HasPrefix(payload, []byte(_iccHeader)):
		return segment
	case marker == 0xe0, marker == 0xee:
		return segment
	case marker == 0xfe, marker >= 0xe0 && marker <= 0xef:
		return nil
	default:
		return segment
	}
}

func orientationSegment(payload []byte) []byte {
	orientation := exifOrientation(payload)
	if orientation <= _uprightPhoto || orientation > 8 {
		return nil
	}
	segment := []byte{0xff, 0xe1, 0, 34}
	segment = append(segment, _exifHeader...)
	segment = append(segment, "MM\x00\x2a\x00\x00\x00\x08"...)
	return append(segment, 0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, byte(orientation), 0, 0, 0, 0, 0, 0)
}

func exifOrientation(payload []byte) int {
	tiff, isExif := bytes.CutPrefix(payload, []byte(_exifHeader))
	if !isExif || len(tiff) < 8 {
		return _uprightPhoto
	}
	var order binary.ByteOrder = binary.BigEndian
	if string(tiff[:2]) == "II" {
		order = binary.LittleEndian
	} else if string(tiff[:2]) != "MM" {
		return _uprightPhoto
	}
	directory := uint64(order.Uint32(tiff[4:]))
	if directory+2 > uint64(len(tiff)) {
		return _uprightPhoto
	}
	entries := uint64(order.Uint16(tiff[directory:]))
	for index := range entries {
		start := directory + 2 + index*12
		if start+12 > uint64(len(tiff)) {
			break
		}
		if order.Uint16(tiff[start:]) == _orientationTag {
			return int(order.Uint16(tiff[start+8:]))
		}
	}
	return _uprightPhoto
}

func cleanPNG(content []byte) ([]byte, error) {
	if !bytes.HasPrefix(content, []byte(_pngSignature)) {
		return nil, ErrUnreadable
	}
	cleaned := make([]byte, 0, len(content))
	cleaned = append(cleaned, _pngSignature...)
	hasPixels := false
	for rest := content[len(_pngSignature):]; len(rest) >= _pngChunkOverhead; {
		size := uint64(binary.BigEndian.Uint32(rest)) + _pngChunkOverhead
		if size > uint64(len(rest)) {
			return nil, ErrUnreadable
		}
		chunk := rest[:size]
		if crc32.ChecksumIEEE(chunk[4:size-4]) != binary.BigEndian.Uint32(chunk[size-4:]) {
			return nil, ErrUnreadable
		}
		name := string(chunk[4:8])
		if _, kept := _keptPNGChunks[name]; kept {
			cleaned = append(cleaned, chunk...)
		}
		hasPixels = hasPixels || name == "IDAT"
		if name == "IEND" {
			if !hasPixels {
				return nil, ErrUnreadable
			}
			return cleaned, nil
		}
		rest = rest[size:]
	}
	return nil, ErrUnreadable
}
