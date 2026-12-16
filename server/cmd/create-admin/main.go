package main

import (
	"bufio"
	"context"
	"crypto/rand"
	"errors"
	"flag"
	"fmt"
	"io"
	"log/slog"
	"math/big"
	"net/mail"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"
	"unicode/utf8"

	"github.com/Easy-Bao/DrivingApp/server/internal/app"
	authdomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
)

const (
	generatedPasswordLength = 20
	passwordAlphabet        = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
	minPasswordLength       = 8
	maxPasswordBytes        = 72
	maxNameLength           = 100
	connectTimeout          = 10 * time.Second
)

var errAccountExists = errors.New("an account with this email or phone already exists")

type options struct {
	email         string
	name          string
	phone         string
	passwordStdin bool
}

type account struct {
	email    string
	name     string
	phone    string
	password string
	created  bool
}

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	opts, err := parseOptions(os.Args[1:], os.Stderr)
	if err != nil {
		os.Exit(2)
	}
	if err := run(ctx, opts, os.Stdin, os.Stdout); err != nil {
		slog.Error("create admin failed", "error", err)
		os.Exit(1)
	}
}

func parseOptions(args []string, output io.Writer) (options, error) {
	var opts options
	flags := flag.NewFlagSet("create-admin", flag.ContinueOnError)
	flags.SetOutput(output)
	flags.StringVar(&opts.email, "email", "", "email the admin signs in with (required)")
	flags.StringVar(&opts.name, "name", "", "display name (required)")
	flags.StringVar(&opts.phone, "phone", "", "unique phone number (required)")
	flags.BoolVar(&opts.passwordStdin, "password-stdin", false, "read the password from the first line of standard input instead of generating one")
	if err := flags.Parse(args); err != nil {
		return options{}, err
	}
	return opts, nil
}

func run(ctx context.Context, opts options, stdin io.Reader, stdout io.Writer) error {
	admin, err := prepareAccount(opts, stdin)
	if err != nil {
		return err
	}
	config, err := app.LoadMigration()
	if err != nil {
		return err
	}
	connectCtx, cancel := context.WithTimeout(ctx, connectTimeout)
	defer cancel()
	connection, err := pgx.Connect(connectCtx, database.NormalizePostgresURL(config.DatabaseURL))
	if err != nil {
		return fmt.Errorf("connect to database: %w", err)
	}
	defer connection.Close(context.WithoutCancel(ctx))

	passwordHash, err := security.HashPassword(admin.password)
	if err != nil {
		return fmt.Errorf("hash password: %w", err)
	}
	id, err := databasepostgres.New(connection).CreateAdminAccount(ctx, databasepostgres.CreateAdminAccountParams{
		Name:         pgtype.Text{String: admin.name, Valid: true},
		Phone:        admin.phone,
		Email:        admin.email,
		PasswordHash: passwordHash,
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return errAccountExists
	}
	if err != nil {
		return fmt.Errorf("create admin account: %w", err)
	}
	fmt.Fprintf(stdout, "Created admin account %d for %s.\n", id, admin.email)
	if admin.created {
		fmt.Fprintf(stdout, "Password: %s\n", admin.password)
		fmt.Fprintln(stdout, "Shown once. Change it after signing in from Profile, Change Password.")
	}
	return nil
}

func prepareAccount(opts options, stdin io.Reader) (account, error) {
	email := authdomain.NormalizeEmail(opts.email)
	if parsed, err := mail.ParseAddress(email); err != nil || parsed.Address != email {
		return account{}, errors.New("a valid -email is required")
	}
	name := strings.Join(strings.Fields(opts.name), " ")
	if name == "" || utf8.RuneCountInString(name) > maxNameLength {
		return account{}, errors.New("a -name of 1 to 100 characters is required")
	}
	phone := strings.TrimSpace(opts.phone)
	if phone == "" {
		return account{}, errors.New("a unique -phone is required")
	}
	admin := account{email: email, name: name, phone: phone}
	if opts.passwordStdin {
		password, err := readPassword(stdin)
		if err != nil {
			return account{}, err
		}
		admin.password = password
		return admin, nil
	}
	password, err := generatePassword(generatedPasswordLength)
	if err != nil {
		return account{}, err
	}
	admin.password = password
	admin.created = true
	return admin, nil
}

func readPassword(stdin io.Reader) (string, error) {
	if stdin == nil {
		return "", errors.New("no password on standard input")
	}
	line, err := bufio.NewReader(stdin).ReadString('\n')
	if err != nil && !errors.Is(err, io.EOF) {
		return "", fmt.Errorf("read password: %w", err)
	}
	password := strings.TrimRight(line, "\r\n")
	if len(password) < minPasswordLength || len(password) > maxPasswordBytes {
		return "", errors.New("the password must be 8 to 72 bytes long")
	}
	return password, nil
}

func generatePassword(length int) (string, error) {
	limit := big.NewInt(int64(len(passwordAlphabet)))
	var builder strings.Builder
	builder.Grow(length)
	for range length {
		index, err := rand.Int(rand.Reader, limit)
		if err != nil {
			return "", fmt.Errorf("generate password: %w", err)
		}
		builder.WriteByte(passwordAlphabet[index.Int64()])
	}
	return builder.String(), nil
}
