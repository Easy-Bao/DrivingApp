package main

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/signal"
	"regexp"
	"strings"
	"syscall"
	"time"

	admindomain "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	adminhttp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/transport/http"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/api"
	"golang.org/x/term"
)

const (
	defaultAPIPort  = "8000"
	requestTimeout  = 15 * time.Second
	maxResponseSize = 64 << 10
)

var (
	localPhilippinePhone = regexp.MustCompile(`^0(9[0-9]{9})$`)
	phoneSeparators      = strings.NewReplacer(" ", "", "-", "", "(", "", ")", "")
	errCancelled         = errors.New("cancelled, no account was created")
)

type options struct {
	url           string
	email         string
	name          string
	phone         string
	passwordStdin bool
}

type console interface {
	IsTerminal() bool
	ReadSecret() (string, error)
}

type terminalConsole struct{ file *os.File }

func (console terminalConsole) IsTerminal() bool {
	return term.IsTerminal(int(console.file.Fd()))
}

func (console terminalConsole) ReadSecret() (string, error) {
	secret, err := term.ReadPassword(int(console.file.Fd()))
	return string(secret), err
}

type createdAdmin struct {
	ID    int    `json:"id"`
	Email string `json:"email"`
	Name  string `json:"name"`
}

func newSetupHTTPClient() *http.Client {
	return &http.Client{
		CheckRedirect: func(*http.Request, []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
}

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	err := run(ctx, os.Args[1:], os.Getenv, os.Stdin, os.Stdout, terminalConsole{file: os.Stdin}, newSetupHTTPClient())
	if errors.Is(err, flag.ErrHelp) {
		return
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, "create-admin:", err)
		os.Exit(1)
	}
}

func run(
	ctx context.Context,
	args []string,
	getenv func(string) string,
	stdin io.Reader,
	stdout io.Writer,
	terminal console,
	client *http.Client,
) error {
	opts, err := parseOptions(args, getenv, stdout)
	if err != nil {
		return err
	}
	token := strings.TrimSpace(getenv("ADMIN_SETUP_TOKEN"))
	if len(token) < admindomain.MinAdminSetupTokenLength {
		return fmt.Errorf(
			"ADMIN_SETUP_TOKEN must be set to at least %d characters, for the API and this command; add it to the root .env, restart the API, then run this again",
			admindomain.MinAdminSetupTokenLength,
		)
	}
	if err := checkSetupOpen(ctx, client, opts.url, token); err != nil {
		return err
	}
	reader := bufio.NewReader(stdin)
	var setup admindomain.AdminSetup
	if terminal.IsTerminal() {
		setup, err = askForSetup(reader, stdout, terminal, opts)
	} else {
		setup, err = setupFromInput(reader, opts)
	}
	if err != nil {
		return err
	}
	fmt.Fprintln(stdout, "Creating the account...")
	admin, err := createAdmin(ctx, client, opts.url, token, setup)
	if err != nil {
		return err
	}
	fmt.Fprintf(stdout, "Created admin account %d for %s.\n", admin.ID, admin.Email)
	fmt.Fprintln(stdout, "Sign in to the admin console with this email and password.")
	fmt.Fprintln(stdout, "Remove ADMIN_SETUP_TOKEN from the API settings and restart it.")
	return nil
}

func parseOptions(args []string, getenv func(string) string, output io.Writer) (options, error) {
	port := strings.TrimSpace(getenv("API_PORT"))
	if port == "" {
		port = defaultAPIPort
	}
	var opts options
	flags := flag.NewFlagSet("create-admin", flag.ContinueOnError)
	flags.SetOutput(output)
	flags.StringVar(&opts.url, "url", "http://127.0.0.1:"+port, "address of the running API")
	flags.StringVar(&opts.email, "email", "", "email the admin signs in with")
	flags.StringVar(&opts.name, "name", "", "display name")
	flags.StringVar(&opts.phone, "phone", "", "phone number with country code, or a local 09 number")
	flags.BoolVar(&opts.passwordStdin, "password-stdin", false, "read the password from standard input when not run in a terminal")
	if err := flags.Parse(args); err != nil {
		return options{}, err
	}
	if flags.NArg() > 0 {
		return options{}, fmt.Errorf("unexpected argument %q", flags.Arg(0))
	}
	opts.url = strings.TrimRight(strings.TrimSpace(opts.url), "/")
	if err := checkAPIAddress(opts.url); err != nil {
		return options{}, err
	}
	return opts, nil
}

func checkAPIAddress(raw string) error {
	address, err := url.Parse(raw)
	if err != nil || address.Host == "" {
		return fmt.Errorf("-url %q is not a valid address", raw)
	}
	switch address.Scheme {
	case "https":
		return nil
	case "http":
		if isLoopback(address.Hostname()) {
			return nil
		}
		return fmt.Errorf("use https:// for an API on another machine; the setup token and password must not travel unencrypted")
	default:
		return fmt.Errorf("-url must start with http:// or https://")
	}
}

