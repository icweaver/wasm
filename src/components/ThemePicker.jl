# The themes Snapshot's standalone picker offers. Each one sets its own colours and
# color-scheme; app.jl's THEME_HEAD applies the saved choice before the page paints.
const THEME_GROUPS = [
    "Snapshot fun" => ["fun-light", "fun-dark"],
    "Snapshot classic (Pluto palette)" => ["classic-light", "classic-dark"],
    "DaisyUI" => ["light", "dark", "cupcake", "bumblebee", "emerald", "corporate", "synthwave",
                  "retro", "cyberpunk", "valentine", "halloween", "garden", "forest", "aqua",
                  "lofi", "pastel", "fantasy", "wireframe", "black", "luxury", "dracula", "cmyk",
                  "autumn", "business", "acid", "lemonade", "night", "coffee", "winter", "dim",
                  "nord", "sunset"],
]

# Theme <select> (raw HTML because Therapy has no <optgroup> helper), set to the current theme.
# The client router replaces the whole layout, this select included, on every navigation, and
# re-runs only scripts marked data-therapy-rerun, so the script setting it is one.
function ThemePicker()
    groups = join(
        "<optgroup label=\"$label\">" * join("<option value=\"$t\">$t</option>" for t in themes) * "</optgroup>"
        for (label, themes) in THEME_GROUPS
    )
    return RawHtml("""
        <style>
          /* Colour the select and its menu from the theme. A transparent select
             gets the browser's default white menu under dark themes. */
          #site-theme, #site-theme optgroup, #site-theme option {
            background-color: var(--color-base-100);
            color: var(--color-base-content);
          }
          #site-theme { border-color: var(--color-base-300); }  /* as Snapshot's own picker */
        </style>
        <select id="site-theme" aria-label="Theme" onchange="setSiteTheme(this.value)"
                class="w-full rounded border px-2 py-1 text-sm">$groups</select>
        <script data-therapy-rerun>document.getElementById('site-theme').value = document.documentElement.getAttribute('data-theme');</script>
        """)
end
