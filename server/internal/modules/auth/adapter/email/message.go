package email

import (
	"fmt"
	"html"
	"strings"
)

const _defaultSenderName = "DriveApp"

func senderBrand(fromName string) string {
	if name := strings.TrimSpace(fromName); name != "" {
		return name
	}
	return _defaultSenderName
}

func verificationTextBody(fromName, code string) string {
	brand := senderBrand(fromName)
	return fmt.Sprintf(
		"Your %s verification code is:\n\n%s\n\n"+
			"This code expires in 10 minutes. Enter it in the app to continue.\n\n"+
			"If you did not request this code, you can safely ignore this email.\n\n"+
			"--\n%s\n",
		brand,
		code,
		brand,
	)
}

func verificationHTMLBody(fromName, code string) string {
	brand := html.EscapeString(senderBrand(fromName))
	escapedCode := html.EscapeString(code)
	return fmt.Sprintf(
		"<!DOCTYPE html>\n"+
			"<html lang=\"en\">\n"+
			"<head><meta charset=\"UTF-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"></head>\n"+
			"<body style=\"margin:0;padding:24px;background-color:#f6f7f9;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#111827;\">\n"+
			"<table role=\"presentation\" width=\"100%%\" cellspacing=\"0\" cellpadding=\"0\" style=\"max-width:480px;margin:0 auto;background-color:#ffffff;border:1px solid #e5e7eb;border-radius:12px;\">\n"+
			"<tr><td style=\"padding:28px 24px;\">\n"+
			"<p style=\"margin:0 0 16px;font-size:15px;line-height:1.5;color:#111827;\">Your %s verification code is:</p>\n"+
			"<p style=\"margin:0 0 20px;padding:14px 16px;background-color:#f3f4f6;border-radius:8px;font-family:ui-monospace,SFMono-Regular,Menlo,Monaco,Consolas,monospace;font-size:28px;font-weight:700;letter-spacing:6px;text-align:center;color:#111827;\">%s</p>\n"+
			"<p style=\"margin:0 0 12px;font-size:14px;line-height:1.5;color:#374151;\">This code expires in 10 minutes. Enter it in the app to continue.</p>\n"+
			"<p style=\"margin:0 0 20px;font-size:13px;line-height:1.5;color:#6b7280;\">If you did not request this code, you can safely ignore this email.</p>\n"+
			"<p style=\"margin:0;font-size:13px;line-height:1.5;color:#6b7280;\">%s</p>\n"+
			"</td></tr>\n"+
			"</table>\n"+
			"</body>\n"+
			"</html>\n",
		brand,
		escapedCode,
		brand,
	)
}

func emailChangedSubject(fromName string) string {
	return fmt.Sprintf("Your %s email address changed", senderBrand(fromName))
}

func emailChangedTextBody(fromName, newEmail string) string {
	brand := senderBrand(fromName)
	return fmt.Sprintf(
		"The email address for your %s account was changed to %s.\n\n"+
			"If you did not make this change, reset your password and contact support.\n\n"+
			"--\n%s\n",
		brand,
		newEmail,
		brand,
	)
}

func emailChangedHTMLBody(fromName, newEmail string) string {
	brand := html.EscapeString(senderBrand(fromName))
	escapedEmail := html.EscapeString(newEmail)
	return fmt.Sprintf(
		"<!DOCTYPE html>\n"+
			"<html lang=\"en\">\n"+
			"<head><meta charset=\"UTF-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"></head>\n"+
			"<body style=\"margin:0;padding:24px;background-color:#f6f7f9;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#111827;\">\n"+
			"<table role=\"presentation\" width=\"100%%\" cellspacing=\"0\" cellpadding=\"0\" style=\"max-width:480px;margin:0 auto;background-color:#ffffff;border:1px solid #e5e7eb;border-radius:12px;\">\n"+
			"<tr><td style=\"padding:28px 24px;\">\n"+
			"<p style=\"margin:0 0 16px;font-size:15px;line-height:1.5;color:#111827;\">The email address for your %s account was changed to <strong>%s</strong>.</p>\n"+
			"<p style=\"margin:0 0 20px;font-size:14px;line-height:1.5;color:#374151;\">If you did not make this change, reset your password and contact support.</p>\n"+
			"<p style=\"margin:0;font-size:13px;line-height:1.5;color:#6b7280;\">%s</p>\n"+
			"</td></tr>\n"+
			"</table>\n"+
			"</body>\n"+
			"</html>\n",
		brand,
		escapedEmail,
		brand,
	)
}

func driverApprovedSubject(fromName string) string {
	return fmt.Sprintf("You are approved to drive with %s", senderBrand(fromName))
}

func greeting(name string) string {
	if trimmed := strings.TrimSpace(name); trimmed != "" {
		return "Hi " + trimmed + ","
	}
	return "Hi,"
}

func driverApprovedTextBody(fromName, name string) string {
	brand := senderBrand(fromName)
	return fmt.Sprintf(
		"%s\n\n"+
			"Your driver registration is approved. All your documents were checked and your account is verified.\n\n"+
			"Open the app and go online to start receiving ride requests.\n\n"+
			"Your name, email, vehicle and plate number are now final. Contact support if any of them is wrong.\n\n"+
			"--\n%s\n",
		greeting(name),
		brand,
	)
}

func driverApprovedHTMLBody(fromName, name string) string {
	return fmt.Sprintf(
		"<!DOCTYPE html>\n"+
			"<html lang=\"en\">\n"+
			"<head><meta charset=\"UTF-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"></head>\n"+
			"<body style=\"margin:0;padding:24px;background-color:#f6f7f9;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#111827;\">\n"+
			"<table role=\"presentation\" width=\"100%%\" cellspacing=\"0\" cellpadding=\"0\" style=\"max-width:480px;margin:0 auto;background-color:#ffffff;border:1px solid #e5e7eb;border-radius:12px;\">\n"+
			"<tr><td style=\"padding:28px 24px;\">\n"+
			"<p style=\"margin:0 0 16px;font-size:15px;line-height:1.5;color:#111827;\">%s</p>\n"+
			"<p style=\"margin:0 0 16px;font-size:15px;line-height:1.5;color:#111827;\"><strong>Your driver registration is approved.</strong> All your documents were checked and your account is verified.</p>\n"+
			"<p style=\"margin:0 0 16px;font-size:14px;line-height:1.5;color:#374151;\">Open the app and go online to start receiving ride requests.</p>\n"+
			"<p style=\"margin:0 0 20px;font-size:13px;line-height:1.5;color:#6b7280;\">Your name, email, vehicle and plate number are now final. Contact support if any of them is wrong.</p>\n"+
			"<p style=\"margin:0;font-size:13px;line-height:1.5;color:#6b7280;\">%s</p>\n"+
			"</td></tr>\n"+
			"</table>\n"+
			"</body>\n"+
			"</html>\n",
		html.EscapeString(greeting(name)),
		html.EscapeString(senderBrand(fromName)),
	)
}
