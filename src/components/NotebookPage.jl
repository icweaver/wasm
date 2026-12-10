# One notebook's page: its tags, each linking to the gallery filtered to that tag, then the
# exported notebook itself (with a link icon on each section heading), and a button linking to
# its source on GitHub (where hidden cells' code can be read too). app.jl registers a
# /tutorials/<slug> route per notebook.
function NotebookPage(slug::AbstractString)
    nbs = notebooks()
    i = findfirst(nb -> nb["slug"] == slug, nbs)
    tags = i === nothing ? String[] : notebook_tags(nbs[i])
    return Div(
        :class => "notebook-page",
        RawHtml(NOTEBOOK_STYLE),
        isempty(tags) ? nothing : Div(
            :class => "mb-4 flex flex-wrap items-center gap-2 text-sm",
            Span(:class => "opacity-60", "Tags:"),
            [A(:href => tag_href([tag]), :class => "rounded-full bg-[var(--color-base-200)] px-3 py-0.5 hover:bg-[var(--color-base-300)]", tag)
             for tag in tags]...,
        ),
        SnapshotNotebook(joinpath(TUTORIALS_STATIC, "$slug.fragment.html"); assets_base = site_href("/tutorials-static")),
        RawHtml(HEADING_LINKS_SCRIPT),
        A(
            :class => "notebook-source",
            :href => notebook_source_href(slug),
            :target => "_blank",
            :rel => "noopener noreferrer",
            :title => "Notebook source on GitHub",
            Symbol("aria-label") => "Notebook source on GitHub",
            RawHtml(GITHUB_ICON),
        ),
    )
end

# The GitHub mark, as on Snapshot.jl's docs.
const GITHUB_ICON = """<svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z"/></svg>"""

# Section heading links, as in Pluto: after each Markdown heading, a link icon that copies a link
# to that section (and puts it in the address bar). Snapshot keeps the headings' ids but not the
# icons. Re-applied when an interactive cell re-renders its output. Icons: Pluto's, from
# ionicons 5.5.1 (link-outline, checkmark-outline).
const HEADING_LINKS_SCRIPT = raw"""
<script data-therapy-rerun>
(() => {
  const cells = document.querySelector('.notebook-page .snap-cells');
  if (!cells || cells.headingLinks) return;
  cells.headingLinks = true;
  const icon = (cls, width, shapes) => `<svg class="${cls}" viewBox="0 0 512 512" aria-hidden="true" fill="none"
    stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="${width}">${shapes}</svg>`;
  const ICONS =
    icon('link', 36, '<path d="M208,352H144a96,96,0,0,1,0-192h64"/><path d="M304,160h64a96,96,0,0,1,0,192H304"/><line x1="163.29" y1="256" x2="350.71" y2="256"/>') +
    icon('check', 32, '<polyline points="416 128 192 384 96 288"/>');
  const addLinks = () => {
    for (const h of cells.querySelectorAll('pluto-output > .markdown :is(h1, h2, h3, h4, h5, h6)[id]')) {
      if (h.querySelector(':scope > .heading-link-wrapper') || h.closest('table, pluto-display, bond, pluto-tree')) continue;
      const a = document.createElement('a');
      a.className = 'heading-link';
      a.href = '#' + encodeURIComponent(h.id);
      a.title = 'Copy link to this section';
      a.setAttribute('aria-label', a.title);
      a.innerHTML = ICONS;
      a.addEventListener('click', (e) => {
        if (e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
        e.preventDefault();
        history.replaceState(history.state, '', a.hash);
        navigator.clipboard?.writeText(location.href).catch(() => {});
        a.classList.add('copied');
        clearTimeout(a.copiedTimer);
        a.copiedTimer = setTimeout(() => a.classList.remove('copied'), 1300);
      });
      const wrapper = document.createElement('span');
      wrapper.className = 'heading-link-wrapper';
      wrapper.append(a);
      h.append(wrapper);
    }
  };
  addLinks();
  new MutationObserver(addLinks).observe(cells, { childList: true, subtree: true });
})();
</script>
"""