func isLoopback(host string) bool {
	if strings.EqualFold(host, "localhost") {
		return true
	}
	ip := net.ParseIP(host)
	return ip != nil && ip.IsLoopback()
}

func askForSetup(
	reader *bufio.Reader,
	stdout io.Writer,
	terminal console,
	opts options,
) (admindomain.AdminSetup, error) {
	fmt.Fprintln(stdout, "DriveApp admin setup")
	fmt.Fprintf(stdout, "This creates the first admin console account through the API at %s.\n\n", opts.url)

	email, err := askUntilValid(reader, stdout, "Email", opts.email, admindomain.NewAdminEmail)
	if err != nil {
		return admindomain.AdminSetup{}, err
	}
	name, err := askUntilValid(reader, stdout, "Name", opts.name, admindomain.NewAccountName)
	if err != nil {
		return admindomain.AdminSetup{}, err
	}
	phone, err := askUntilValid(reader, stdout, "Phone (09171234567 or +639171234567)", opts.phone, normalizePhone)
	if err != nil {
		return admindomain.AdminSetup{}, err
	}
	password, err := askForPassword(stdout, terminal)
	if err != nil {
		return admindomain.AdminSetup{}, err
	}

	fmt.Fprintf(stdout, "\n  Email  %s\n  Name   %s\n  Phone  %s\n\n", email, name, phone)
	confirmed, err := askYesNo(reader, stdout, "Create this admin account?")
	if err != nil {
		return admindomain.AdminSetup{}, err
	}
	if !confirmed {
		return admindomain.AdminSetup{}, errCancelled
	}
	return admindomain.AdminSetup{Email: email, Name: name, Phone: phone, Password: password}, nil
}

func askUntilValid(
	reader *bufio.Reader,
	stdout io.Writer,
	label, preset string,
	validate func(string) (string, error),
) (string, error) {
	if preset != "" {
		value, err := validate(preset)
		if err == nil {
			fmt.Fprintf(stdout, "%s: %s\n", label, value)
			return value, nil
		}
		fmt.Fprintf(stdout, "  %s\n", fieldProblem(err))
	}
	for {
		fmt.Fprintf(stdout, "%s: ", label)
		line, err := readLine(reader)
		if err != nil {
			return "", err
		}
		value, err := validate(line)
		if err == nil {
			return value, nil
		}
		fmt.Fprintf(stdout, "  %s\n", fieldProblem(err))
	}
}

func askForPassword(stdout io.Writer, terminal console) (string, error) {
	for {
		fmt.Fprint(stdout, "Password (hidden): ")
		password, err := terminal.ReadSecret()
		fmt.Fprintln(stdout)
		if err != nil {
			return "", fmt.Errorf("read password: %w", err)
		}
		if err := admindomain.ValidateAdminPassword(password); err != nil {
			fmt.Fprintf(stdout, "  %s\n", fieldProblem(err))
			continue
		}
		fmt.Fprint(stdout, "Confirm password: ")
		confirmation, err := terminal.ReadSecret()
		fmt.Fprintln(stdout)
		if err != nil {
			return "", fmt.Errorf("read password: %w", err)
		}
		if confirmation != password {
			fmt.Fprintln(stdout, "  The passwords do not match. Try again.")
			continue
		}
		return password, nil
	}
}

func askYesNo(reader *bufio.Reader, stdout io.Writer, question string) (bool, error) {
	fmt.Fprintf(stdout, "%s [y/N]: ", question)
	answer, err := readLine(reader)
	if err != nil {
		return false, err
	}
	switch strings.ToLower(strings.TrimSpace(answer)) {
	case "y", "yes":
		return true, nil
	default:
		return false, nil
	}
}

func setupFromInput(reader *bufio.Reader, opts options) (admindomain.AdminSetup, error) {
	if !opts.passwordStdin {
		return admindomain.AdminSetup{}, errors.New("not running in a terminal: pass -email, -name, -phone and -password-stdin")
	}
	phone, err := normalizePhone(opts.phone)
	if err != nil {
		return admindomain.AdminSetup{}, errors.New(fieldProblem(err))
	}
	password, err := readLine(reader)
	if err != nil {
		return admindomain.AdminSetup{}, errors.New("no password on standard input")
	}
	setup, err := admindomain.NewAdminSetup(opts.email, opts.name, phone, password)
	if err != nil {
		return admindomain.AdminSetup{}, errors.New(fieldProblem(err))
	}
	return setup, nil
}

func readLine(reader *bufio.Reader) (string, error) {
	line, err := reader.ReadString('\n')
	if errors.Is(err, io.EOF) && line != "" {
		return strings.TrimRight(line, "\r\n"), nil
	}
	if errors.Is(err, io.EOF) {
		return "", errCancelled
	}
	if err != nil {
		return "", fmt.Errorf("read input: %w", err)
	}
	return strings.TrimRight(line, "\r\n"), nil
}

