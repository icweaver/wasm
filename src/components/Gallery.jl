# The home page's grid of notebook cards. The sidebar's search box and tag links filter it
# (see Search.jl).
function Gallery()
    return Div(
        P(:id => "gallery-empty", :class => "opacity-70", :hidden => true, "No notebooks match the selected tags and search."),
        Div(
            :id => "gallery",
            :class => "grid grid-cols-[repeat(auto-fill,minmax(min(14rem,100%),1fr))] gap-4",
            [GalleryCard(nb) for nb in notebooks()]...,
        ),
        # Filter before the first paint, and again when a soft navigation swaps this page in.
        RawHtml("<script data-therapy-rerun>window.siteSyncFilters && siteSyncFilters()</script>"),
    )
end

# The search-match snippet Search.jl fills in, on a translucent band across the bottom of the thumbnail.
const SNIPPET_CLASS = "snippet absolute inset-x-0 bottom-0 m-2 rounded-lg px-2 py-1 text-xs leading-snug line-clamp-3 " *
    "bg-[color-mix(in_oklab,var(--color-base-100)_88%,transparent)] shadow-sm " *
    "[&_mark]:rounded-sm [&_mark]:bg-[color-mix(in_oklab,var(--color-primary)_35%,transparent)] [&_mark]:text-inherit"

# One notebook's card: its frontmatter `image` (or a blank panel) and `title`, with the
# `description` as a tooltip, and the `slug` and `tags` the filters read.
function GalleryCard(nb)
    image = get(nb, "image", nothing)
    return A(
        :href => site_href("/notebooks/$(nb["slug"])/"),
        :title => get(nb, "description", ""),
        Symbol("data-slug") => nb["slug"],
        Symbol("data-tags") => join(notebook_tags(nb), ","),
        :class => "flex flex-col overflow-hidden rounded-xl bg-[var(--color-base-200)] hover:bg-[var(--color-base-300)]",
        Div(
            :class => "relative",
            image === nothing ?
                Div(:class => "aspect-[16/10] bg-[var(--color-base-300)]") :
                Img(
                    :src => startswith(image, "/") ? site_href(image) : image,
                    :alt => "",
                    :loading => "lazy",
                    :class => "aspect-[16/10] w-full object-contain",
                ),
            P(:class => SNIPPET_CLASS, :hidden => true),
        ),
        H3(:class => "px-4 py-3 font-semibold", nb["title"]),
    )
end