# The page's own styles, and adjustments to Snapshot's. Snapshot's rules sit inside
# `@scope (.snap-notebook)`, some `!important`, so these use more specific selectors (and
# `!important` where needed).
#
# The table of contents (PlutoUI's TableOfContents, aside = true) and the source button stay in
# the window's top right corner at every width, the button just left of the table of contents.
# Snapshot shows the table of contents as a sticky column beside notebooks at least 46rem wide,
# and as a box at the top of narrower ones; here it is the same fixed box either way. Snapshot's
# script still opens it on wide notebooks, where the column stays reserved so the open list
# never covers the cells, and collapses it to its header on narrow ones until clicked.
const NOTEBOOK_STYLE = """
<style>
  .notebook-page {
    --toc-width: 12.75rem;
    /* The buttons' top: centred on the tags line (the page's 2.5rem top padding, plus half that
       1.5rem line, less half the 2.375rem buttons). Where the sidebar stacks above the page, on
       small screens, that also lines them up with the site title. */
    --buttons-top: calc(2.5rem + 0.75rem - 1.1875rem);
  }
  /* Start the notebook right below the tags: no top margin on its first cell, or on that
     cell's first heading (Snapshot spaces cells and headings apart with top margins). */
  .snap-notebook .snap-cells > .pl-cell:first-of-type { margin-top: 0; }
  .snap-notebook .snap-cells > .pl-cell:first-of-type pluto-output > .markdown > :first-child { margin-top: 0; }
  .notebook-page .snap-notebook .snap-toc-layout > .plutoui-toc.toc-embedded.aside {
    position: fixed !important;
    top: var(--buttons-top) !important;
    right: 1rem !important;
    left: auto !important;
    width: var(--toc-width) !important;
    max-height: calc(100vh - var(--buttons-top) - 1rem);
    overflow-y: auto;
    z-index: 40;
    padding: 0.5rem 0.85rem;
    border: 1px solid var(--color-base-300);
    border-radius: 0.75rem;
    background: var(--color-base-100);
  }
  .notebook-page .snap-notebook .snap-toc-layout > .plutoui-toc.toc-embedded.aside.smallscreen:not(.hide) {
    box-shadow: 0 4px 16px rgb(0 0 0 / 0.18) !important;
  }
  /* Open and close it from anywhere on its header, not just the icon: stretch the icon's click
     area over the header and the box's padding around it (the whole box, when collapsed).
     Snapshot's script toggles on clicks on .toc-toggle, which these count as. */
  .notebook-page .snap-notebook .plutoui-toc.toc-embedded.aside header { position: relative; }
  .notebook-page .snap-notebook .plutoui-toc.toc-embedded.aside .toc-toggle::after {
    content: "";
    position: absolute;
    inset: -0.5rem -0.85rem;
  }
  /* Section heading links (HEADING_LINKS_SCRIPT), styled as in Pluto: hidden until the heading
     is hovered, then faint, and solid over the icon itself; always faint on touch screens. The
     wrapper takes no width, so headings wrap as before. */
  .notebook-page .heading-link-wrapper { display: inline-block; width: 0; }
  .notebook-page .heading-link {
    position: relative;
    top: 0.1em;
    display: inline-block;
    margin-inline-start: 0.2em;
    color: inherit;
    opacity: 0.3;
    transition: opacity 0.1s ease;
  }
  @media (pointer: fine) { .notebook-page .heading-link { opacity: 0; } }
  .notebook-page :is(h1, h2, h3, h4, h5, h6):hover .heading-link,
  .notebook-page .heading-link:focus-visible { opacity: 0.3; }
  .notebook-page :is(h1, h2, h3, h4, h5, h6) .heading-link:is(:hover, .copied) { opacity: 1; }
  .notebook-page .heading-link svg { display: block; width: 0.7em; height: 0.7em; }
  .notebook-page .heading-link .check,
  .notebook-page .heading-link.copied .link { display: none; }
  .notebook-page .heading-link.copied .check { display: block; }
  /* Leave room above a section when a link to it scrolls it to the top of the window. */
  .notebook-page .snap-cells :is(h1, h2, h3, h4, h5, h6)[id] { scroll-margin-top: 1rem; }
  /* The same height and box as the table of contents' header. */
  .notebook-source {
    position: fixed;
    top: var(--buttons-top);
    right: 1rem;
    z-index: 40;
    display: grid;
    place-items: center;
    width: 2.375rem;
    height: 2.375rem;
    border: 1px solid var(--color-base-300);
    border-radius: 0.75rem;
    background: var(--color-base-100);
    color: color-mix(in oklab, var(--color-base-content) 60%, transparent);
  }
  .notebook-source:hover { color: var(--color-base-content); background: var(--color-base-200); }
  .notebook-page:has(.plutoui-toc.aside) .notebook-source { right: calc(1rem + var(--toc-width) + 0.5rem); }
  /* On phones, shrink the collapsed table of contents to its icon, so both buttons fit beside
     the site title. Open, it is full size again, over the source button. */
  @media (width < 30rem) {
    .notebook-page .snap-notebook .snap-toc-layout > .plutoui-toc.toc-embedded.aside.hide {
      width: 2.375rem !important;
      padding: 0.5rem 0;
    }
    .notebook-page .snap-notebook .plutoui-toc.toc-embedded.aside.hide header { justify-content: center; }
    .notebook-page .snap-notebook .plutoui-toc.toc-embedded.aside.hide .toc-title { display: none; }
    .notebook-page .snap-notebook .plutoui-toc.toc-embedded.aside.hide .toc-toggle::after { inset: -0.5rem 0; }
    .notebook-page .snap-notebook .snap-toc-layout > .plutoui-toc.toc-embedded.aside:not(.hide) { z-index: 41; }
    .notebook-page:has(.plutoui-toc.aside) .notebook-source { right: calc(1rem + 2.375rem + 0.5rem); }
  }
</style>
"""
