import mimetypes
from pathlib import Path

from werkzeug.wrappers import Response
from werkzeug.wsgi import wrap_file

import frappe
from frappe.website.page_renderers.base_renderer import BaseRenderer

# Where run_build.sh installs the `next build` export.
EXPORT_DIR = ("nextiq", "public", "frontend")


class NextExportPage(BaseRenderer):
	"""Serve the exported Next.js marketing site.

	Neither built-in renderer can do this:

	* StaticPage refuses html/js/css/json (UNSUPPORTED_STATIC_PAGE_TYPES).
	* TemplatePage pushes the file through Jinja, which rejects any source
	  containing ".__" as an "Illegal template" (frappe.utils.jinja). Next's
	  client runtime is built on `self.__next_f.push(...)`, so every exported
	  page trips that guard.

	Registered via the `page_renderer` hook, so it is consulted before both.
	It only claims a path when a matching file exists in the export, leaving
	/app, /api and /login to Frappe.
	"""

	def _export_root(self) -> Path:
		return Path(frappe.get_app_path(*EXPORT_DIR)).resolve()

	def _target(self) -> Path | None:
		root = self._export_root()
		if not root.is_dir():
			return None

		# "/" resolves to the `home_page = "index"` hook before reaching here.
		relative = self.path or "index"
		if relative == "index":
			relative = "index.html"

		candidate = (root / relative).resolve()

		# Refuse anything that escapes the export via "..".
		if not candidate.is_relative_to(root):
			return None

		if candidate.is_file():
			return candidate

		# Allow extensionless routes ("/about" -> "about.html").
		with_suffix = candidate.with_suffix(".html")
		if with_suffix.is_file() and with_suffix.is_relative_to(root):
			return with_suffix

		return None

	def can_render(self) -> bool:
		return bool(self._target())

	def render(self):
		target = self._target()

		# Left open deliberately; the WSGI middleware closes it.
		f = open(target, "rb")
		response = Response(
			wrap_file(frappe.local.request.environ, f),
			direct_passthrough=True,
		)
		response.mimetype = mimetypes.guess_type(target)[0] or "application/octet-stream"

		# Everything under _next/static carries a content hash in its filename,
		# so it is safe to cache permanently. The HTML entrypoint is not.
		if "_next/static" in target.as_posix():
			response.headers["Cache-Control"] = "public, max-age=31536000, immutable"
		else:
			response.headers["Cache-Control"] = "no-cache"

		return response
