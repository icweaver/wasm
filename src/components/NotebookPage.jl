# One notebook's page: its tags, each linking to the gallery filtered to that tag, then the
# exported notebook itself. app.jl registers a /notebooks/<slug> route per notebook.
function NotebookPage(slug::AbstractString)
    nbs = notebooks()
    i = findfirst(nb -> nb["slug"] == slug, nbs)
    tags = i === nothing ? String[] : notebook_tags(nbs[i])
    return Div(
        RawHtml(TOC_STYLE),
        isempty(tags) ? nothing : Div(
            :class => "mb-2 flex flex-wrap items-center gap-2 text-sm",
            Span(:class => "opacity-60", "Tags:"),
            [A(:href => tag_href([tag]), :class => "rounded-full bg-[var(--color-base-200)] px-3 py-0.5 hover:bg-[var(--color-base-300)]", tag)
             for tag in tags]...,
        ),
        SnapshotNotebook(joinpath(NOTEBOOKS_STATIC, "$slug.fragment.html"); assets_base = site_href("/notebooks-static")),
    )
end

# The notebook's PlutoUI TableOfContents (aside = true). Snapshot shows it as a sticky column
# beside notebooks at least 46rem wide, and otherwise as a box at the top of the notebook that
# scrolls away. Keep it reachable at every width instead: in the narrow case, float it at the
# window's top right like Pluto's own aside (collapsed to its header until clicked). Snapshot's
# rules are `!important` inside `@scope (.snap-notebook)`, so these need `!important` and a
# more specific selector.
const TOC_STYLE = """
<style>
  /* Wide: Snapshot's sticky column, level with the sidebar (its default leaves room for a header bar). */
  .therapy-snapshot-notebook { --snapshot-toc-top: 1rem; --snapshot-toc-max-height: calc(100vh - 2rem); }
  /* Narrow: float it. */
  @container snap-notebook (width < 46rem) {
    .snap-notebook .plutoui-toc.toc-embedded.aside {
      position: fixed !important;
      top: 1rem !important;
      right: 1rem !important;
      left: auto !important;
      width: min(16rem, calc(100vw - 2rem)) !important;
      max-height: calc(100vh - 2rem);
      overflow-y: auto;
      z-index: 40;
      background: var(--color-base-100);
    }
    .snap-notebook .plutoui-toc.toc-embedded.aside.hide { width: auto !important; }
    .snap-notebook .plutoui-toc.toc-embedded.aside.smallscreen:not(.hide) {
      box-shadow: 0 4px 16px rgb(0 0 0 / 0.18) !important;
    }
  }
</style>
"""
