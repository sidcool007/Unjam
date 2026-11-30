# Landing page (static, no build step, no external requests)

`index.html`, `privacy.html`, `support.html`, `style.css`, `img/`. System fonts only, no scripts, no trackers.

Before publishing, fill the placeholders (they are visible text until replaced):

    site/fill.sh "Studio Name" "support@yourdomain.com" "https://your-site-url" "30 November 2026"

Host anywhere static (GitHub Pages, Netlify, Cloudflare Pages). The privacy page URL is what Play Console asks for.
Do not publish until: studio name chosen, contact email set, store badge added only after the game is live,
and `privacy.html` re-checked against the release build (permissions, SDKs).