func normalizePhone(raw string) (string, error) {
	phone := phoneSeparators.Replace(strings.TrimSpace(raw))
	if match := localPhilippinePhone.FindStringSubmatch(phone); match != nil {
		phone = "+63" + match[1]
	}
	return admindomain.NewAdminPhone(phone)
}

func fieldProblem(err error) string {
	switch {
	case errors.Is(err, admindomain.ErrAdminSetupEmail):
		return "Enter a valid email address."
	case errors.Is(err, admindomain.ErrAccountNameEmpty):
		return "Enter a name."
	case errors.Is(err, admindomain.ErrAccountNameLong):
		return "Keep the name under 100 characters."
	case errors.Is(err, admindomain.ErrAdminSetupPhone):
		return "Enter a mobile number such as 09171234567 or +639171234567."
	case errors.Is(err, admindomain.ErrAdminSetupPassword):
		return "Use a password of 8 to 72 characters."
	default:
		return err.Error()
	}
}

func checkSetupOpen(ctx context.Context, client *http.Client, baseURL, token string) error {
	response, payload, err := sendSetupRequest(ctx, client, http.MethodGet, baseURL, token, nil)
	if err != nil {
		return err
	}
	switch response.StatusCode {
	case http.StatusNoContent:
		return nil
	case http.StatusNotFound:
		return fmt.Errorf("the API at %s has no admin setup; it was started without ADMIN_SETUP_TOKEN, so restart it after adding the token", baseURL)
	case http.StatusForbidden:
		return errors.New("the API was started with a different ADMIN_SETUP_TOKEN; restart it so it reads the same value as this command")
	default:
		return errors.New(serverMessage(response.StatusCode, payload))
	}
}

func sendSetupRequest(
	ctx context.Context,
	client *http.Client,
	method, baseURL, token string,
	body []byte,
) (*http.Response, []byte, error) {
	requestCtx, cancel := context.WithTimeout(ctx, requestTimeout)
	defer cancel()
	endpoint := baseURL + api.V1Prefix + "/admin/setup"
	request, err := http.NewRequestWithContext(requestCtx, method, endpoint, bytes.NewReader(body))
	if err != nil {
		return nil, nil, fmt.Errorf("build request for %s: %w", baseURL, err)
	}
	if body != nil {
		request.Header.Set("Content-Type", "application/json")
	}
	if client == nil {
		client = newSetupHTTPClient()
	} else if client.CheckRedirect == nil {
		cloned := *client
		cloned.CheckRedirect = func(*http.Request, []*http.Request) error {
			return http.ErrUseLastResponse
		}
		client = &cloned
	}
	request.Header.Set(adminhttp.AdminSetupTokenHeader, token)
	response, err := client.Do(request)
	if err != nil {
		if ctx.Err() != nil {
			return nil, nil, ctx.Err()
		}
		return nil, nil, fmt.Errorf("cannot reach the API at %s; start it with `just server` and try again", baseURL)
	}
	defer response.Body.Close()
	if response.StatusCode >= http.StatusMultipleChoices && response.StatusCode < http.StatusBadRequest {
		return nil, nil, fmt.Errorf("the API at %s returned redirect status %d; pass the final HTTPS URL directly", baseURL, response.StatusCode)
	}
	payload, err := io.ReadAll(io.LimitReader(response.Body, maxResponseSize))
	if err != nil {
		return nil, nil, fmt.Errorf("read response: %w", err)
	}
	return response, payload, nil
}

func createAdmin(
	ctx context.Context,
	client *http.Client,
	baseURL, token string,
	setup admindomain.AdminSetup,
) (createdAdmin, error) {
	body, err := json.Marshal(map[string]string{
		"email":    setup.Email,
		"name":     setup.Name,
		"phone":    setup.Phone,
		"password": setup.Password,
	})
	if err != nil {
		return createdAdmin{}, fmt.Errorf("encode request: %w", err)
	}
	response, payload, err := sendSetupRequest(ctx, client, http.MethodPost, baseURL, token, body)
	if err != nil {
		return createdAdmin{}, err
	}
	switch {
	case response.StatusCode == http.StatusCreated:
		var admin createdAdmin
		if err := json.Unmarshal(payload, &admin); err != nil || admin.ID <= 0 {
			return createdAdmin{}, errors.New("the API answered without the new account")
		}
		return admin, nil
	case response.StatusCode == http.StatusNotFound:
		return createdAdmin{}, fmt.Errorf("the API at %s has no admin setup; set ADMIN_SETUP_TOKEN for the API and restart it", baseURL)
	default:
		return createdAdmin{}, fmt.Errorf("%s", serverMessage(response.StatusCode, payload))
	}
}

func serverMessage(status int, payload []byte) string {
	var problem struct {
		Message string `json:"message"`
	}
	if json.Unmarshal(payload, &problem) == nil && strings.TrimSpace(problem.Message) != "" {
		return problem.Message
	}
	return fmt.Sprintf("the API answered %d %s", status, http.StatusText(status))
}
