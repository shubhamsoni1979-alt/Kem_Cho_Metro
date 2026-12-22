# Website

The public Terms, Privacy Policy and Community rules pages, plus a small home page that links to them. Plain HTML: no scripts, cookies or trackers.

The `index.html` files are generated. Don't edit them by hand.

1. Fill in `docs/release/site-details.json`. To change the wording, edit the `.md` files in `docs/release`.
2. Build, from the project folder: `dart run tool/build_site.dart`. It lists anything still blank.
3. Preview: `python3 -m http.server 8081 --directory website`, then open http://localhost:8081
4. Upload the `website` folder to any static host.

While something is blank, the pages show a draft notice and ask search engines not to list them.

| Page | Address |
| --- | --- |
| Terms | `/terms/` |
| Privacy Policy | `/privacy/` |
| Community rules | `/rules/` |
| Account deletion link for Google Play | `/privacy/#delete-your-account` |
