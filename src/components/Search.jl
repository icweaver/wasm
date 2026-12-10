# Search and tag filtering for the home page gallery, in the style of learn.astropy.org.
#
# /?tag=a,b&q=text shows the notebooks that have any of the selected tags and match the
# search. Matches are sorted by relevance, and each card shows a snippet of the notebook
# text around the match. The search runs in the browser with MiniSearch, over the
# index.json that export_notebooks.jl writes (each entry's `text` is the notebook's
# markdown and code). The index loads on first use.

# The sidebar's search box. On the gallery it filters as you type; elsewhere, Enter opens
# the gallery filtered by the query (a plain GET to /?q=… if JavaScript is off).
function SearchBox()
    return Form(
        :id => "site-search",
        :role => "search",
        :action => site_href("/"),
        Input(
            :type => "search",
            :name => "q",
            :placeholder => "Search notebooks",
            :autocomplete => "off",
            Symbol("aria-label") => "Search notebooks",
            :class => "w-full rounded border border-[var(--color-base-300)] bg-[var(--color-base-100)] px-2 py-1 text-sm",
        ),
    )
end

# Defined once with the sidebar, which Therapy's soft navigations don't re-render, so it
# re-syncs after each of them (and the gallery calls it when it renders).
const FILTER_SCRIPT = raw"""
<script>
(function () {
  var base = (document.documentElement.dataset.basePath || '').replace(/\/$/, '');
  var MINISEARCH = 'https://cdn.jsdelivr.net/npm/minisearch@7.2.0/+esm';

  // Filters only apply on the gallery page.
  function state() {
    if (!document.getElementById('gallery')) return { tags: [], q: '' };
    var params = new URLSearchParams(location.search);
    return { tags: (params.get('tag') || '').split(',').filter(Boolean), q: params.get('q') || '' };
  }
  function filterHref(tags, q) {
    var parts = [];
    // Literal commas between the encoded tags (URLSearchParams would write them as %2C).
    if (tags.length) parts.push('tag=' + tags.map(encodeURIComponent).join(','));
    if (q.trim()) parts.push('q=' + encodeURIComponent(q));
    return base + '/' + (parts.length ? '?' + parts.join('&') : '');
  }
  function searchInput() { return document.querySelector('#site-search input'); }

  // The search index, built once on first use from the notebook catalog.
  var index = null, loading = null, docs = {};
  function ensureIndex() {
    if (!loading) loading = Promise.all([
      fetch(base + '/tutorials-static/index.json').then(function (r) { return r.json(); }),
      import(MINISEARCH),
    ]).then(function (loaded) {
      var entries = loaded[0].filter(function (e) { return e.status !== 'failed'; });
      var MiniSearch = loaded[1].default;
      index = new MiniSearch({
        idField: 'slug',
        fields: ['title', 'description', 'tags', 'text'],
        extractField: function (doc, field) {
          var v = doc[field];
          return Array.isArray(v) ? v.join(' ') : (v == null ? '' : String(v));
        },
        searchOptions: { boost: { title: 4, tags: 3, description: 2 }, prefix: true, fuzzy: 0.2, combineWith: 'AND' },
      });
      index.addAll(entries);
      entries.forEach(function (e) { docs[e.slug] = e; });
      siteSyncFilters();
    }).catch(function (err) {
      console.error('Could not load the search index', err);
      loading = null;  // try again on the next search
    });
    return loading;
  }

  // ~140 characters of `text` around the first whole-word match of `terms`, as HTML with
  // the matches in <mark>; '' if the text doesn't contain one (e.g. only the title matched).
  function escapeHtml(s) {
    return s.replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function snippet(text, terms) {
    if (!text || !terms.length) return '';
    var alts = terms.slice().sort(function (a, b) { return b.length - a.length; })
      .map(function (t) { return t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); });
    var re = new RegExp('(?<![\\p{L}\\p{N}])(' + alts.join('|') + ')(?![\\p{L}\\p{N}])', 'iu');
    var m = re.exec(text);
    if (!m) return '';
    var start = Math.max(0, m.index - 40), end = Math.min(text.length, start + 140);
    if (start > 0) { var s = text.indexOf(' ', start); if (s !== -1 && s < m.index) start = s + 1; }
    if (end < text.length) { var e = text.lastIndexOf(' ', end); if (e > m.index + m[0].length) end = e; }
    var parts = text.slice(start, end).split(new RegExp(re.source, 'giu'));  // odd parts are matches
    return (start > 0 ? '… ' : '') +
      parts.map(function (p, i) { return i % 2 ? '<mark>' + escapeHtml(p) + '</mark>' : escapeHtml(p); }).join('') +
      (end < text.length ? ' …' : '');
  }

  window.siteSyncFilters = function () {
    var f = state(), gallery = document.getElementById('gallery');

    // Sidebar: each tag link adds or removes its tag, keeping the search.
    document.querySelectorAll('a[data-tag]').forEach(function (a) {
      var tag = a.dataset.tag, on = f.tags.includes(tag);
      a.toggleAttribute('data-active', on);
      a.href = filterHref(on ? f.tags.filter(function (t) { return t !== tag; }) : f.tags.concat(tag), f.q);
    });
    var clear = document.getElementById('clear-tags');
    clear.hidden = f.tags.length === 0;
    clear.querySelector('a').href = filterHref([], f.q);
    if (!gallery) return;

    var box = searchInput();
    if (box && box.value !== f.q) box.value = f.q;

    // Search results by slug, best first; null when there's no query (or the index is loading).
    var results = null;
    if (f.q.trim()) {
      if (index) {
        results = {};
        index.search(f.q).forEach(function (r, i) { r.rank = i; results[r.id] = r; });
      } else {
        ensureIndex();  // re-syncs once loaded
      }
    }

    var shown = 0;
    gallery.querySelectorAll(':scope > [data-slug]').forEach(function (card) {
      var tags = card.dataset.tags.split(',');
      var hit = results && results[card.dataset.slug];
      var tagsOk = f.tags.length === 0 || f.tags.some(function (t) { return tags.includes(t); });
      card.hidden = !(tagsOk && (results === null || hit));
      card.style.order = hit ? String(hit.rank) : '';  // the grid lays cards out in this order
      var snip = card.querySelector('.snippet'), html = hit ? snippet(docs[hit.id].text, hit.terms) : '';
      snip.innerHTML = html;
      snip.hidden = !html;
      if (!card.hidden) shown++;
    });
    document.getElementById('gallery-empty').hidden = shown > 0;
  };

  // On the gallery, tag links filter in place instead of fetching the page again. A capturing
  // listener on window runs before Therapy's router (on document), which skips handled clicks.
  window.addEventListener('click', function (e) {
    var a = e.target.closest('a[data-tag], #clear-tags a');
    if (!a || !document.getElementById('gallery')) return;
    if (e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    e.preventDefault();
    history.pushState(null, '', a.href);
    siteSyncFilters();
  }, true);

  // Search as you type on the gallery (replacing the URL, so typing doesn't fill the history).
  document.addEventListener('input', function (e) {
    if (!e.target.matches('#site-search input') || !document.getElementById('gallery')) return;
    history.replaceState(history.state, '', filterHref(state().tags, e.target.value));
    siteSyncFilters();
  });
  document.addEventListener('focusin', function (e) {
    if (e.target.matches && e.target.matches('#site-search input')) ensureIndex();  // load early
  });
  // Enter: on the gallery the results are already showing; elsewhere, go to them.
  document.addEventListener('submit', function (e) {
    if (e.target.id !== 'site-search') return;
    e.preventDefault();
    if (document.getElementById('gallery')) return;
    var href = filterHref([], searchInput().value);
    if (window.TherapyRouter) TherapyRouter.navigate(href); else location.href = href;
  }, true);

  window.addEventListener('popstate', siteSyncFilters);               // back/forward
  window.addEventListener('therapy:router:loaded', siteSyncFilters);  // after soft navigations
  siteSyncFilters();
})();
</script>
"""
