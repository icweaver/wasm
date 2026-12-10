# Therapy.jl site with one page per notebook exported to tutorials-static/.
#
#   julia --project=. export_notebooks.jl         # 1. export tutorials/ (re-run after changes)
#   julia --project=. app.jl dev                  # 2. dev server on http://127.0.0.1:8080
#   julia --project=. app.jl build                # or: static site in dist/
#   julia --project=. app.jl preview --port 4175  #     and serve dist/ locally
#
# Deploying under a subpath (e.g. GitHub Pages at /wasm)? Set THERAPY_BASE=/wasm.
using Therapy

cd(@__DIR__)
ENV["THERAPY_BASE"] = get(ENV, "THERAPY_BASE", "")

# Notebooks are exported with `fragment_dependencies = :host`, so the site loads
# their shared dependencies once here. Keep the versions in step with the
# fragments' `data-snapshot-requires` attribute (daisyui-themes@5.6.2 katex@0.11.1).
const NOTEBOOK_HEAD = """
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/daisyui@5.6.2/themes.css">
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/katex@0.11.1/dist/katex.min.css">
<script defer src="https://cdn.jsdelivr.net/npm/katex@0.11.1/dist/katex.min.js"></script>
"""

# Snapshot's own themes (fun-*, classic-*) aren't in DaisyUI's sheet. Exported
# fragments only apply them inside the notebook, so load them page-wide as
# Snapshot's docs do. Read from the installed Snapshot without loading it.
const SNAPSHOT_THEMES_CSS = read(
    joinpath(dirname(dirname(Base.find_package("Snapshot"))), "assets", "classic-themes.css"),
    String,
)

# Theme: notebooks and DaisyUI read `data-theme` on <html>. Apply the saved choice
# (same localStorage key as Snapshot's standalone picker), else fun-dark/fun-light
# following the OS. Each theme sets its own color-scheme, so drop the dark/light
# guess Therapy's page shell makes, and paint the page with the theme's colours.
const THEME_HEAD = "<style>\n" * SNAPSHOT_THEMES_CSS * "\n</style>\n" * """
<style>body{background:var(--color-base-100);color:var(--color-base-content)}</style>
<script>
(function () {
  var html = document.documentElement;
  function apply(t) {
    html.setAttribute('data-theme', t);
    html.classList.remove('dark');
    html.style.colorScheme = '';
  }
  window.setSiteTheme = function (t) {
    apply(t);
    try { localStorage.setItem('snap-theme', t); } catch (e) {}
  };
  var saved = null;
  try { saved = localStorage.getItem('snap-theme'); } catch (e) {}
  apply(saved || (matchMedia('(prefers-color-scheme: dark)').matches ? 'fun-dark' : 'fun-light'));
})();
</script>
"""

const TUTORIALS_STATIC = joinpath(@__DIR__, "tutorials-static")

app = App(
    routes_dir = "src/routes",
    components_dir = "src/components",
    layout = :Layout,
    title = "WASM learn.JuliaAstro",
    base_path = ENV["THERAPY_BASE"],
    head_extra = NOTEBOOK_HEAD * THEME_HEAD,
)

# Serve the exported fragments + .islands/ wasm at /tutorials-static
# (copied into dist/ on build).
staticfiles(app, TUTORIALS_STATIC, "tutorials-static")

# Site files such as notebook thumbnails: src/assets/x.png is served at /assets/x.png,
# the path notebook frontmatter `image` fields use.
staticfiles(app, joinpath(@__DIR__, "src", "assets"), "assets")

# Load src/routes and src/components first (Therapy only scans src/routes while
# app.routes is empty), then add a /tutorials/<slug> page per exported notebook
# (`notebooks()` in Site.jl, which skips failed exports).
Therapy.load_app!(app)
site = Therapy.app_module(app)
for nb in Base.invokelatest(site.notebooks)
    slug = nb["slug"]
    push!(app.routes, "/tutorials/$slug" => () -> Base.invokelatest(site.NotebookPage, slug))
    println("  Notebook route: /tutorials/$slug")
end

Therapy.run(app)
