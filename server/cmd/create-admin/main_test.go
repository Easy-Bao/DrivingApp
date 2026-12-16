package main

import (
	"bytes"
	"context"
	"strings"
	"testing"
)

func TestPrepareAccountValidatesInput(t *testing.T) {
	for _, test := range []struct {
		name string
		opts options
		in   string
		want string
	}{
		{name: "email", opts: options{email: "not-an-email", name: "Ops", phone: "+63917"}, want: "-email"},
		{name: "display name", opts: options{email: "ops@example.test", name: "  ", phone: "+63917"}, want: "-name"},
		{name: "phone", opts: options{email: "ops@example.test", name: "Ops"}, want: "-phone"},
		{name: "short password", opts: options{email: "ops@example.test", name: "Ops", phone: "+63917", passwordStdin: true}, in: "short\n", want: "8 to 72"},
	} {
		if _, err := prepareAccount(test.opts, strings.NewReader(test.in)); err == nil || !strings.Contains(err.Error(), test.want) {
			t.Fatalf("%s: error = %v, want %q", test.name, err, test.want)
		}
	}
}

func TestPrepareAccountNormalizesAndChoosesPassword(t *testing.T) {
	generated, err := prepareAccount(options{email: "  Ops@Example.TEST ", name: " Ops   Lead ", phone: " +63917 "}, nil)
	if err != nil {
		t.Fatal(err)
	}
	if generated.email != "ops@example.test" || generated.name != "Ops Lead" || generated.phone != "+63917" {
		t.Fatalf("account = %+v", generated)
	}
	if !generated.created || len(generated.password) != generatedPasswordLength ||
		strings.Trim(generated.password, passwordAlphabet) != "" {
		t.Fatalf("generated password = %q", generated.password)
	}

	supplied, err := prepareAccount(
		options{email: "ops@example.test", name: "Ops", phone: "+63917", passwordStdin: true},
		strings.NewReader("correct horse battery\r\nignored\n"),
	)
	if err != nil || supplied.created || supplied.password != "correct horse battery" {
		t.Fatalf("supplied = %+v, %v", supplied, err)
	}
}

func TestRunRequiresDatabaseURL(t *testing.T) {
	t.Setenv("DATABASE_URL", "")
	err := run(context.Background(), options{email: "ops@example.test", name: "Ops", phone: "+63917"}, nil, &bytes.Buffer{})
	if err == nil || err.Error() != "database url is required" {
		t.Fatalf("run() error = %v", err)
	}
}

func TestParseOptions(t *testing.T) {
	opts, err := parseOptions([]string{"-email", "ops@example.test", "-name", "Ops", "-phone", "+63917", "-password-stdin"}, &bytes.Buffer{})
	if err != nil || opts.email != "ops@example.test" || !opts.passwordStdin {
		t.Fatalf("opts = %+v, %v", opts, err)
	}
}
