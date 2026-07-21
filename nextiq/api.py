import frappe
from frappe import _
from frappe.rate_limiter import rate_limit
from frappe.utils import validate_email_address


@frappe.whitelist(allow_guest=True)
@rate_limit(key="email", limit=5, seconds=60 * 60)
def book_demo(fullName=None, company=None, email=None, phone=None, message=None):
	"""Create (or reuse) a Lead from the marketing site's Book a Demo form.

	This replaces the Next.js route handler that used to proxy the same calls
	over REST with an API key. Running inside the site, it talks to the ORM
	directly, so ERP_URL / ERP_API_KEY / ERP_API_SECRET are no longer needed.
	"""
	email = (email or "").strip()
	if not email:
		frappe.throw(_("Email is required."))

	validate_email_address(email, throw=True)

	existing = frappe.db.get_value("Lead", {"email_id": email}, "name")

	if existing:
		lead_name = existing
	else:
		lead = frappe.get_doc(
			{
				"doctype": "Lead",
				"first_name": (fullName or "").strip() or email,
				"company_name": (company or "").strip(),
				"email_id": email,
				"mobile_no": (phone or "").strip(),
			}
		)
		# The submitter is Guest, who holds no write permission on Lead.
		lead.insert(ignore_permissions=True)
		lead_name = lead.name

	if (message or "").strip():
		frappe.get_doc(
			{
				"doctype": "Comment",
				"comment_type": "Comment",
				"reference_doctype": "Lead",
				"reference_name": lead_name,
				"content": message.strip(),
			}
		).insert(ignore_permissions=True)

	return {
		"success": True,
		"lead": lead_name,
		"message": _("Existing lead found.") if existing else _("Lead created successfully."),
	}
