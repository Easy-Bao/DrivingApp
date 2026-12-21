package photo

import (
	"bytes"
	"encoding/binary"
	"errors"
	"hash/crc32"
	"image"
	"image/color"
	"image/jpeg"
	"image/png"
	"testing"
)

func testImage(width, height int) image.Image {
	picture := image.NewRGBA(image.Rect(0, 0, width, height))
	for y := range height {
		for x := range width {
			picture.Set(x, y, color.RGBA{R: uint8(x * 7), G: uint8(y * 5), B: uint8(x ^ y), A: 255})
		}
	}
	return picture
}

func jpegBytes(t testing.TB, width, height int) []byte {
	t.Helper()
	var buffer bytes.Buffer
	if err := jpeg.Encode(&buffer, testImage(width, height), nil); err != nil {
		t.Fatal(err)
	}
	return buffer.Bytes()
}

func pngBytes(t testing.TB, width, height int) []byte {
	t.Helper()
	var buffer bytes.Buffer
	if err := png.Encode(&buffer, testImage(width, height)); err != nil {
		t.Fatal(err)
	}
	return buffer.Bytes()
}

func jpegSegment(marker byte, payload []byte) []byte {
	segment := []byte{0xff, marker, 0, 0}
	binary.BigEndian.PutUint16(segment[2:], uint16(len(payload)+2))
	return append(segment, payload...)
}

func pngChunk(name string, payload []byte) []byte {
	chunk := binary.BigEndian.AppendUint32(nil, uint32(len(payload)))
	chunk = append(append(chunk, name...), payload...)
	return binary.BigEndian.AppendUint32(chunk, crc32.ChecksumIEEE(chunk[4:]))
}

func insert(content []byte, at int, extra ...[]byte) []byte {
	result := append([]byte(nil), content[:at]...)
	for _, part := range extra {
		result = append(result, part...)
	}
	return append(result, content[at:]...)
}

func littleEndianExif(orientation byte) []byte {
	exif := []byte(_exifHeader + "II\x2a\x00\x08\x00\x00\x00\x01\x00")
	exif = append(exif, 0x12, 0x01, 3, 0, 1, 0, 0, 0, orientation, 0, 0, 0, 0, 0, 0, 0)
	return append(exif, "GPS-SECRET-PLACE"...)
}

func TestCleanJPEGRemovesHiddenDataAndKeepsPixelsAndOrientation(t *testing.T) {
	t.Parallel()

	original := jpegBytes(t, 640, 480)
	dirty := insert(original, 2,
		jpegSegment(0xe1, littleEndianExif(6)),
		jpegSegment(0xe1, []byte("http://ns.adobe.com/xap/1.0/\x00SECRET")),
		jpegSegment(0xfe, []byte("SECRET comment")),
	)
	dirty = append(dirty, "<script>SECRET</script>"...)

	cleaned, err := Clean(dirty, "image/jpeg")
	if err != nil {
		t.Fatal(err)
	}
	if bytes.Contains(cleaned, []byte("SECRET")) {
		t.Fatal("hidden data survived cleaning")
	}
	if got := exifOrientation(cleaned[6:]); got != 6 {
		t.Fatalf("orientation = %d, want 6", got)
	}
	assertSamePixels(t, original, cleaned)
	again, err := Clean(cleaned, "image/jpeg")
	if err != nil || !bytes.Equal(again, cleaned) {
		t.Fatalf("cleaning twice changed the photo: %v", err)
	}
}

func TestCleanPNGRemovesHiddenData(t *testing.T) {
	t.Parallel()

	original := pngBytes(t, 640, 480)
	afterHeader := len(_pngSignature) + _pngChunkOverhead + 13
	dirty := insert(original, afterHeader, pngChunk("tEXt", []byte("Location\x00SECRET")), pngChunk("eXIf", []byte("SECRET")))
	dirty = append(dirty, "SECRET"...)

	cleaned, err := Clean(dirty, "image/png")
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(cleaned, original) {
		t.Fatal("cleaned photo differs from the original without its hidden data")
	}
}

func TestCleanRefusesUnusablePhotos(t *testing.T) {
	t.Parallel()

	jpegPhoto, pngPhoto := jpegBytes(t, 640, 480), pngBytes(t, 640, 480)
	corrupt := bytes.Clone(pngPhoto)
	corrupt[len(corrupt)/2] ^= 0xff
	for name, test := range map[string]struct {
		content     []byte
		contentType string
		want        error
	}{
		"only a signature":  {content: []byte{0xff, 0xd8, 0xff, 0xe0}, contentType: "image/jpeg", want: ErrUnreadable},
		"cut off jpeg":      {content: jpegPhoto[:len(jpegPhoto)/2], contentType: "image/jpeg", want: ErrUnreadable},
		"cut off png":       {content: pngPhoto[:len(pngPhoto)/2], contentType: "image/png", want: ErrUnreadable},
		"corrupt png":       {content: corrupt, contentType: "image/png", want: ErrUnreadable},
		"wrong type":        {content: pngPhoto, contentType: "image/jpeg", want: ErrUnreadable},
		"thumbnail":         {content: jpegBytes(t, 640, 479), contentType: "image/jpeg", want: ErrTooSmall},
		"oversized picture": {content: jpegBytes(t, MaxLongSide+1, 8), contentType: "image/jpeg", want: ErrTooLarge},
	} {
		if _, err := Clean(test.content, test.contentType); !errors.Is(err, test.want) {
			t.Errorf("%s: error = %v, want %v", name, err, test.want)
		}
	}
}

func assertSamePixels(t *testing.T, left, right []byte) {
	t.Helper()
	first, _, err := image.Decode(bytes.NewReader(left))
	if err != nil {
		t.Fatal(err)
	}
	second, _, err := image.Decode(bytes.NewReader(right))
	if err != nil {
		t.Fatal(err)
	}
	for y := range first.Bounds().Dy() {
		for x := range first.Bounds().Dx() {
			if first.At(x, y) != second.At(x, y) {
				t.Fatalf("pixel (%d, %d) changed", x, y)
			}
		}
	}
}

func FuzzClean(f *testing.F) {
	f.Add(jpegBytes(f, 480, 480), true)
	f.Add(pngBytes(f, 480, 480), false)
	f.Fuzz(func(t *testing.T, content []byte, isJPEG bool) {
		contentType := "image/png"
		if isJPEG {
			contentType = "image/jpeg"
		}
		cleaned, err := Clean(content, contentType)
		if err != nil {
			return
		}
		if len(cleaned) > len(content)+36 {
			t.Fatalf("cleaned photo grew from %d to %d bytes", len(content), len(cleaned))
		}
		again, err := Clean(cleaned, contentType)
		if err != nil || !bytes.Equal(again, cleaned) {
			t.Fatalf("cleaning is not stable: %v", err)
		}
	})
}
