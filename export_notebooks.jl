# Export every Pluto notebook in tutorials/ to tutorials-static/ and write
# tutorials-static/index.json, the catalog app.jl builds one page per entry from,
# with each notebook's frontmatter (title, description, tags, image) for the gallery
# and its text for the search.
# Unchanged notebooks are restored from .snapshot-cache/ instead of re-exported.
#
#   julia --project=. export_notebooks.jl
using Snapshot
import JSON
import TOML

const SRC = joinpath(@__DIR__, "tutorials")
const OUT = joinpath(@__DIR__, "tutorials-static")
const CACHE = joinpath(@__DIR__, ".snapshot-cache")
mkpath(OUT)

# Pluto stores a notebook's frontmatter as TOML in the `#> ` lines at the top of the file.
function frontmatter(path)
    toml = join((replace(line, r"^#> ?" => "") for line in eachline(path) if startswith(line, "#>")), "\n")
    return get(TOML.parse(toml), "frontmatter", Dict{String,Any}())
end

# The notebook's markdown and code as one line of plain text, cells in display order and
# separated by " · ", for the site search and its result snippets. Read from the source, so
# nothing runs. Leaves out the file header and the package environment cells.
function notebook_text(path)
    cells, order = Dict{String,String}(), String[]
    for part in split(read(path, String), r"^# ╔═╡ "m)[2:end]  # [1] is the file header
        id, code = split(part * "\n", '\n'; limit = 2)
        if id == "Cell order:"
            order = [m[1] for m in eachmatch(r"^# (?:╟─|╠═)(\S+)"m, code)]
        elseif !startswith(id, "00000000-0000-0000-0000-00000000000")  # Project.toml/Manifest.toml
            code = replace(code, r"^# ╠═╡ .*$"m => "")  # cell metadata lines
            md = match(r"^\s*md\"\"\"(.*)\"\"\"\s*$"s, code)
            text = md === nothing ? code : replace(md[1], r"^#+\s*"m => "")  # markdown: drop heading marks
            cells[id] = replace(strip(text), r"\s+" => " ")
        end
    end
    ids = isempty(order) ? collect(keys(cells)) : filter(in(keys(cells)), order)
    return join(filter(!isempty, [cells[id] for id in ids]), " · ")
end

entries = Dict{String,Any}[]
for file in sort(filter(endswith(".jl"), readdir(SRC)))
    path = joinpath(SRC, file)
    slug = splitext(file)[1]
    fm = frontmatter(path)
    entry = Dict{String,Any}(
        "slug" => slug,
        "title" => get(fm, "title", uppercasefirst(replace(slug, "_" => " "))),  # my_notebook -> "My notebook"
        "description" => get(fm, "description", ""),
        "tags" => get(fm, "tags", String[]),
        "image" => get(fm, "image", nothing),  # e.g. "/assets/x.png", served from src/assets/
        "text" => notebook_text(path),          # what the site search looks in
    )
    @info "Exporting $file"
    try
        Snapshot.export_notebook(
            path;
            output_dir = OUT,
            cache_dir = CACHE,
            theme_picker = false,                # the site, not each notebook, owns the theme
            fragment = true,                     # write <slug>.fragment.html for SnapshotNotebook
            fragment_dependencies = :host,       # DaisyUI/KaTeX come from app.jl head_extra, not each fragment
            assets_base = "__PI_ASSETS_BASE__",  # placeholder that SnapshotNotebook rewrites at render time
        )
        # Snapshot also writes a standalone page, <slug>.html; the site only uses the fragment.
        rm(joinpath(OUT, "$slug.html"); force = true)
        entry["status"] = "ok"
    catch e
        # One broken notebook shouldn't stop the rest; the site skips failed entries.
        @error "Export failed" file exception = (e, catch_backtrace())
        entry["status"] = "failed"
        entry["error"] = first(sprint(showerror, e), 500)
    end
    push!(entries, entry)
end

# Read with Therapy.load_snapshot_notebooks by `notebooks()` in src/components/Site.jl.
open(io -> JSON.print(io, entries, 2), joinpath(OUT, "index.json"), "w")
failed = [e["slug"] for e in entries if e["status"] == "failed"]
@info "Wrote index.json" notebooks = length(entries) failed
