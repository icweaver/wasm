import URIs

const SITE_TITLE = "WASM notebooks"

# Notebook sources on GitHub, for the ".jl source" link on each notebook page
# (notebooks/<slug>.jl is the source of /notebooks/<slug>/).
const SOURCE_URL = "https://github.com/icweaver/wasm/blob/main"
notebook_source_href(slug) = "$SOURCE_URL/notebooks/$(URIs.escapeuri(slug)).jl"

# Exported notebooks, A–Z by title, from the index.json that export_notebooks.jl writes
# (each entry carries the notebook's frontmatter: title, description, tags, image).
const NOTEBOOKS_STATIC = joinpath(@__DIR__, "..", "..", "notebooks-static")
function notebooks()
    nbs = filter(nb -> get(nb, "status", "") != "failed", load_snapshot_notebooks(NOTEBOOKS_STATIC))
    return sort!(nbs; by = nb -> lowercase(nb["title"]))
end
notebook_tags(nb) = String[tag for tag in get(nb, "tags", [])]

# TAG_GROUPS (TagGroups.jl) limited to the tags some notebook uses, so no sidebar link leads to
# an empty gallery, plus an "Other" group for used tags it doesn't list.
function tag_groups()
    used = Set(tag for nb in notebooks() for tag in notebook_tags(nb))
    grouped = Set(tag for (_, tags) in TAG_GROUPS for tag in tags)
    groups = [heading => sort!(filter(in(used), tags); by = lowercase) for (heading, tags) in TAG_GROUPS]
    push!(groups, "Other" => sort!(collect(setdiff(used, grouped)); by = lowercase))
    return filter(group -> !isempty(last(group)), groups)
end

# Prefix a site path with the deploy base path (empty locally).
site_href(path::AbstractString) = String(rstrip(get(ENV, "THERAPY_BASE", ""), '/')) * path

# The gallery filtered to notebooks with every one of `tags`: /?tag=a,b
tag_href(tags) = site_href("/") * (isempty(tags) ? "" : "?tag=" * join(map(URIs.escapeuri, tags), ","))

const SIDEBAR_HEADING = "px-3 pb-1 text-xs font-semibold uppercase tracking-wide opacity-60"
const SIDEBAR_LINK = "block rounded-lg px-3 py-1 hover:bg-[var(--color-base-300)] " *
    "data-active:bg-[color-mix(in_oklab,var(--color-primary)_25%,transparent)] data-active:font-semibold"

SidebarSection(heading, items...) = Div(H3(:class => SIDEBAR_HEADING, heading), Ul(:class => "flex flex-col", items...))

# Shared page chrome: a sidebar with the site title, the search box, the gallery's tag filter
# (one section per tag group), and the theme picker; the page itself to its right (stacked below it on narrow screens).
function Layout(content)
    return Div(
        :class => "min-h-screen md:flex",
        Aside(
            :id => "sidebar",
            :class => "p-4 md:sticky md:top-0 md:h-screen md:w-64 md:shrink-0 md:overflow-y-auto",
            Nav(
                :class => "flex flex-col gap-6 rounded-2xl bg-[var(--color-base-200)] p-3 pb-6 text-sm",
                A(:href => site_href("/"), :class => "px-3 pt-2 text-lg font-bold", SITE_TITLE),
                Div(:class => "px-3", SearchBox()),
                Ul(:id => "clear-tags", :hidden => true,
                   Li(A(:href => site_href("/"), :class => "$SIDEBAR_LINK italic opacity-70", "Clear all tags"))),
                [SidebarSection(heading,
                     [Li(A(:href => tag_href([tag]), Symbol("data-tag") => tag, :class => SIDEBAR_LINK, tag)) for tag in tags]...)
                 for (heading, tags) in tag_groups()]...,
                SidebarSection("Theme", Li(:class => "px-3", ThemePicker())),
            ),
        ),
        RawHtml(FILTER_SCRIPT),  # Search.jl
        MainEl(:class => "min-w-0 flex-1 px-6 py-10 md:px-10", Div(:class => "mx-auto max-w-4xl", content)),
    )
end
