# Website

The public Terms, Privacy Policy and Community rules pages, plus the landing page. Plain HTML: no scripts, cookies or trackers.

The landing page is `index.html` with `home.css`: edit those directly. The `index.html` files in `terms`, `privacy` and `rules` are generated, so don't edit them by hand.

1. Fill in `docs/release/site-details.json`. To change the wording, edit the `.md` files in `docs/release`.
2. Build, from the project folder: `dart run tool/build_site.dart`. It lists anything still blank.
3. Preview: `python3 -m http.server 8081 --directory website`, then open http://localhost:8081
4. Upload the `website` folder to any static host.

While something is blank, the three legal pages show a draft notice and ask search engines not to list them.

| Page | Address |
| --- | --- |
| Terms | `/terms/` |
| Privacy Policy | `/privacy/` |
| Community rules | `/rules/` |
| Account deletion link for Google Play | `/privacy/#delete-your-account` |
